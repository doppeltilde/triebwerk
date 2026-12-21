import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'body_frame.dart';
import 'clothes_paint.dart';
import 'hand_paint.dart';
import 'head_part.dart';
import 'part_colors.dart';
import 'sheet_look.dart';

/// Host drawing inserted into the body paint order.
typedef SheetBodyHook =
    void Function(ui.Canvas canvas, BodyFrame frame, PartColors colors);

/// Torso, neck, arms, hands, legs and feet in head units.
class BodyPainter {
  const BodyPainter();

  void paint(
    ui.Canvas canvas,
    BodyFrame frame,
    PartColors colors, {
    bool debugGuides = false,
    double guideHalf = 320,
    SheetAge age = SheetAge.adult,
    SheetClothes clothes = SheetClothes.tunic,
    bool drawCrotchMark = true,
    SheetBodyHook? afterForm,
    SheetBodyHook? afterDetails,
    SheetBodyHook? paintOutfit,
  }) {
    final torso = _torsoNeck(frame);
    final neck = _neckRegion(frame);
    final capR = _cap(frame, 1);
    final capL = _cap(frame, -1);
    final legR = _leg(frame, 1);
    final legL = _leg(frame, -1);
    var union = torso;
    for (final part in [capR, capL, legR, legL]) {
      union = ui.Path.combine(ui.PathOperation.union, union, part);
    }

    _cel(canvas, union, colors.skin, colors);
    _form(canvas, frame, colors, union, age);
    _chinShadow(canvas, frame, colors, neck, union);
    afterForm?.call(canvas, frame, colors);

    final armR = _arm(frame, 1);
    final armL = _arm(frame, -1);
    _cel(canvas, armR, colors.skin, colors, stroke: false);
    _cel(canvas, armL, colors.skin, colors, stroke: false);
    _strokeBelow(canvas, frame, armR, colors);
    _strokeBelow(canvas, frame, armL, colors);

    paintHands(canvas, frame, colors);
    _feet(canvas, frame, colors);
    _neckLines(canvas, frame, colors);
    _details(canvas, frame, colors, age, drawCrotchMark: drawCrotchMark);
    afterDetails?.call(canvas, frame, colors);
    if (paintOutfit != null) {
      paintOutfit(canvas, frame, colors);
    } else {
      paintClothes(canvas, frame, colors, clothes: clothes, age: age);
    }
    if (debugGuides) guides(canvas, frame, colors, half: guideHalf);
  }

  ui.Offset _hx(BodyFrame frame, double x, double y) =>
      frame.pt(x * frame.widthScale, y);

