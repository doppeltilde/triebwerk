import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'water_body.dart';
import 'water_sim.dart';
import 'water_surface.dart';

class AquaticColors {
  const AquaticColors({
    required this.water,
    required this.shore,
    required this.foam,
    required this.ripple,
  });

  final Color water;
  final Color shore;
  final Color foam;
  final Color ripple;

  static const sea = AquaticColors(
    water: Color(0xFF7EA8B0),
    shore: Color(0xFFE7D3A4),
    foam: Color(0xCCF7F1E4),
    ripple: Color(0x66F7F1E4),
  );
}

/// Paint oceans, lakes, rivers, surface marks, and current ticks.
void paintAquatic(
  Canvas canvas,
  Size size,
  WaterBodies bodies, {
  double seconds = 0,
  AquaticColors colors = AquaticColors.sea,
}) {
  final surface = generateWaterSurface(bodies, seconds: seconds);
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

  final foam = Paint()
    ..color = colors.foam
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4
    ..strokeCap = StrokeCap.round;
  for (var i = 0; i + 1 < surface.foam.length; i += 2) {
    canvas.drawLine(
      Offset(surface.foam[i].dx * size.width, surface.foam[i].dy * size.height),
      Offset(
        surface.foam[i + 1].dx * size.width,
        surface.foam[i + 1].dy * size.height,
      ),
      foam,
    );
  }

  final ripple = Paint()
    ..color = colors.ripple
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1;
  for (var i = 0; i + 1 < surface.ripples.length; i += 2) {
    canvas.drawLine(
      Offset(
        surface.ripples[i].dx * size.width,
        surface.ripples[i].dy * size.height,
      ),
      Offset(
        surface.ripples[i + 1].dx * size.width,
        surface.ripples[i + 1].dy * size.height,
      ),
      ripple,
    );
  }

  final current = Paint()
    ..color = colors.ripple
    ..strokeWidth = 1.2
    ..strokeCap = StrokeCap.round;
  final marks = currentMarks(bodies, seconds: seconds);
  for (var i = 0; i + 1 < marks.length; i += 2) {
    canvas.drawLine(
      Offset(marks[i].dx * size.width, marks[i].dy * size.height),
      Offset(marks[i + 1].dx * size.width, marks[i + 1].dy * size.height),
      current,
    );
  }
}

double mathMax(double a, double b) => a > b ? a : b;
