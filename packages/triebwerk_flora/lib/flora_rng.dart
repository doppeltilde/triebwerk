/// Small deterministic generator so the same seed grows the same plant.
class FloraRng {
  FloraRng(int seed) : _state = seed & 0x7fffffff;

  int _state;

  int nextInt(int max) {
    if (max <= 0) return 0;
    return (nextDouble() * max).floor().clamp(0, max - 1);
  }

  double nextDouble() {
    _state = (_state * 1664525 + 1013904223) & 0x7fffffff;
    return _state / 0x80000000;
  }
}
