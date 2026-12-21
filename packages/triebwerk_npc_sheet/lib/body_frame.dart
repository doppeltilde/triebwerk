import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'cel_part.dart';

/// One cubic. Points are already in the space of the path.
class CubicSeg {
  const CubicSeg(this.a, this.c1, this.c2, this.b);

  final ui.Offset a;
  final ui.Offset c1;
  final ui.Offset c2;
  final ui.Offset b;

  CubicSeg reversed() => CubicSeg(b, c2, c1, a);
}

/// Head-local crown sits on body 0 H. One head unit is [hpx] master pixels.
class BodyFrame {
  BodyFrame({
    required this.gender,
    required this.centerX,
    required this.crownY,
    required this.hpx,
    this.age = 1,
    this.build = 0,
    this.showMuscle = false,
  });

  /// 0 female, 1 male. Body tables lerp. The face does not.
  final double gender;
  final double centerX;
  final double crownY;
  final double hpx;
  final double age;
  final double build;
  final bool showMuscle;

  static const neckBase = 1.12;

  double g(double female, double male) =>
      female + (male - female) * gender.clamp(0, 1);

  double get adultHeight => g(6.75, 7.5);

  double get height {
    final child = g(5.0, 5.5);
    return child + age.clamp(0, 1) * (adultHeight - child);
  }

  /// Landmarks at or above the neck base stay put. Everything below scales
  /// with the shortened torso and legs.
  double yH(double adultY) {
    if (adultY <= neckBase || age >= 1) return adultY;
    final scale = (height - neckBase) / (adultHeight - neckBase);
    return neckBase + (adultY - neckBase) * scale;
  }

  double get widthScale => 1 + 0.12 * build.clamp(-1, 1);

  double get limbScale => widthScale * (0.8 + 0.2 * age.clamp(0, 1));

  ui.Offset pt(double x, double y) =>
      ui.Offset(centerX + x * hpx, crownY + yH(y) * hpx);

  ui.Offset px(double x, double y) => pt(x, y);
}

ui.Offset _add(ui.Offset a, ui.Offset b) => ui.Offset(a.dx + b.dx, a.dy + b.dy);

ui.Offset _mul(ui.Offset a, double s) => ui.Offset(a.dx * s, a.dy * s);

ui.Offset _sub(ui.Offset a, ui.Offset b) => ui.Offset(a.dx - b.dx, a.dy - b.dy);

double _len(ui.Offset a) => math.sqrt(a.dx * a.dx + a.dy * a.dy);

ui.Offset _unit(ui.Offset a) {
  final len = math.max(1e-4, _len(a));
  return _mul(a, 1 / len);
}

/// Open Catmull-Rom chain. Endpoints are repeated so the curve starts
/// and ends on the samples instead of borrowing a point across the body.
List<CubicSeg> smoothOpen(List<ui.Offset> points) {
  final segs = <CubicSeg>[];
  if (points.length < 2) return segs;
  final n = points.length;
  for (var i = 0; i < n - 1; i++) {
    final p0 = i == 0 ? points[0] : points[i - 1];
    final p1 = points[i];
    final p2 = points[i + 1];
    final p3 = i + 2 >= n ? points[n - 1] : points[i + 2];
    segs.add(
      CubicSeg(
        p1,
        _add(p1, _mul(_sub(p2, p0), 1 / 6)),
        _sub(p2, _mul(_sub(p3, p1), 1 / 6)),
        p2,
      ),
    );
  }
  return segs;
}

void _lay(ui.Path path, List<CubicSeg> segs, {required bool move}) {
  if (segs.isEmpty) return;
  if (move) path.moveTo(segs.first.a.dx, segs.first.a.dy);
  for (final seg in segs) {
    path.cubicTo(
      seg.c1.dx,
      seg.c1.dy,
      seg.c2.dx,
      seg.c2.dy,
      seg.b.dx,
      seg.b.dy,
    );
  }
}

/// Closed silhouette from the positive-x edge, neck at the first sample
/// and crotch at the last. The pelvis dips on [axisX] instead of coming
/// to a point. [pelvisDrop] is in the same units as the point coordinates.
ui.Path profilePath(
  List<ui.Offset> rightEdge, {
  required double axisX,
  double pelvisDrop = 12,
}) {
  final path = ui.Path();
  if (rightEdge.length < 2) return path;
  final leftEdge = [
    for (final p in rightEdge) ui.Offset(axisX - (p.dx - axisX), p.dy),
  ];
  final right = smoothOpen(rightEdge);
  final leftDown = smoothOpen(leftEdge);
  final left = [for (final seg in leftDown.reversed) seg.reversed()];
  _lay(path, right, move: true);
  final crotchR = rightEdge.last;
  final crotchL = leftEdge.last;
  final dip = ui.Offset(axisX, crotchR.dy + pelvisDrop);
  path.cubicTo(
    crotchR.dx,
    crotchR.dy + pelvisDrop * 0.45,
    dip.dx + (crotchR.dx - axisX) * 0.35,
    dip.dy,
    dip.dx,
    dip.dy,
  );
  path.cubicTo(
    dip.dx - (crotchR.dx - axisX) * 0.35,
    dip.dy,
    crotchL.dx,
    crotchL.dy + pelvisDrop * 0.45,
    crotchL.dx,
    crotchL.dy,
  );
  _lay(path, left, move: false);
  final topL = leftEdge.first;
  final topR = rightEdge.first;
  path.cubicTo(
    topL.dx + (topR.dx - topL.dx) * 0.25,
    topL.dy - 2,
    topL.dx + (topR.dx - topL.dx) * 0.75,
    topR.dy - 2,
    topR.dx,
    topR.dy,
  );
  path.close();
  return path;
}

