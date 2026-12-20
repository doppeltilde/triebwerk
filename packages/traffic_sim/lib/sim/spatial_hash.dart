import 'car.dart';

/// Uniform grid for nearby-car queries. Buckets are reused between frames.
class SpatialHash {
  SpatialHash(this.cell);

  final double cell;
  final Map<int, List<Car>> _buckets = {};
  final List<List<Car>> _spare = [];

  void clear() {
    for (final bucket in _buckets.values) {
      bucket.clear();
      _spare.add(bucket);
    }
    _buckets.clear();
  }

  void insert(Car car) {
    final key = _key(car.position.x, car.position.y);
    final bucket = _buckets.putIfAbsent(key, _take);
    bucket.add(car);
  }

  void query(double x, double y, double radius, List<Car> out) {
    out.clear();
    final minX = ((x - radius) / cell).floor();
    final maxX = ((x + radius) / cell).floor();
    final minY = ((y - radius) / cell).floor();
    final maxY = ((y + radius) / cell).floor();
    for (var iy = minY; iy <= maxY; iy++) {
      for (var ix = minX; ix <= maxX; ix++) {
        final bucket = _buckets[_pack(ix, iy)];
        if (bucket == null) continue;
        out.addAll(bucket);
      }
    }
  }

  List<Car> _take() => _spare.isEmpty ? <Car>[] : _spare.removeLast();

  int _key(double x, double y) => _pack((x / cell).floor(), (y / cell).floor());

  int _pack(int x, int y) => (x * 73856093) ^ (y * 19349663);
}
