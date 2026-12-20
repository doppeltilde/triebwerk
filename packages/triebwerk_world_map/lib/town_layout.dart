import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'culture.dart';
import 'stable_rng.dart';

/// Normalized plot positions for a town interior, driven by culture pattern.
List<Offset> culturePlots({
  required StreetPattern pattern,
  required int count,
  required int seed,
}) {
  if (count <= 0) return const [];
  final rng = Mulberry32(seed);
  return switch (pattern) {
    StreetPattern.grid || StreetPattern.suburban => _grid(count, rng),
    StreetPattern.radial => _radial(count, rng),
    StreetPattern.axial => _axial(count, rng),
    StreetPattern.riverLinear => _river(count, rng),
    StreetPattern.circularCamp => _camp(count, rng),
    StreetPattern.terraced => _terraced(count, rng),
    StreetPattern.medina || StreetPattern.organic => _organic(count, rng),
  };
}

List<Offset> _grid(int count, Mulberry32 rng) {
  final cols = count <= 2 ? count : (count <= 6 ? 3 : 4);
  final rows = (count / cols).ceil();
  final flipX = rng.nextBool();
  final flipY = rng.nextBool();
  return [
    for (var i = 0; i < count; i++)
      Offset(
        0.18 + ((flipX ? cols - 1 - (i % cols) : i % cols) + 0.5) / cols * 0.64,
        0.22 +
            ((flipY ? rows - 1 - (i ~/ cols) : i ~/ cols) + 0.5) / rows * 0.52,
      ),
  ];
}

List<Offset> _radial(int count, Mulberry32 rng) {
  final spin = rng.nextDouble() * math.pi;
  return [
    for (var i = 0; i < count; i++)
      Offset(
        0.5 +
            math.cos(spin + i / count * math.pi * 2) * (0.18 + (i % 3) * 0.06),
        0.48 +
            math.sin(spin + i / count * math.pi * 2) * (0.16 + (i % 3) * 0.05),
      ),
  ];
}

List<Offset> _axial(int count, Mulberry32 rng) {
  final shift = (rng.nextDouble() - 0.5) * 0.04;
  return [
    for (var i = 0; i < count; i++)
      Offset(
        0.5 + ((i.isEven ? -1 : 1) * (0.12 + (i % 4) * 0.05)) + shift,
        0.2 + (i / math.max(1, count - 1)) * 0.56,
      ),
  ];
}

List<Offset> _river(int count, Mulberry32 rng) {
  final wobble = rng.nextDouble() * 0.04;
  return [
    for (var i = 0; i < count; i++)
      Offset(
        0.16 + (i / math.max(1, count - 1)) * 0.68,
        0.42 + math.sin(i * 0.9) * 0.1 + (i.isEven ? wobble : -wobble),
      ),
  ];
}

List<Offset> _camp(int count, Mulberry32 rng) {
  final spin = rng.nextDouble() * math.pi;
  return [
    for (var i = 0; i < count; i++)
      Offset(
        0.5 + math.cos(spin + i / count * math.pi * 2) * 0.22,
        0.48 + math.sin(spin + i / count * math.pi * 2) * 0.18,
      ),
  ];
}

List<Offset> _terraced(int count, Mulberry32 rng) {
  final rows = math.max(2, (count / 3).ceil());
  return [
    for (var i = 0; i < count; i++)
      Offset(
        0.2 + ((i % 3) + 0.5) / 3 * 0.6 + (rng.nextDouble() - 0.5) * 0.03,
        0.2 + ((i ~/ 3) + 0.5) / rows * 0.56,
      ),
  ];
}

List<Offset> _organic(int count, Mulberry32 rng) {
  final points = <Offset>[];
  for (var i = 0; i < count; i++) {
    var placed = Offset(
      0.22 + rng.nextDouble() * 0.56,
      0.22 + rng.nextDouble() * 0.52,
    );
    for (var attempt = 0; attempt < 8; attempt++) {
      final candidate = Offset(
        0.2 + rng.nextDouble() * 0.6,
        0.2 + rng.nextDouble() * 0.56,
      );
      if (points.every((other) => (other - candidate).distance > 0.12)) {
        placed = candidate;
        break;
      }
    }
    points.add(placed);
  }
  return points;
}
