import 'dart:math' as math;
import 'dart:ui';

import 'water_body.dart';

const _simGrid = 32;

/// Shallow-water state: depth plus horizontal current.
class WaterSimulation {
  WaterSimulation({
    required this.seed,
    required this.depth,
    required this.velocityX,
    required this.velocityY,
    required this.land,
  });

  final int seed;
  final List<double> depth;
  final List<double> velocityX;
  final List<double> velocityY;
  final List<bool> land;

  int index(int x, int y) => y * _simGrid + x;

  /// Current at a normalized map point.
  Offset currentAt(double x, double y) {
    final gx = (x * (_simGrid - 1)).round().clamp(0, _simGrid - 1);
    final gy = (y * (_simGrid - 1)).round().clamp(0, _simGrid - 1);
    final i = index(gx, gy);
    return Offset(velocityX[i], velocityY[i]);
  }

  /// Advance the shallow-water equations by [dt].
  void step(double dt) {
    final nextH = List<double>.from(depth);
    final nextU = List<double>.from(velocityX);
    final nextV = List<double>.from(velocityY);
    const gravity = 2.4;
    for (var y = 1; y < _simGrid - 1; y++) {
      for (var x = 1; x < _simGrid - 1; x++) {
        final i = index(x, y);
        if (land[i]) {
          nextH[i] = 0;
          nextU[i] = 0;
          nextV[i] = 0;
          continue;
        }
        final dhx = depth[index(x + 1, y)] - depth[index(x - 1, y)];
        final dhy = depth[index(x, y + 1)] - depth[index(x, y - 1)];
        nextU[i] = (velocityX[i] - gravity * dhx * dt) * 0.96;
        nextV[i] = (velocityY[i] - gravity * dhy * dt) * 0.96;
        final flux =
            (velocityX[index(x - 1, y)] - velocityX[index(x + 1, y)]) +
            (velocityY[index(x, y - 1)] - velocityY[index(x, y + 1)]);
        nextH[i] = (depth[i] + flux * dt * 0.35).clamp(0.0, 1.4);
      }
    }
    for (var i = 0; i < land.length; i++) {
      if (land[i]) continue;
      depth[i] = nextH[i];
      velocityX[i] = nextU[i];
      velocityY[i] = nextV[i];
    }
  }
}

/// Start a simulation from generated water bodies.
WaterSimulation createWaterSimulation(WaterBodies bodies) {
  final depth = List<double>.filled(_simGrid * _simGrid, 0);
  final ux = List<double>.filled(_simGrid * _simGrid, 0);
  final uy = List<double>.filled(_simGrid * _simGrid, 0);
  final land = List<bool>.filled(_simGrid * _simGrid, true);
  for (var y = 0; y < _simGrid; y++) {
    for (var x = 0; x < _simGrid; x++) {
      final nx = x / (_simGrid - 1);
      final ny = y / (_simGrid - 1);
      final i = y * _simGrid + x;
      final wet = bodies.inWater(nx, ny);
      land[i] = !wet;
      if (!wet) continue;
      depth[i] = bodies.inOcean(nx, ny) ? 0.7 : 0.4;
      final gx = (nx * (aquaticGrid - 1)).round().clamp(0, aquaticGrid - 1);
      final gy = (ny * (aquaticGrid - 1)).round().clamp(0, aquaticGrid - 1);
      final source = gy * aquaticGrid + gx;
      ux[i] = bodies.flowX[source] * 0.12;
      uy[i] = bodies.flowY[source] * 0.12;
    }
  }
  return WaterSimulation(
    seed: bodies.seed,
    depth: depth,
    velocityX: ux,
    velocityY: uy,
    land: land,
  );
}

/// Sample a few current marks after stepping the simulation.
List<Offset> currentMarks(WaterBodies bodies, {double seconds = 0}) {
  final sim = createWaterSimulation(bodies);
  final steps = math.max(1, (seconds * 8).floor() % 12);
  for (var i = 0; i < steps; i++) {
    sim.step(0.08);
  }
  final marks = <Offset>[];
  for (var y = 2; y < _simGrid; y += 4) {
    for (var x = 2; x < _simGrid; x += 4) {
      final i = y * _simGrid + x;
      if (sim.land[i]) continue;
      final nx = x / (_simGrid - 1);
      final ny = y / (_simGrid - 1);
      final current = sim.currentAt(nx, ny);
      if (current.distance < 0.01) continue;
      marks.add(Offset(nx, ny));
      marks.add(
        Offset(
          (nx + current.dx * 0.8).clamp(0.0, 1.0),
          (ny + current.dy * 0.8).clamp(0.0, 1.0),
        ),
      );
    }
  }
  return marks;
}
