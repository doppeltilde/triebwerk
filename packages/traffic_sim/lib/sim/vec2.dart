import 'dart:math' as math;

/// Immutable 2D vector used by the simulation and the renderer.
class Vec2 {
  const Vec2(this.x, this.y);

  static const zero = Vec2(0, 0);

  final double x;
  final double y;

  Vec2 operator +(Vec2 other) => Vec2(x + other.x, y + other.y);

  Vec2 operator -(Vec2 other) => Vec2(x - other.x, y - other.y);

  Vec2 operator *(double scale) => Vec2(x * scale, y * scale);

  double get length => math.sqrt(x * x + y * y);

  double get lengthSquared => x * x + y * y;

  /// Unit vector, or zero when this vector has no length.
  Vec2 get normalized {
    final len = length;
    if (len == 0) return zero;
    return Vec2(x / len, y / len);
  }

  double dot(Vec2 other) => x * other.x + y * other.y;

  Vec2 lerp(Vec2 other, double t) =>
      Vec2(x + (other.x - x) * t, y + (other.y - y) * t);

  /// Angle in radians, from the positive x axis.
  double get angle => math.atan2(y, x);

  /// Left-hand normal of this vector.
  Vec2 get normal => Vec2(-y, x);

  @override
  bool operator ==(Object other) =>
      other is Vec2 && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'Vec2($x, $y)';
}

/// Shortest signed turn from [from] to [to], in radians.
double angleDelta(double from, double to) {
  var delta = (to - from) % (math.pi * 2);
  if (delta > math.pi) delta -= math.pi * 2;
  if (delta < -math.pi) delta += math.pi * 2;
  return delta;
}

/// Blend two headings along the shortest arc.
double lerpAngle(double from, double to, double t) =>
    from + angleDelta(from, to) * t;
