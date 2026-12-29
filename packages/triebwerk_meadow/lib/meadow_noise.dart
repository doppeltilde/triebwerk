import 'dart:math' as math;

import 'meadow_rng.dart';

/// Smooth value noise on an integer lattice, in `-1…1`. The meadow
/// painters use it the way the reference shaders use `noise2`.
double meadowNoise2(int seed, double x, double y) {
  final i = x.floor();
  final j = y.floor();
  final f = x - i;
  final g = y - j;
  final u = f * f * (3 - 2 * f);
  final v = g * g * (3 - 2 * g);
  final a = _speck(seed, i, j);
  final b = _speck(seed, i + 1, j);
  final c = _speck(seed, i, j + 1);
  final d = _speck(seed, i + 1, j + 1);
  return (meadowLerp(meadowLerp(a, b, u), meadowLerp(c, d, u), v) * 2) - 1;
}

/// Smooth value noise in `0…1`.
double meadowNoise01(int seed, double x, double y) =>
    (meadowNoise2(seed, x, y) + 1) * 0.5;

/// Fractal value noise, roughly `-1…1`.
double meadowFbm2(int seed, double x, double y, {int octaves = 4}) {
  var sum = 0.0;
  var amp = 1.0;
  var freq = 1.0;
  var norm = 0.0;
  for (var i = 0; i < octaves; i++) {
    sum += meadowNoise2(seed + i * 19, x * freq, y * freq) * amp;
    norm += amp;
    amp *= 0.5;
    freq *= 2;
  }
  return sum / norm;
}

double _speck(int seed, int x, int y) =>
    (meadowHash(seed, x, y) & 0xffff) / 65535;

/// Hermite ramp of [value] between [edge0] and [edge1], clamped `0…1`.
double meadowSmoothstep(double edge0, double edge1, double value) {
  final t = ((value - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double meadowLerp(double a, double b, double t) => a + (b - a) * t;

double meadowClamp01(double value) => value.clamp(0.0, 1.0);

double meadowHypot(double x, double y) => math.sqrt(x * x + y * y);