ui.Path mirrorX(ui.Path path, double axisX) {
  final matrix = Float64List(16);
  matrix[0] = -1;
  matrix[5] = 1;
  matrix[10] = 1;
  matrix[15] = 1;
  matrix[12] = axisX * 2;
  return path.transform(matrix);
}

/// Right-side limb. [centers] run shoulder→wrist or hip→ankle.
/// Widths are full widths in the same space, measured perpendicular
/// to the polyline.
ui.Path limbPath(List<ui.Offset> centers, List<double> fullWidths) {
  final path = ui.Path();
  final n = centers.length;
  if (n < 2 || fullWidths.length != n) return path;
  final dir = List<ui.Offset>.generate(n, (i) {
    final a = centers[i == 0 ? 0 : i - 1];
    final b = centers[i == n - 1 ? i : i + 1];
    return _unit(_sub(b, a));
  });
  ui.Offset outerN(ui.Offset d) => ui.Offset(d.dy, -d.dx);
  ui.Offset innerN(ui.Offset d) => ui.Offset(-d.dy, d.dx);

  final outer = <ui.Offset>[];
  final inner = <ui.Offset>[];
  for (var i = 0; i < n; i++) {
    final hw = fullWidths[i] / 2;
    outer.add(_add(centers[i], _mul(outerN(dir[i]), hw)));
    inner.add(_add(centers[i], _mul(innerN(dir[i]), hw)));
  }

  List<ui.Offset> cap(ui.Offset center, ui.Offset forward, double hw) {
    final o = outerN(forward);
    final inn = innerN(forward);
    ui.Offset at(ui.Offset n) {
      final v = _unit(n);
      return _add(center, _mul(v, hw));
    }

    return [
      _add(center, _mul(o, hw)),
      at(_add(o, _mul(forward, 0.35))),
      _add(center, _mul(forward, hw * 0.35)),
      at(_add(inn, _mul(forward, 0.35))),
      _add(center, _mul(inn, hw)),
    ];
  }

  final start = cap(centers.first, _mul(dir.first, -1), fullWidths.first / 2);
  final end = cap(centers.last, dir.last, fullWidths.last / 2);
  final ring = <ui.Offset>[
    ...outer,
    ...end.skip(1),
    ...inner.reversed.skip(1),
    ...start.reversed.skip(1).take(3),
  ];
  final segs = smoothOpen([...ring, ring.first]);
  _lay(path, segs, move: true);
  path.close();
  return path;
}

ui.Path circlePath(ui.Offset center, double radius) {
  const k = 0.5522847498;
  final c = radius * k;
  final path = ui.Path()..moveTo(center.dx, center.dy - radius);
  cubic(
    path,
    center.dx + c,
    center.dy - radius,
    center.dx + radius,
    center.dy - c,
    center.dx + radius,
    center.dy,
  );
  cubic(
    path,
    center.dx + radius,
    center.dy + c,
    center.dx + c,
    center.dy + radius,
    center.dx,
    center.dy + radius,
  );
  cubic(
    path,
    center.dx - c,
    center.dy + radius,
    center.dx - radius,
    center.dy + c,
    center.dx - radius,
    center.dy,
  );
  cubic(
    path,
    center.dx - radius,
    center.dy - c,
    center.dx - c,
    center.dy - radius,
    center.dx,
    center.dy - radius,
  );
  return path;
}

ui.Path segsOf(BodyFrame frame, List<List<double>> rows) {
  final path = ui.Path();
  if (rows.isEmpty) return path;
  final origin = frame.pt(rows.first[0], rows.first[1]);
  path.moveTo(origin.dx, origin.dy);
  for (final row in rows) {
    final c1 = frame.pt(row[2], row[3]);
    final c2 = frame.pt(row[4], row[5]);
    final end = frame.pt(row[6], row[7]);
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
  }
  return path;
}

void drawLabel(
  ui.Canvas canvas,
  String text,
  ui.Offset at,
  ui.Color color, {
  double size = 18,
}) {
  final builder = ui.ParagraphBuilder(
    ui.ParagraphStyle(fontFamily: 'Arial', fontSize: size),
  )..pushStyle(ui.TextStyle(color: color, fontSize: size, fontFamily: 'Arial'));
  builder.addText(text);
  final paragraph = builder.build()
    ..layout(const ui.ParagraphConstraints(width: 280));
  canvas.drawParagraph(paragraph, at);
}
