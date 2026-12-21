import 'dart:ui';

import 'noise.dart';
import 'water_body.dart';

/// Still shoreline for one generated water field.
class WaterSurface {
  const WaterSurface({required this.shoreline});

  final List<Offset> shoreline;
}

/// Build the shoreline from generated bodies.
WaterSurface generateWaterSurface(WaterBodies bodies) {
  final shore = _marchShore(bodies);
  return WaterSurface(
    shoreline: [
      for (final point in shore)
        () {
          final sample = domainWarp(
            bodies.seed + 90,
            point.dx,
            point.dy,
            amount: 0.018,
            frequency: 4,
          );
          return Offset(sample.$1, sample.$2);
        }(),
    ],
  );
}

List<Offset> _marchShore(WaterBodies bodies) {
  final points = <Offset>[];
  final vertical = bodies.oceanSide == 0 || bodies.oceanSide == 1;
  if (vertical) {
    for (var y = 0; y < aquaticGrid; y++) {
      final xs = bodies.oceanSide == 0
          ? [for (var x = 0; x < aquaticGrid; x++) x]
          : [for (var x = aquaticGrid - 1; x >= 0; x--) x];
      var edge = xs.first;
      for (final x in xs) {
        if (!bodies.ocean[bodies.index(x, y)]) break;
        edge = x;
      }
      points.add(Offset(edge / (aquaticGrid - 1), y / (aquaticGrid - 1)));
    }
  } else {
    for (var x = 0; x < aquaticGrid; x++) {
      final ys = bodies.oceanSide == 2
          ? [for (var y = 0; y < aquaticGrid; y++) y]
          : [for (var y = aquaticGrid - 1; y >= 0; y--) y];
      var edge = ys.first;
      for (final y in ys) {
        if (!bodies.ocean[bodies.index(x, y)]) break;
        edge = y;
      }
      points.add(Offset(x / (aquaticGrid - 1), edge / (aquaticGrid - 1)));
    }
  }
  return points;
}

/// Closed ocean polygon from the shoreline, used for clipping and hit tests.
Path oceanPath(WaterBodies bodies, Size size) {
  final points = _marchShore(bodies);
  if (points.length < 2) return Path();
  final path = Path()
    ..moveTo(points.first.dx * size.width, points.first.dy * size.height);
  for (var i = 1; i < points.length; i++) {
    path.lineTo(points[i].dx * size.width, points[i].dy * size.height);
  }
  final edge = switch (bodies.oceanSide) {
    1 => [Offset(size.width + 4, size.height + 4), Offset(size.width + 4, -4)],
    2 => [Offset(size.width + 4, -4), Offset(-4, -4)],
    3 => [Offset(size.width + 4, size.height + 4), Offset(-4, size.height + 4)],
    _ => [Offset(-4, size.height + 4), Offset(-4, -4)],
  };
  for (final point in edge) {
    path.lineTo(point.dx, point.dy);
  }
  path.close();
  return path;
}
