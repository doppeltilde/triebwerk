import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'water_body.dart';
import 'water_surface.dart';

class AquaticColors {
  const AquaticColors({required this.water, required this.shore});

  final Color water;
  final Color shore;

  static const sea = AquaticColors(
    water: Color(0xFF7EA8B0),
    shore: Color(0xFFE7D3A4),
  );
}

/// Paint the static ocean, lakes, ponds, rivers, and shore.
void paintAquatic(
  Canvas canvas,
  Size size,
  WaterBodies bodies, {
  AquaticColors colors = AquaticColors.sea,
}) {
  final sea = oceanPath(bodies, size);
  canvas.drawPath(
    sea,
    Paint()
      ..color = colors.shore
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeJoin = StrokeJoin.round,
  );
  canvas.drawPath(sea, Paint()..color = colors.water);

  for (final lake in [...bodies.lakes, ...bodies.ponds]) {
    final path = Path();
    final points = lake.points;
    if (points.isEmpty) continue;
    path.moveTo(points.first.dx * size.width, points.first.dy * size.height);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx * size.width, point.dy * size.height);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = colors.shore);
    canvas.drawPath(path, Paint()..color = colors.water);
  }

  for (final river in bodies.rivers) {
    if (river.points.length < 2) continue;
    final path = Path()
      ..moveTo(
        river.points.first.dx * size.width,
        river.points.first.dy * size.height,
      );
    for (final point in river.points.skip(1)) {
      path.lineTo(point.dx * size.width, point.dy * size.height);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = mathMax(2.2, river.width * size.shortestSide)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = colors.water,
    );
  }
}

double mathMax(double a, double b) => a > b ? a : b;
