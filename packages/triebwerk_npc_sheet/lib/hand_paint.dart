import 'dart:math' as math;
import 'dart:ui' as ui;

import 'body_frame.dart';
import 'part_colors.dart';

/// Right hand in hand-local units. +x points toward the body center.
/// The left hand is the mirror of the finished path.
void paintHands(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  for (final side in const [1.0, -1.0]) {
    final palm = _path(frame, side, _palm);
    final fingers = _fingers(frame, side);
    final thumb = _path(frame, side, _thumb);
    var union = ui.Path.combine(ui.PathOperation.union, palm, fingers);
    union = ui.Path.combine(ui.PathOperation.union, union, thumb);

    final shadow = ui.Path.combine(
      ui.PathOperation.difference,
      union,
      union.shift(const ui.Offset(-18, -14)),
    );
    canvas.drawPath(union, ui.Paint()..color = colors.tone(colors.skin));
    canvas.drawPath(shadow, ui.Paint()..color = colors.tone(colors.skinShadow));

    canvas.save();
    canvas.clipPath(union);
    canvas.drawPath(
      _path(frame, side, _knuckle),
      ui.Paint()..color = colors.tone(colors.skinShadow),
    );
    final thumbShadow = ui.Path.combine(
      ui.PathOperation.intersect,
      palm,
      _path(frame, side, _thumb, dx: -0.03, dy: 0.025),
    );
    canvas.drawPath(
      thumbShadow,
      ui.Paint()..color = colors.tone(colors.skinShadow),
    );
    canvas.restore();

    canvas.save();
    canvas.clipPath(_belowWrist(frame, side));
    canvas.drawPath(
      union,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = ui.StrokeJoin.round
        ..strokeCap = ui.StrokeCap.round
        ..color = colors.tone(colors.outline),
    );
    canvas.restore();

    for (final line in _gaps(frame, side)) {
      _line(canvas, line, colors);
    }
    _line(canvas, _open(frame, side, _thenar), colors);
  }
}

const _fingerRows = <(double, double, double)>[
  (-0.156, 0.085, 0.86),
  (-0.063, 0.100, 0.96),
  (0.040, 0.105, 1.00),
  (0.145, 0.105, 0.95),
];

ui.Path _fingers(BodyFrame frame, double side) {
  var path = ui.Path();
  for (final finger in _fingerRows) {
    path = ui.Path.combine(
      ui.PathOperation.union,
      path,
      _finger(frame, side, finger.$1, finger.$2, finger.$3),
    );
  }
  return path;
}

ui.Path _finger(
  BodyFrame frame,
  double side,
  double xc,
  double width,
  double tipY,
) {
  const root = 0.52;
  const lean = 0.015;
  final radius = width * 0.88 / 2;
  final tipX = xc + lean;
  final baseY = tipY - radius;
  final path = ui.Path();
  final start = _at(frame, side, xc - width / 2, root);
  path.moveTo(start.dx, start.dy);
  _to(
    path,
    frame,
    side,
    xc - width / 2 + (tipX - radius - (xc - width / 2)) * 0.35,
    root + (baseY - root) * 0.35,
    xc - width / 2 + (tipX - radius - (xc - width / 2)) * 0.72,
    root + (baseY - root) * 0.72,
    tipX - radius,
    baseY,
  );
  const k = 0.5522847498;
  _to(
    path,
    frame,
    side,
    tipX - radius,
    baseY + radius * k,
    tipX - radius * k,
    tipY,
    tipX,
    tipY,
  );
  _to(
    path,
    frame,
    side,
    tipX + radius * k,
    tipY,
    tipX + radius,
    baseY + radius * k,
    tipX + radius,
    baseY,
  );
  _to(
    path,
    frame,
    side,
    tipX + radius + (xc + width / 2 - (tipX + radius)) * 0.28,
    baseY + (root - baseY) * 0.28,
    tipX + radius + (xc + width / 2 - (tipX + radius)) * 0.68,
    baseY + (root - baseY) * 0.68,
    xc + width / 2,
    root,
  );
  _to(
    path,
    frame,
    side,
    xc + width / 4,
    root - 0.02,
    xc - width / 4,
    root - 0.02,
    xc - width / 2,
    root,
  );
  return path;
}

List<ui.Path> _gaps(BodyFrame frame, double side) {
  final lines = <ui.Path>[];
  for (var i = 0; i < _fingerRows.length - 1; i++) {
    final a = _fingerRows[i];
    final b = _fingerRows[i + 1];
    final endY = math.min(a.$3 - a.$2 * 0.44, b.$3 - b.$2 * 0.44);
    final path = ui.Path();
    final start = _at(frame, side, (a.$1 + b.$1) / 2, 0.60);
    path.moveTo(start.dx, start.dy);
    _to(
      path,
      frame,
      side,
      (a.$1 + b.$1) / 2 + 0.004,
      0.72,
      (a.$1 + b.$1) / 2 + 0.012,
      (0.60 + endY) / 2,
      (a.$1 + b.$1) / 2 + 0.015,
      endY,
    );
    lines.add(path);
  }
  return lines;
}