  ui.Path _torsoNeck(BodyFrame frame) {
    final neck = [
      _hx(frame, frame.g(0.14, 0.19), 0.90),
      _hx(frame, frame.g(0.15, 0.21), 1.00),
      _hx(frame, frame.g(0.165, 0.23), frame.g(1.08, 1.06)),
    ];
    final shoulder = _hx(frame, frame.g(0.60, 0.80), frame.g(1.28, 1.27));
    final lower = [
      shoulder,
      _hx(frame, frame.g(0.57, 0.80), frame.g(1.65, 1.70)),
      _hx(frame, frame.g(0.62, 0.80), frame.g(1.85, 2.00)),
      _hx(frame, frame.g(0.52, 0.68), frame.g(2.25, 2.50)),
      _hx(frame, frame.g(0.50, 0.62), frame.g(2.65, 2.95)),
      _hx(frame, frame.g(0.72, 0.70), frame.g(3.15, 3.55)),
      _hx(frame, frame.g(0.60, 0.58), frame.g(3.40, 3.75)),
    ];
    final right = <CubicSeg>[
      ...smoothOpen(neck),
      CubicSeg(
        neck.last,
        _hx(frame, frame.g(0.19, 0.26), frame.g(1.16, 1.13)),
        _hx(frame, frame.g(0.34, 0.45), frame.g(1.20, 1.18)),
        shoulder,
      ),
      ...smoothOpen(lower),
    ];
    ui.Offset flip(ui.Offset p) => ui.Offset(frame.centerX * 2 - p.dx, p.dy);
    final left = [
      for (final seg in right.reversed)
        CubicSeg(flip(seg.b), flip(seg.c2), flip(seg.c1), flip(seg.a)),
    ];
    final path = ui.Path()..moveTo(right.first.a.dx, right.first.a.dy);
    for (final seg in right) {
      path.cubicTo(
        seg.c1.dx,
        seg.c1.dy,
        seg.c2.dx,
        seg.c2.dy,
        seg.b.dx,
        seg.b.dy,
      );
    }
    final crotchR = lower.last;
    final crotchL = flip(crotchR);
    final dip = frame.pt(0, frame.g(3.46, 3.81));
    final drop = dip.dy - crotchR.dy;
    path.cubicTo(
      crotchR.dx,
      crotchR.dy + drop * 0.45,
      dip.dx + (crotchR.dx - frame.centerX) * 0.35,
      dip.dy,
      dip.dx,
      dip.dy,
    );
    path.cubicTo(
      dip.dx - (crotchR.dx - frame.centerX) * 0.35,
      dip.dy,
      crotchL.dx,
      crotchL.dy + drop * 0.45,
      crotchL.dx,
      crotchL.dy,
    );
    for (final seg in left) {
      path.cubicTo(
        seg.c1.dx,
        seg.c1.dy,
        seg.c2.dx,
        seg.c2.dy,
        seg.b.dx,
        seg.b.dy,
      );
    }
    final topL = flip(neck.first);
    final topR = neck.first;
    path.cubicTo(
      topL.dx + (topR.dx - topL.dx) * 0.25,
      topL.dy - 4,
      topL.dx + (topR.dx - topL.dx) * 0.75,
      topR.dy - 4,
      topR.dx,
      topR.dy,
    );
    path.close();
    return path;
  }

  ui.Path _neckRegion(BodyFrame frame) {
    final edge = [
      _hx(frame, frame.g(0.14, 0.19), 0.90),
      _hx(frame, frame.g(0.15, 0.21), 1.00),
      _hx(frame, frame.g(0.165, 0.23), frame.g(1.08, 1.06)),
      _hx(frame, frame.g(0.20, 0.28), frame.g(1.16, 1.14)),
    ];
    return profilePath(edge, axisX: frame.centerX, pelvisDrop: 8);
  }

  ui.Path _cap(BodyFrame frame, double side) {
    final joint = _shoulder(frame, side);
    final radius = _armWidth(frame, 0) / 2;
    return circlePath(joint, radius);
  }

  ui.Path _arm(BodyFrame frame, double side) {
    final path = limbPath(
      [for (var i = 0; i < 4; i++) _armPoint(frame, 1, i)],
      [for (var i = 0; i < 4; i++) _armWidth(frame, i)],
    );
    return side < 0 ? mirrorX(path, frame.centerX) : path;
  }

  ui.Path _leg(BodyFrame frame, double side) {
    final path = limbPath(
      [for (var i = 0; i < 5; i++) _legPoint(frame, 1, i)],
      [for (var i = 0; i < 5; i++) _legWidth(frame, i)],
    );
    return side < 0 ? mirrorX(path, frame.centerX) : path;
  }

  ui.Offset _shoulder(BodyFrame frame, double side) {
    final x = frame.g(0.69, 0.89) * side;
    final y = frame.g(1.40, 1.45);
    return frame.pt(x, y);
  }

  ui.Offset _armPoint(BodyFrame frame, double side, int index) {
    final points = <(double, double, double, double)>[
      (0.69, 1.40, 0.89, 1.45),
      (0.795, 2.60, 1.017, 2.90),
      (0.813, 2.81, 1.038, 3.14),
      (0.856, 3.30, 1.087, 3.70),
    ];
    final row = points[index];
    return frame.pt(frame.g(row.$1, row.$3) * side, frame.g(row.$2, row.$4));
  }

  double _armWidth(BodyFrame frame, int index) {
    const female = [0.27, 0.22, 0.24, 0.13];
    const male = [0.42, 0.32, 0.36, 0.20];
    return frame.g(female[index], male[index]) * frame.hpx * frame.limbScale;
  }

