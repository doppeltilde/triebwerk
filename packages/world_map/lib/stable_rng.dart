import 'dart:math' as math;

/// Stable hashing and PRNG. Same inputs always yield the same stream.
int xmur3(String input) {
  var h = 1779033703 ^ input.length;
  for (final unit in input.codeUnits) {
    h = _imul(h ^ unit, 3432918353);
    h = (h << 13) | (h >> 19);
  }
  h = _imul(h ^ (h >> 16), 2246822507);
  h = _imul(h ^ (h >> 13), 3266489909);
  return (h ^ (h >> 16)) & 0x7fffffff;
}

int childSeed(int worldSeed, String parentId, String childKey) {
  return xmur3('$worldSeed|$parentId|$childKey');
}

class Mulberry32 {
  Mulberry32(int seed) : _state = seed & 0xffffffff;

  int _state;

  int nextInt(int max) {
    if (max <= 0) return 0;
    return (nextDouble() * max).floor().clamp(0, max - 1);
  }

  double nextDouble() {
    _state = (_state + 0x6D2B79F5) & 0xffffffff;
    var t = _state;
    t = _imul(t ^ (t >> 15), t | 1);
    t ^= t + _imul(t ^ (t >> 7), t | 61);
    return ((t ^ (t >> 14)) & 0xffffffff) / 4294967296;
  }

  bool nextBool() => nextDouble() < 0.5;

  T pick<T>(List<T> items) => items[nextInt(items.length)];
}

/// [math.Random] facade over [Mulberry32] so catalog code can keep using Random.
class SeededRandom implements math.Random {
  SeededRandom(int seed) : _rng = Mulberry32(seed);

  final Mulberry32 _rng;

  @override
  bool nextBool() => _rng.nextBool();

  @override
  double nextDouble() => _rng.nextDouble();

  @override
  int nextInt(int max) => _rng.nextInt(max);
}

int _imul(int a, int b) {
  return (a * b) & 0xffffffff;
}

double hash2(int seed, int x, int y) {
  var n = seed ^ (x * 374761393) ^ (y * 668265263);
  n = _imul(n ^ (n >> 13), 1274126177);
  return ((n ^ (n >> 16)) & 0x7fffffff) / 0x7fffffff;
}

double valueNoise(int seed, double x, double y) {
  final x0 = x.floor();
  final y0 = y.floor();
  final fx = x - x0;
  final fy = y - y0;
  final sx = fx * fx * (3 - 2 * fx);
  final sy = fy * fy * (3 - 2 * fy);
  final n00 = hash2(seed, x0, y0);
  final n10 = hash2(seed, x0 + 1, y0);
  final n01 = hash2(seed, x0, y0 + 1);
  final n11 = hash2(seed, x0 + 1, y0 + 1);
  final nx0 = n00 + (n10 - n00) * sx;
  final nx1 = n01 + (n11 - n01) * sx;
  return nx0 + (nx1 - nx0) * sy;
}

double fbm(int seed, double x, double y, {int octaves = 4}) {
  var sum = 0.0;
  var amp = 0.5;
  var freq = 1.0;
  var norm = 0.0;
  for (var i = 0; i < octaves; i++) {
    sum += valueNoise(seed + i * 19, x * freq, y * freq) * amp;
    norm += amp;
    amp *= 0.5;
    freq *= 2;
  }
  return sum / norm;
}
