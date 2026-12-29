/// The whole meadow, generated from one seed: the lie of the land, the
/// trees and rocks standing on it, bushes and flowers, grass tufts, the
/// sky and its clouds, and the petals and butterflies that drift.
library;

import 'dart:math' as math;

import 'meadow_air.dart';
import 'meadow_grass.dart';
import 'meadow_land.dart';
import 'meadow_noise.dart';
import 'meadow_rng.dart';
import 'meadow_rocks.dart';
import 'meadow_sky.dart';
import 'meadow_trees.dart';


/// A low bush: a dome of overlapping masses at (`x`, `groundY`).
class MeadowBush {
  const MeadowBush({
    required this.x,
    required this.groundY,
    required this.masses,
    required this.tint,
  });

  final double x;
  final double groundY;

  /// `(dx, dy, rx, ry)` in local metres.
  final List<(double, double, double, double)> masses;
  final MeadowRgb tint;
}

/// One flower on the turf.
class MeadowFlower {
  const MeadowFlower({
    required this.x,
    required this.groundY,
    required this.height,
    required this.color,
    required this.turn,
    required this.petals,
  });

  final double x;
  final double groundY;
  final double height;

  /// Index into [meadowPetalColors].
  final int color;
  final double turn;
  final int petals;
}

/// A petal drifting on the wind. Its position at [time] is
/// `x + speed * time` wrapped into the scene, bobbing by its phase.
class MeadowPetal {
  const MeadowPetal({
    required this.x,
    required this.y,
    required this.phase,
    required this.speed,
    required this.color,
    required this.size,
  });

  final double x;
  final double y;
  final double phase;
  final double speed;
  final int color;
  final double size;
}

/// A butterfly fluttering near the flowers.
class MeadowButterfly {
  const MeadowButterfly({
    required this.x,
    required this.y,
    required this.phase,
    required this.speed,
    required this.range,
    required this.color,
  });

  final double x;
  final double y;
  final double phase;
  final double speed;
  final double range;
  final MeadowRgb color;
}

/// Everything the meadow painter draws, in world metres. `x` runs
/// `0…width` left to right, `y` is up from the ground line of the
/// clearing.
class MeadowScene {
  const MeadowScene({
    required this.seed,
    required this.width,
    required this.height,
    required this.ground,
    required this.midHills,
    required this.farHills,
    required this.trees,
    required this.rocks,
    required this.bushes,
    required this.flowers,
    required this.tufts,
    required this.foregroundTufts,
    required this.clouds,
    required this.petals,
    required this.butterflies,
  });

  final int seed;
  final double width;
  final double height;

  /// The ground line, sampled every metre: `(x, y)` in world metres.
  final List<(double, double)> ground;

  /// Hill silhouettes behind the meadow, sampled every two metres.
  final List<(double, double)> midHills;
  final List<(double, double)> farHills;

  final List<MeadowTree> trees;
  final List<MeadowRock> rocks;
  final List<MeadowBush> bushes;
  final List<MeadowFlower> flowers;
  final List<MeadowTuft> tufts;
  final List<MeadowTuft> foregroundTufts;
  final List<MeadowCloud> clouds;
  final List<MeadowPetal> petals;
  final List<MeadowButterfly> butterflies;

  /// The ground height at world `x`, interpolated from [ground].
  double groundAt(double x) => _sampleProfile(ground, x);

  /// The mid hill height at world `x`.
  double midHillAt(double x) => _sampleProfile(midHills, x);

  /// The far hill height at world `x`.
  double farHillAt(double x) => _sampleProfile(farHills, x);

  /// Sunlight at world `x` on the ground, `0…1`: tree crowns cool the
  /// grass and the turf beneath them toward teal.
  double shadeAt(double x) {
    var light = 1.0;
    for (final tree in trees) {
      final dx = x - tree.x;
      if (dx.abs() > tree.crownReach + 1) continue;
      for (final m in tree.masses) {
        final reach = m.$4 * 0.92;
        final off = (dx - m.$1).abs();
        if (off < reach) {
          final shade = 0.55 * (1 - off / reach);
          if (shade > 1 - light) light = 1 - shade;
        }
      }
    }
    return light.clamp(0.0, 1.0);
  }
}

/// Linear interpolation into a sampled profile of `(x, y)` points.
double _sampleProfile(List<(double, double)> profile, double x) {
  if (profile.isEmpty) return 0;
  if (x <= profile.first.$1) return profile.first.$2;
  if (x >= profile.last.$1) return profile.last.$2;
  final step = profile.length > 1 ? profile[1].$1 - profile[0].$1 : 1.0;
  final index = ((x - profile.first.$1) / step).floor();
  final a = profile[index.clamp(0, profile.length - 1)];
  final b = profile[(index + 1).clamp(0, profile.length - 1)];
  final t = step > 0 ? (x - a.$1) / step : 0.0;
  return meadowLerp(a.$2, b.$2, t.clamp(0.0, 1.0));
}