  ui.Offset _legPoint(BodyFrame frame, double side, int index) {
    final points = <(double, double, double, double)>[
      (0.36, 3.15, 0.38, 3.55),
      (0.335, 4.06, 0.355, 4.53),
      (0.31, 4.97, 0.33, 5.50),
      (0.298, 5.43, 0.318, 6.01),
      (0.27, 6.50, 0.29, 7.20),
    ];
    final row = points[index];
    return frame.pt(frame.g(row.$1, row.$3) * side, frame.g(row.$2, row.$4));
  }

  double _legWidth(BodyFrame frame, int index) {
    const female = [0.68, 0.52, 0.30, 0.30, 0.17];
    const male = [0.70, 0.60, 0.38, 0.40, 0.22];
    return frame.g(female[index], male[index]) * frame.hpx * frame.limbScale;
  }

  void _feet(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
    final foot = frame.gender > 0.5 ? _maleFoot : _femaleFoot;
    final toe = frame.gender > 0.5 ? _maleToe : _femaleToe;
    final heel = frame.gender > 0.5 ? _maleHeel : _femaleHeel;
    for (final side in const [1.0, -1.0]) {
      final shape = _sided(frame, foot, side);
      _cel(canvas, shape, colors.skin, colors);
      canvas.save();
      canvas.clipPath(shape);
      canvas.drawPath(
        _sided(frame, heel, side),
        ui.Paint()..color = colors.tone(colors.skinShadow),
      );
      canvas.restore();
      _detail(canvas, _sided(frame, toe, side), colors);
    }
  }

  ui.Path _sided(BodyFrame frame, List<List<double>> rows, double side) {
    final path = segsOf(frame, rows);
    return side < 0 ? mirrorX(path, frame.centerX) : path;
  }

  void _form(
    ui.Canvas canvas,
    BodyFrame frame,
    PartColors colors,
    ui.Path union,
    SheetAge age,
  ) {
    canvas.save();
    canvas.clipPath(union);
    final shadow = ui.Paint()..color = colors.tone(colors.skinShadow);
    final adultWoman =
        frame.gender < 0.5 && age != SheetAge.child && age != SheetAge.teen;
    if (frame.gender > 0.5) {
      canvas.drawPath(_pec(frame), shadow);
    } else if (!adultWoman) {
      canvas.drawPath(_underBust(frame), shadow);
    }
    canvas.restore();
  }

  ui.Path _pec(BodyFrame frame) {
    return segsOf(frame, const [
      [-0.46, 2.02, -0.20, 2.08, 0.20, 2.08, 0.46, 2.02],
      [0.46, 2.02, 0.28, 2.28, -0.28, 2.28, -0.46, 2.02],
    ]);
  }

  ui.Path _underBust(BodyFrame frame) {
    return segsOf(frame, const [
      [-0.36, 1.96, -0.16, 2.00, 0.16, 2.00, 0.36, 1.96],
      [0.36, 1.96, 0.20, 2.16, -0.20, 2.16, -0.36, 1.96],
    ]);
  }

  void _chinShadow(
    ui.Canvas canvas,
    BodyFrame frame,
    PartColors colors,
    ui.Path neck,
    ui.Path union,
  ) {
    final headScale = frame.hpx / 537;
    final eyeY = frame.crownY + (530 - 275) * headScale;
    final face = _headToCanvas(
      const HeadPart().outline(male: frame.gender > 0.5),
      frame.centerX,
      eyeY,
      headScale,
    );
    var light = ui.Offset(18 * headScale, 14 * headScale);
    final reach = light.distance;
    final maxReach = 14 * headScale;
    if (reach > maxReach) light = light * (maxReach / reach);
    final cast = ui.Path.combine(
      ui.PathOperation.difference,
      face.shift(light),
      face,
    );
    final onNeck = ui.Path.combine(ui.PathOperation.intersect, cast, neck);
    final shadow = ui.Path.combine(ui.PathOperation.intersect, onNeck, union);
    final darker = PartColors.mix(colors.skin, 0x000000, 0.20);
    final warmer = PartColors.mix(darker, 0xA24A32, 0.28);
    canvas.drawPath(shadow, ui.Paint()..color = colors.tone(warmer));
  }

