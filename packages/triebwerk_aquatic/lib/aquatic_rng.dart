/// Deterministic generator so the same seed rebuilds the same water.
class AquaticRng {
  AquaticRng(int seed) : _state = seed & 0xffffffff;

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
}

int aquaticHash(int seed, int x, int y) {
  var n = seed ^ (x * 374761393) ^ (y * 668265263);
  n = _imul(n ^ (n >> 13), 1274126177);
  return (n ^ (n >> 16)) & 0x7fffffff;
}

int _imul(int a, int b) => (a * b) & 0xffffffff;