/// The depth of the ground cross-section the side view looks at, and of
/// the hill lines behind it, in metres.
const _groundZ = -18.0;
const _midZ = -48.0;
const _farZ = -95.0;

/// Generate the whole meadow from [seed]. The same seed rebuilds the
/// same meadow. [width] and [height] are the visible world in metres.
MeadowScene generateMeadow(
  int seed, {
  double width = 100,
  double height = 36,
}) {
  final rng = MeadowRng(seed);
  final centerX = width / 2;

  // The lie of the land: three cross-sections of the same height field.
  List<(double, double)> profile(double z, double step) {
    final points = <(double, double)>[];
    var x = 0.0;
    while (x <= width + step) {
      points.add((x, meadowLandHeight(x - centerX, z)));
      x += step;
    }
    return points;
  }

  final ground = profile(_groundZ, 1.0);
  final midHills = profile(_midZ, 2.0);
  final farHills = profile(_farZ, 2.0);
  double groundAt(double x) => _sampleProfile(ground, x);

  double soilAt(double x) => meadowSoilAt(x - centerX, _groundZ);

  // Trees round the clearing, in the six shapes of the reference, with
  // gold and lime trees standing among the green.
  final trees = <MeadowTree>[];
  final kinds = [
    MeadowTreeKind.broad,
    MeadowTreeKind.twoStorey,
    MeadowTreeKind.broad,
    MeadowTreeKind.leaning,
    MeadowTreeKind.conifer,
    MeadowTreeKind.egg,
    MeadowTreeKind.broad,
    MeadowTreeKind.birch,
    MeadowTreeKind.twoStorey,
    MeadowTreeKind.conifer,
  ];
  var attempts = 0;
  while (trees.length < 8 && attempts < 200) {
    attempts++;
    final x = rng.range(0.06, 0.94) * width;
    final wx = x - centerX;
    if ((wx - meadowPathX(_groundZ)).abs() < 5.5) continue;
    if (trees.any((t) => (t.x - x).abs() < 8.5)) continue;
    final kind = kinds[rng.nextInt(kinds.length)];
    final size = rng.range(0.85, 1.25);
    MeadowRgb? tint;
    final roll = rng.nextDouble();
    if (roll < 0.16 && kind != MeadowTreeKind.conifer) {
      tint = meadowGolds[rng.nextInt(meadowGolds.length)];
    } else if (roll < 0.28) {
      tint = meadowLimes[rng.nextInt(meadowLimes.length)];
    } else if (kind == MeadowTreeKind.conifer) {
      tint = meadowPines[rng.nextInt(meadowPines.length)];
    } else if (roll < 0.55) {
      tint = meadowGreens[rng.nextInt(meadowGreens.length)];
    }
    trees.add(
      meadowGenerateTree(
        rng,
        kind: kind,
        x: x,
        groundY: groundAt(x) - 0.05,
        size: size,
        turn: rng.range(0, math.pi * 2),
        tint: tint,
      ),
    );
  }

  // The boulders, sunk a little into the ground.
  final rocks = <MeadowRock>[];
  attempts = 0;
  while (rocks.length < 5 && attempts < 120) {
    attempts++;
    final x = rng.range(0.08, 0.92) * width;
    if (trees.any((t) => (t.x - x).abs() < 4.5)) continue;
    if (rocks.any((k) => (k.x - x).abs() < 5.0)) continue;
    final r = rng.range(1.8, 3.0);
    rocks.add(
      meadowGenerateRock(
        rng,
        x: x,
        groundY: groundAt(x) + 0.05,
        r: r,
        h: rng.range(0.9, 2.0),
        turn: rng.range(0, math.pi * 2),
        lean: rng.range(0.10, 0.24),
      ),
    );
  }

  // Low bushes at the feet of trees and rocks, and thick round the rim,
  // so the clearing has a natural edge. Only on turf.
  final bushes = <MeadowBush>[];
  const bushTints = [
    MeadowRgb(0.118, 0.290, 0.038),
    MeadowRgb(0.085, 0.350, 0.050),
    MeadowRgb(0.052, 0.320, 0.105),
  ];
  void bush(double x, double r) {
    if (x < 1 || x > width - 1) return;
    if (soilAt(x) > -r * 0.75 - 0.35) return;
    if (bushes.any((b) => (b.x - x).abs() < (r + 0.6) * 0.62)) return;
    final h = r * rng.range(0.72, 0.95);
    final masses = <(double, double, double, double)>[
      (0, h * 0.50, r * 0.74, h * 0.62),
    ];
    final many = r > 0.62 ? 4 : 3;
    final turn = rng.range(0, math.pi * 2);
    for (var i = 0; i < many; i++) {
      final a = turn + (i + rng.range(-0.25, 0.25)) / many * math.pi * 2;
      final k = rng.range(0.40, 0.58);
      masses.add((
        math.cos(a) * r * 0.60,
        h * rng.range(0.26, 0.46),
        r * k,
        h * k * 0.95,
      ));
    }
    bushes.add(
      MeadowBush(
        x: x,
        groundY: groundAt(x),
        masses: List.unmodifiable(masses),
        tint: bushTints[rng.nextInt(3)] * rng.range(0.90, 1.12),
      ),
    );
  }

  for (final tree in trees) {
    final from = rng.range(0, math.pi * 2);
    for (var i = 0; i < 4; i++) {
      final a = from + i * 0.62 + rng.range(-0.2, 0.2);
      final far = tree.size * rng.range(1.0, 2.3);
      bush(tree.x + math.cos(a) * far, rng.range(0.42, 0.82));
    }
  }
  for (final rock in rocks) {
    for (var i = 0; i < 3; i++) {
      final a = rng.range(0, math.pi * 2);
      bush(rock.x + math.cos(a) * (rock.r + 0.8), rng.range(0.40, 0.72));
    }
  }
  for (var i = 0; i < 26; i++) {
    final x = rng.range(0, width);
    final rim = (x < width * 0.16 || x > width * 0.84) ? 1.0 : 0.25;
    if (rng.nextDouble() > rim) continue;
    bush(x, rng.range(0.55, 1.15));
  }

  // Flowers on the turf, in the petal colours of the reference.
  final flowers = <MeadowFlower>[];
  attempts = 0;
  while (flowers.length < 60 && attempts < 500) {
    attempts++;
    final x = rng.range(0.02, 0.98) * width;
    if (soilAt(x) > -0.25) continue;
    final roll = rng.nextDouble();
    final color = roll < 0.55 ? 0 : (roll < 0.82 ? 1 : 2);
    flowers.add(
      MeadowFlower(
        x: x,
        groundY: groundAt(x),
        height: rng.range(0.5, 0.9),
        color: color,
        turn: rng.range(0, math.pi * 2),
        petals: 5 + rng.nextInt(2),
      ),
    );
  }

  // Grass over the whole field: an even scatter, sparse on soil and
  // thick on turf, plus a foreground band nearer the eye.
  final tufts = <MeadowTuft>[];
  final foreground = <MeadowTuft>[];
  var x = 0.3;
  while (x < width - 0.3) {
    final wx = x - centerX;
    final soil = meadowSoilAt(wx, _groundZ);
    final seedRoll = rng.nextDouble();
    final grows = meadowSmoothstep(0.55, 0.42, soil + (seedRoll - 0.5) * 0.16);
    if (rng.nextDouble() < grows) {
      final tone = meadowNoise01(seed + 3, wx * 0.55 + 4, 0.7);
      tufts.add(
        meadowGenerateTuft(
          rng,
          x,
          groundAt(x) - 0.02,
          wide: 0.25,
          tall: rng.range(0.55, 1.35) * (0.75 + 0.5 * tone),
          thick: 0.05,
          tone: tone,
        ),
      );
    }
    if (rng.nextDouble() < 0.45) {
      final tone = meadowNoise01(seed + 5, wx * 0.55 + 9, 2.1);
      foreground.add(
        meadowGenerateTuft(
          rng,
          x + rng.range(-0.2, 0.2),
          groundAt(x) - rng.range(3.5, 9.0),
          blades: 7,
          wide: 0.26,
          tall: rng.range(1.5, 2.3),
          thick: 0.09,
          tone: tone,
        ),
      );
    }
    x += rng.range(0.35, 0.70);
  }

  final clouds = meadowGenerateClouds(
    rng,
    width: width,
    height: height * 0.62,
    count: 5 + rng.nextInt(3),
  );

  final petals = <MeadowPetal>[
    for (var i = 0; i < 16; i++)
      MeadowPetal(
        x: rng.range(0, width),
        y: rng.range(1.5, 8.0),
        phase: rng.range(0, math.pi * 2),
        speed: rng.range(0.25, 0.7),
        color: rng.nextInt(3),
        size: rng.range(0.08, 0.14),
      ),
  ];

  final butterflies = <MeadowButterfly>[
    for (var i = 0; i < 4; i++)
      MeadowButterfly(
        x: rng.range(0.1, 0.9) * width,
        y: rng.range(1.0, 2.6),
        phase: rng.range(0, math.pi * 2),
        speed: rng.range(1.4, 2.6),
        range: rng.range(1.5, 3.5),
        color: meadowPetalColors[rng.nextInt(3)],
      ),
  ];

  return MeadowScene(
    seed: seed,
    width: width,
    height: height,
    ground: List.unmodifiable(ground),
    midHills: List.unmodifiable(midHills),
    farHills: List.unmodifiable(farHills),
    trees: List.unmodifiable(trees),
    rocks: List.unmodifiable(rocks),
    bushes: List.unmodifiable(bushes),
    flowers: List.unmodifiable(flowers),
    tufts: List.unmodifiable(tufts),
    foregroundTufts: List.unmodifiable(foreground),
    clouds: clouds,
    petals: List.unmodifiable(petals),
    butterflies: List.unmodifiable(butterflies),
  );
}