  ui.Path _headToCanvas(
    ui.Path local,
    double centerX,
    double eyeY,
    double headScale,
  ) {
    final matrix = Float64List(16);
    matrix[0] = headScale;
    matrix[5] = headScale;
    matrix[10] = 1;
    matrix[12] = centerX - 512 * headScale;
    matrix[13] = eyeY - 530 * headScale;
    matrix[15] = 1;
    return local.transform(matrix);
  }

  ui.Path _ellipse(ui.Offset center, double rx, double ry) {
    const k = 0.5522847498;
    final path = ui.Path()..moveTo(center.dx, center.dy - ry);
    path.cubicTo(
      center.dx + rx * k,
      center.dy - ry,
      center.dx + rx,
      center.dy - ry * k,
      center.dx + rx,
      center.dy,
    );
    path.cubicTo(
      center.dx + rx,
      center.dy + ry * k,
      center.dx + rx * k,
      center.dy + ry,
      center.dx,
      center.dy + ry,
    );
    path.cubicTo(
      center.dx - rx * k,
      center.dy + ry,
      center.dx - rx,
      center.dy + ry * k,
      center.dx - rx,
      center.dy,
    );
    path.cubicTo(
      center.dx - rx,
      center.dy - ry * k,
      center.dx - rx * k,
      center.dy - ry,
      center.dx,
      center.dy - ry,
    );
    return path;
  }

  void _neckLines(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
    final alpha = frame.gender > 0.5 ? 255 : 153;
    final notchY = frame.g(1.24, 1.22);
    final tipX = frame.g(0.60, 0.80);
    final tipY = frame.g(1.28, 1.27);
    for (final side in const [1.0, -1.0]) {
      _taper(
        canvas,
        frame,
        colors,
        side * 0.02,
        notchY,
        side * tipX * 0.32,
        notchY - 0.02,
        side * tipX * 0.68,
        tipY + 0.018,
        side * tipX,
        tipY,
        alpha: alpha,
      );
    }
    if (frame.gender <= 0.5) return;
    for (final side in const [1.0, -1.0]) {
      _taper(
        canvas,
        frame,
        colors,
        side * 0.20,
        0.98,
        side * 0.16,
        1.06,
        side * 0.08,
        1.14,
        side * 0.05,
        1.22,
      );
    }
    canvas.drawPath(
      _ellipse(frame.pt(0, 1.08), 0.028 * frame.hpx, 0.02 * frame.hpx),
      ui.Paint()..color = colors.tone(colors.skinShadow),
    );
  }

