/// The lie of the land: a flat clearing, then rolling hills. The path
/// runs north and south through a shallow valley. Ported from the
/// reference `land.ts`; distances are in metres.
library;

import 'dart:math' as math;

import 'meadow_air.dart';
import 'meadow_noise.dart';


/// Where the path crosses `z`.
double meadowPathX(double z) =>
    2.6 * _sin(z * 0.11 + 0.9) + 0.9 * _sin(z * 0.27 + 2.0);

/// Ground height in metres at (`x`, `z`). Flat inside the clearing
/// (radius 25), rolling hills beyond, a shallow valley along the path,
/// and a far ridge that rises with the angle around the clearing.
double meadowLandHeight(double x, double z) {
  final r = meadowHypot(x, z);
  if (r < 25) return 0;
  final a = _atan2(z, x);
  final near = meadowSmoothstep(25, 52, r);
  final far = meadowSmoothstep(48, 135, r);
  final roll = 2.3 +
      1.5 * _sin(x * 0.085 + 1.1) * _cos(z * 0.075 - 0.4) +
      0.9 * _sin(x * 0.05 - z * 0.07 + 2.0);
  final vale = 0.22 + 0.78 * meadowSmoothstep(4, 19, (x - meadowPathX(z)).abs());
  return near * roll * vale +
      far *
          (9 +
              5 * _sin(a * 3 + 0.8) +
              3.5 * _sin(a * 5 + 2.0) +
              2 * _sin(a * 11 + 0.3)) *
          (0.35 + 0.65 * vale);
}

/// Metres into the bare soil at (`x`, `z`); negative on turf. A trail
/// follows the path, a clearing wears the middle, and noise drifts the
/// edge. Ported from the reference `bushes.ts`.
double meadowSoilAt(double x, double z) {
  const seed = 90210;
  final trail = 1.30 + 0.40 * _sin(z * 0.23) - (x - meadowPathX(z)).abs();
  final clearing = 4.7 - meadowHypot((x - 0.4) * 0.86, z + 1.2);
  final side = x > 0 ? 1.15 - (z + 2.0 - 3.2 * _sin(x * 0.085)).abs() : -9.0;
  final drift =
      (meadowNoise01(seed, x * 0.115 + 31, z * 0.115 + 17) - 0.735) * 15 -
          9 * meadowSmoothstep(24, 34, meadowHypot(x, z));
  return [trail, clearing, side, drift].reduce((a, b) => a > b ? a : b);
}

/// The lit colour of the turf at a tone `0…1`, shared by the ground and
/// the feet of the grass so the two melt together.
MeadowRgb meadowTurfColor(double tone) => MeadowRgb.hex('#6CAD42').mix(
      MeadowRgb.hex('#AAD152'),
      meadowSmoothstep(0.28, 0.72, tone),
    );

/// The sand of the path and the worn clearing.
const meadowSand = MeadowRgb(0.900, 0.785, 0.480);

/// Fallen petals: white, gold, and blue, as the reference scatters them.
const meadowPetalColors = [
  MeadowRgb(0.93, 0.90, 0.80),
  MeadowRgb(0.95, 0.70, 0.18),
  MeadowRgb(0.44, 0.60, 0.88),
];

/// The painted ground at (`x`, `z`): layers of noise choose between
/// greens and sands, clover darkens and cools the turf, worn patches and
/// two faint ruts mark the sand, and the turf lies in its own shade
/// right beside the sand. Returns the sunlit paint before haze.
MeadowRgb meadowGroundPaint(double x, double z, {int seed = 7}) {
  final soil = meadowSoilAt(x, z);
  final tone = meadowNoise01(seed + 1, x * 0.30 + 70, z * 0.30 + 12) * 0.62 +
      meadowNoise01(seed + 2, x * 0.95 + 5, z * 0.95 + 31) * 0.38;
  var c = meadowTurfColor(tone);
  // Clover: dark cool patches and sunnier ones.
  final clover = meadowNoise01(seed + 3, x * 0.30 + 70, z * 0.30 + 12) * 0.62 +
      meadowNoise01(seed + 4, x * 0.95 + 5, z * 0.95 + 31) * 0.38;
  c = c.mix(
    c.scale(const MeadowRgb(0.62, 0.80, 1.05)),
    0.75 * meadowSmoothstep(0.54, 0.60, clover),
  );
  c = c.mix(
    c.scale(const MeadowRgb(1.22, 1.10, 0.90)),
    0.55 * (1 - meadowSmoothstep(0.33, 0.40, clover)),
  );
  if (soil <= 0) return c;
  // Sand: worn and damp patches, two faint ruts along the path, grain.
  // The edge wanders with noise and widens, so turf and sand interlock.
  final edge = soil + (meadowNoise01(seed + 10, x * 1.7, z * 1.7) - 0.5) * 0.5;
  final near = meadowSmoothstep(0.0, 0.9, edge);
  final worn = meadowNoise01(seed + 5, x * 0.75 + 80, z * 0.75 + 3) * 0.7 +
      meadowNoise01(seed + 6, x * 3.1, z * 3.1) * 0.3;
  var sand = meadowSand;
  sand = sand.mix(
    const MeadowRgb(0.900, 0.785, 0.480),
    0.42 * meadowSmoothstep(0.535, 0.580, worn),
  );
  sand = sand.scale(
    MeadowRgb(1, 1, 1).mix(
      const MeadowRgb(0.80, 0.77, 0.74),
      0.55 * (1 - meadowSmoothstep(0.325, 0.380, worn)),
    ),
  );
  final off = (x - meadowPathX(z) + (meadowNoise01(seed + 7, z * 0.6, 7) - 0.5) * 0.35).abs();
  final here = meadowNoise01(seed + 8, z * 0.33 + 9, x * 0.2);
  final a = (off - 0.46) / 0.11;
  final b = (off - 0.68) / 0.07;
  sand = sand.scale(
    MeadowRgb(1, 1, 1).mix(
      const MeadowRgb(0.80, 0.77, 0.72),
      0.75 * _exp(-a * a) * meadowSmoothstep(0.25, 0.55, here),
    ),
  );
  sand = sand * (1 + 0.08 * _exp(-b * b) * meadowSmoothstep(0.35, 0.60, here));
  sand = sand * (1 + (meadowNoise01(seed + 9, x * 31, z * 31) - 0.5) * 0.13);
  // Right beside the turf the sand lies in its shade.
  sand = sand.scale(
    MeadowRgb(1, 1, 1).mix(
      const MeadowRgb(0.66, 0.70, 0.52),
      0.70 * (1 - meadowSmoothstep(0.53, 0.60, soil + 0.5)),
    ),
  );
  return c.mix(sand, near);
}

double _sin(double x) => math.sin(x);
double _cos(double x) => math.cos(x);
double _atan2(double y, double x) => math.atan2(y, x);
double _exp(double x) => math.exp(x);
