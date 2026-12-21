import 'dart:math' as math;

import 'aquatic_rng.dart';

const _grad = <(double, double)>[
  (1, 1),
  (-1, 1),
  (1, -1),
  (-1, -1),
  (1, 0),
  (-1, 0),
  (0, 1),
  (0, -1),
];

/// 2D simplex noise in roughly `-1…1`.
double simplex2(int seed, double x, double y) {
  const f2 = 0.36602540378;
  const g2 = 0.2113248654;
  final s = (x + y) * f2;
  final i = (x + s).floor();
  final j = (y + s).floor();
  final t = (i + j) * g2;
  final x0 = x - (i - t);
  final y0 = y - (j - t);
  final i1 = x0 > y0 ? 1 : 0;
  final j1 = x0 > y0 ? 0 : 1;
  final x1 = x0 - i1 + g2;
  final y1 = y0 - j1 + g2;
  final x2 = x0 - 1 + 2 * g2;
  final y2 = y0 - 1 + 2 * g2;

  var n = 0.0;
  n += _corner(seed, i, j, x0, y0);
  n += _corner(seed, i + i1, j + j1, x1, y1);
  n += _corner(seed, i + 1, j + 1, x2, y2);
  return 70 * n;
}

double _corner(int seed, int i, int j, double x, double y) {
  var t = 0.5 - x * x - y * y;
  if (t < 0) return 0;
  final g = _grad[aquaticHash(seed, i, j) % _grad.length];
  t *= t;
  return t * t * (g.$1 * x + g.$2 * y);
}

/// Fractal simplex noise.
double fbmSimplex(int seed, double x, double y, {int octaves = 4}) {
  var sum = 0.0;
  var amp = 1.0;
  var freq = 1.0;
  var norm = 0.0;
  for (var i = 0; i < octaves; i++) {
    sum += simplex2(seed + i * 19, x * freq, y * freq) * amp;
    norm += amp;
    amp *= 0.5;
    freq *= 2;
  }
  return sum / norm;
}

/// Domain warp a sample point with two offset noise fields.
(double, double) domainWarp(
  int seed,
  double x,
  double y, {
  double amount = 0.18,
  double frequency = 2.4,
}) {
  final wx = fbmSimplex(seed + 3, x * frequency, y * frequency);
  final wy = fbmSimplex(seed + 7, x * frequency + 5.2, y * frequency + 1.7);
  return (x + wx * amount, y + wy * amount);
}

double clamp01(double value) => value.clamp(0.0, 1.0);

double lerp(double a, double b, double t) => a + (b - a) * t;

double hypot(double x, double y) => math.sqrt(x * x + y * y);