  void _taper(
    ui.Canvas canvas,
    BodyFrame frame,
    PartColors colors,
    double x0,
    double y0,
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3, {
    int alpha = 255,
  }) {
    final p0 = frame.pt(x0, y0);
    final p1 = frame.pt(x1, y1);
    final p2 = frame.pt(x2, y2);
    final p3 = frame.pt(x3, y3);
    ui.Offset at(double t) {
      final u = 1 - t;
      return ui.Offset(
        u * u * u * p0.dx +
            3 * u * u * t * p1.dx +
            3 * u * t * t * p2.dx +
            t * t * t * p3.dx,
        u * u * u * p0.dy +
            3 * u * u * t * p1.dy +
            3 * u * t * t * p2.dy +
            t * t * t * p3.dy,
      );
    }

    const steps = 8;
    final left = <ui.Offset>[];
    final right = <ui.Offset>[];
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final width = math.sin(math.pi * t) * PartColors.detail;
      final prev = at(i == 0 ? 0 : (i - 1) / steps);
      final next = at(i == steps ? 1 : (i + 1) / steps);
      final dir = next - prev;
      final len = math.max(0.001, dir.distance);
      final n = ui.Offset(-dir.dy / len, dir.dx / len);
      final p = at(t);
      left.add(p + n * width);
      right.add(p - n * width);
    }
    final ring = [...left, ...right.reversed];
    final path = ui.Path()..moveTo(ring.first.dx, ring.first.dy);
    for (final seg in smoothOpen([...ring, ring.first])) {
      path.cubicTo(
        seg.c1.dx,
        seg.c1.dy,
        seg.c2.dx,
        seg.c2.dy,
        seg.b.dx,
        seg.b.dy,
      );
    }
    canvas.drawPath(
      path,
      ui.Paint()..color = colors.tone(colors.outline, alpha),
    );
  }

  void _details(
    ui.Canvas canvas,
    BodyFrame frame,
    PartColors colors,
    SheetAge age, {
    required bool drawCrotchMark,
  }) {
    if (drawCrotchMark) {
      _detail(
        canvas,
        segsOf(frame, [
          [
            0,
            frame.g(3.42, 3.78),
            0.02,
            frame.g(3.48, 3.84),
            -0.02,
            frame.g(3.52, 3.88),
            0,
            frame.g(3.56, 3.92),
          ],
        ]),
        colors,
      );
    }
    if (!frame.showMuscle) return;
    _detail(
      canvas,
      segsOf(frame, const [
        [0, 1.62, 0.015, 2.05, -0.015, 2.45, 0, 2.85],
      ]),
      colors,
    );
    for (final y in const [2.42, 2.64, 2.86]) {
      _detail(
        canvas,
        segsOf(frame, [
          [-0.16, y, -0.06, y + 0.012, 0.06, y + 0.012, 0.16, y],
        ]),
        colors,
      );
    }
  }

  void guides(
    ui.Canvas canvas,
    BodyFrame frame,
    PartColors colors, {
    required double half,
  }) {
    final line = ui.Paint()
      ..color = colors.tone(colors.outline, 120)
      ..strokeWidth = 1.25;
    final limit = ui.Paint()
      ..color = colors.tone(colors.accent)
      ..strokeWidth = 1.75;
    final rows = <(double, String)>[
      (frame.g(0.96, 1), 'chin'),
      (BodyFrame.neckBase, 'neck base'),
      (1.25, 'front hair limit'),
      (frame.g(1.28, 1.27), 'shoulder'),
      (frame.g(1.65, 1.70), 'armpit'),
      (frame.g(1.85, 2.00), 'chest'),
      (frame.g(2.60, 2.90), 'elbow'),
      (frame.g(2.65, 2.95), 'waist'),
      (frame.g(3.15, 3.55), 'hip'),
      (frame.g(3.30, 3.70), 'wrist'),
      (frame.g(3.40, 3.75), 'crotch'),
      (frame.g(4.00, 4.50), 'fingertips'),
      (frame.g(4.97, 5.50), 'knee'),
      (frame.g(6.50, 7.20), 'ankle'),
      (frame.g(6.75, 7.50), 'sole'),
    ];
    for (final row in rows) {
      final y = frame.pt(0, row.$1).dy;
      final paint = row.$2 == 'front hair limit' ? limit : line;
      canvas.drawLine(
        ui.Offset(frame.centerX - half, y),
        ui.Offset(frame.centerX + half, y),
        paint,
      );
      drawLabel(
        canvas,
        row.$2,
        ui.Offset(frame.centerX + half - 168, y - 16),
        paint.color,
        size: 14,
      );
    }
    canvas.drawLine(frame.pt(0, 0.8), frame.pt(0, frame.g(6.75, 7.5)), line);
    final joints = <ui.Offset>[
      for (final side in const [1.0, -1.0]) ...[
        _shoulder(frame, side),
        _armPoint(frame, side, 1),
        _armPoint(frame, side, 3),
        _legPoint(frame, side, 0),
        _legPoint(frame, side, 2),
        _legPoint(frame, side, 4),
      ],
    ];
    final mark = ui.Paint()
      ..color = colors.tone(colors.accent)
      ..strokeWidth = 1.5;
    for (final joint in joints) {
      canvas.drawLine(
        joint + const ui.Offset(-7, 0),
        joint + const ui.Offset(7, 0),
        mark,
      );
      canvas.drawLine(
        joint + const ui.Offset(0, -7),
        joint + const ui.Offset(0, 7),
        mark,
      );
    }
  }

  void _cel(
    ui.Canvas canvas,
    ui.Path path,
    int color,
    PartColors colors, {
    bool stroke = true,
    bool cool = false,
  }) {
    final shadow = ui.Path.combine(
      ui.PathOperation.difference,
      path,
      path.shift(const ui.Offset(-18, -14)),
    );
    canvas.drawPath(path, ui.Paint()..color = colors.tone(color));
    canvas.drawPath(
      shadow,
      ui.Paint()
        ..color = colors.tone(PartColors.shade(color, cool: cool, warm: !cool)),
    );
    if (stroke) _ink(canvas, path, colors);
  }

  /// Arm ink starts under the deltoid so it does not cut a seam across the cap.
  void _strokeBelow(
    ui.Canvas canvas,
    BodyFrame frame,
    ui.Path arm,
    PartColors colors,
  ) {
    final y = _shoulder(frame, 1).dy + _armWidth(frame, 0) * 0.35;
    final below = ui.Path()
      ..addRect(
        ui.Rect.fromLTRB(
          frame.centerX - frame.hpx * 2.2,
          y,
          frame.centerX + frame.hpx * 2.2,
          y + frame.hpx * 5,
        ),
      );
    canvas.save();
    canvas.clipPath(below);
    _ink(canvas, arm, colors);
    canvas.restore();
  }

  void _ink(ui.Canvas canvas, ui.Path path, PartColors colors) {
    canvas.drawPath(
      path,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = PartColors.silhouette
        ..strokeJoin = ui.StrokeJoin.round
        ..strokeCap = ui.StrokeCap.round
        ..color = colors.tone(colors.outline),
    );
  }

  void _detail(
    ui.Canvas canvas,
    ui.Path path,
    PartColors colors, {
    double width = PartColors.detail,
  }) {
    canvas.drawPath(
      path,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = ui.StrokeJoin.round
        ..strokeCap = ui.StrokeCap.round
        ..color = colors.tone(colors.outline),
    );
  }
}