ui.Path _belowWrist(BodyFrame frame, double side) {
  final path = ui.Path();
  final a = _at(frame, side, -1.4, 0.07);
  final b = _at(frame, side, 1.4, 0.07);
  final c = _at(frame, side, 1.4, 1.45);
  final d = _at(frame, side, -1.4, 1.45);
  path.moveTo(a.dx, a.dy);
  path.lineTo(b.dx, b.dy);
  path.lineTo(c.dx, c.dy);
  path.lineTo(d.dx, d.dy);
  path.close();
  return path;
}

ui.Offset _at(BodyFrame frame, double side, double x, double y) {
  final wristX = frame.g(0.856, 1.087);
  final wristY = frame.g(3.30, 3.70);
  final origin = frame.pt(wristX, wristY);
  final length = frame.g(0.70, 0.80);
  final xScale = frame.g(1.0, 1.16);
  const s = 0.08715574274;
  const c = 0.99619469809;
  final hx = x * xScale * length;
  final hy = y * length;
  final local = ui.Offset(-c * hx + s * hy, s * hx + c * hy);
  final point = origin + ui.Offset(local.dx * frame.hpx, local.dy * frame.hpx);
  if (side > 0) return point;
  return ui.Offset(frame.centerX * 2 - point.dx, point.dy);
}

void _to(
  ui.Path path,
  BodyFrame frame,
  double side,
  double x1,
  double y1,
  double x2,
  double y2,
  double x,
  double y,
) {
  final c1 = _at(frame, side, x1, y1);
  final c2 = _at(frame, side, x2, y2);
  final end = _at(frame, side, x, y);
  path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
}

ui.Path _path(
  BodyFrame frame,
  double side,
  List<List<double>> rows, {
  double dx = 0,
  double dy = 0,
}) {
  final path = ui.Path();
  final origin = _at(frame, side, rows.first[0] + dx, rows.first[1] + dy);
  path.moveTo(origin.dx, origin.dy);
  for (final row in rows) {
    _to(
      path,
      frame,
      side,
      row[2] + dx,
      row[3] + dy,
      row[4] + dx,
      row[5] + dy,
      row[6] + dx,
      row[7] + dy,
    );
  }
  return path;
}

ui.Path _open(BodyFrame frame, double side, List<double> row) {
  final path = ui.Path();
  final start = _at(frame, side, row[0], row[1]);
  path.moveTo(start.dx, start.dy);
  _to(path, frame, side, row[2], row[3], row[4], row[5], row[6], row[7]);
  return path;
}

void _line(ui.Canvas canvas, ui.Path path, PartColors colors) {
  canvas.drawPath(
    path,
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = PartColors.detail
      ..strokeJoin = ui.StrokeJoin.round
      ..strokeCap = ui.StrokeCap.round
      ..color = colors.tone(colors.outline),
  );
}

const _palm = [
  [-0.095, 0.00, -0.105, 0.14, -0.215, 0.24, -0.212, 0.42],
  [-0.212, 0.42, -0.210, 0.48, -0.205, 0.52, -0.198, 0.56],
  [-0.198, 0.56, -0.07, 0.60, 0.07, 0.60, 0.198, 0.56],
  [0.198, 0.56, 0.205, 0.52, 0.210, 0.48, 0.212, 0.42],
  [0.212, 0.42, 0.215, 0.24, 0.105, 0.14, 0.095, 0.00],
  [0.095, 0.00, 0.04, -0.03, -0.04, -0.03, -0.095, 0.00],
];

const _thumb = [
  [0.150, 0.20, 0.230, 0.22, 0.275, 0.34, 0.272, 0.46],
  [0.272, 0.46, 0.270, 0.54, 0.262, 0.62, 0.235, 0.67],
  [0.235, 0.67, 0.215, 0.70, 0.185, 0.68, 0.180, 0.64],
  [0.180, 0.64, 0.172, 0.56, 0.178, 0.46, 0.165, 0.40],
  [0.165, 0.40, 0.150, 0.32, 0.140, 0.26, 0.150, 0.20],
];

const _knuckle = [
  [-0.20, 0.50, -0.08, 0.57, 0.08, 0.57, 0.20, 0.50],
  [0.20, 0.50, 0.08, 0.53, -0.08, 0.53, -0.20, 0.50],
];

const _thenar = [0.12, 0.14, 0.135, 0.24, 0.155, 0.34, 0.17, 0.42];
