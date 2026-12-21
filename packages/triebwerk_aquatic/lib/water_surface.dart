import 'dart:math' as math;
import 'dart:ui';

import 'noise.dart';
import 'water_body.dart';

/// Shoreline, wave, foam, and ripple marks for one generated water field.
class WaterSurface {
  const WaterSurface({
    required this.shoreline,
    required this.waves,
    required this.foam,
    required this.ripples,
  });

  final List<Offset> shoreline;
  final List<Offset> waves;
  final List<Offset> foam;
  final List<Offset> ripples;
}

/// Build the visible water surface from generated bodies.
WaterSurface generateWaterSurface(WaterBodies bodies, {double seconds = 0}) {
  final shore = _marchShore(bodies);
  final warped = [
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
  ];
  final waves = <Offset>[];
  final foam = <Offset>[];
  for (var i = 0; i < warped.length; i++) {
    final point = warped[i];
    final phase = seconds * 1.4 + i * 0.35;
    final lift = math.sin(phase) * 0.008;
    waves.add(Offset(point.dx, point.dy + lift));
    if (i.isEven) {
      foam.add(Offset(point.dx, point.dy + lift * 0.4));
    }
  }
  final ripples = <Offset>[];
  for (final lake in [...bodies.lakes, ...bodies.ponds]) {
    final rings = lake.kind == WaterKind.pond ? 1 : 2;
    for (var ring = 0; ring < rings; ring++) {
      final radius =
          lake.radius * (0.45 + ring * 0.28) +
          math.sin(seconds * 2 + ring) * 0.004;
      for (var i = 0; i < 10; i++) {
        final angle = i / 10 * math.pi * 2 + seconds * 0.4;
        ripples.add(
          Offset(
            lake.center.dx + math.cos(angle) * radius,
            lake.center.dy + math.sin(angle) * radius * 0.7,
          ),
        );
      }
    }
  }
  return WaterSurface(
    shoreline: warped,
    waves: waves,
    foam: foam,
    ripples: ripples,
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