const _femaleFoot = [
  [0.350, 6.505, 0.420, 6.540, 0.470, 6.610, 0.455, 6.680],
  [0.455, 6.680, 0.420, 6.740, 0.370, 6.750, 0.320, 6.750],
  [0.320, 6.750, 0.270, 6.750, 0.210, 6.730, 0.185, 6.670],
  [0.185, 6.670, 0.170, 6.600, 0.175, 6.530, 0.200, 6.505],
  [0.200, 6.505, 0.250, 6.485, 0.310, 6.485, 0.350, 6.505],
];

const _femaleToe = [
  [0.230, 6.690, 0.225, 6.720, 0.220, 6.740, 0.235, 6.748],
];

const _femaleHeel = [
  [0.340, 6.530, 0.400, 6.560, 0.420, 6.630, 0.380, 6.680],
  [0.380, 6.680, 0.350, 6.640, 0.330, 6.580, 0.340, 6.530],
];

const _maleFoot = [
  [0.400, 7.205, 0.470, 7.260, 0.530, 7.360, 0.510, 7.430],
  [0.510, 7.430, 0.480, 7.490, 0.420, 7.500, 0.354, 7.500],
  [0.354, 7.500, 0.290, 7.500, 0.230, 7.470, 0.204, 7.420],
  [0.204, 7.420, 0.180, 7.340, 0.175, 7.250, 0.190, 7.205],
  [0.190, 7.205, 0.250, 7.180, 0.340, 7.180, 0.400, 7.205],
];

const _maleToe = [
  [0.250, 7.440, 0.245, 7.470, 0.250, 7.490, 0.270, 7.498],
];

const _maleHeel = [
  [0.370, 7.240, 0.450, 7.280, 0.480, 7.370, 0.430, 7.430],
  [0.430, 7.430, 0.390, 7.380, 0.360, 7.300, 0.370, 7.240],
];
