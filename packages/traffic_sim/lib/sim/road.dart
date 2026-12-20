import 'dart:math' as math;

import 'vec2.dart';

enum NodeType { normal, junction, roundabout, endpoint }

class RoadNode {
  RoadNode({required this.id, required this.pos, required this.type});

  final String id;
  final Vec2 pos;
  NodeType type;
}

/// A road between two nodes, with cached arc lengths along a smoothed polyline.
class RoadEdge {
  RoadEdge({
    required this.id,
    required this.from,
    required this.to,
    required List<Vec2> points,
    required this.speedLimit,
    this.oneWay = false,
    this.isBridge = false,
    this.isHighway = false,
    this.highwayNumber = 1,
  }) : points = List.unmodifiable(points),
       cumulative = _measure(points),
       length = _measure(points).last;

  final String id;
  final String from;
  final String to;
  final List<Vec2> points;
  final List<double> cumulative;
  final double length;
  double speedLimit;
  bool oneWay;
  final bool isBridge;
  final bool isHighway;
  final int highwayNumber;

  /// Point at [distance] along the edge, clamped to the ends.
  Vec2 pointAt(double distance) {
    final d = distance.clamp(0, length).toDouble();
    if (points.length == 1) return points.first;
    var i = _segment(d);
    final start = cumulative[i];
    final span = cumulative[i + 1] - start;
    final t = span <= 0 ? 0.0 : (d - start) / span;
    return points[i].lerp(points[i + 1], t);
  }

  /// Unit tangent at [distance].
  Vec2 tangentAt(double distance) {
    if (points.length < 2) return const Vec2(1, 0);
    final d = distance.clamp(0, length).toDouble();
    final i = _segment(d);
    final delta = points[i + 1] - points[i];
    final tangent = delta.normalized;
    return tangent.lengthSquared == 0 ? const Vec2(1, 0) : tangent;
  }

  /// Absolute heading change per world unit, used to slow cars in curves.
  double curvatureAt(double distance) {
    if (length < 2) return 0;
    final a = tangentAt(math.max(0, distance - 4)).angle;
    final b = tangentAt(math.min(length, distance + 4)).angle;
    return angleDelta(a, b).abs() / 8;
  }

  int _segment(double distance) {
    var lo = 0;
    var hi = cumulative.length - 2;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (cumulative[mid] <= distance) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }

  static List<double> _measure(List<Vec2> points) {
    final cumulative = <double>[0];
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      total += (points[i] - points[i - 1]).length;
      cumulative.add(total);
    }
    return cumulative;
  }
}

/// Smooth a control polyline with a Catmull-Rom spline.
List<Vec2> smoothPolyline(List<Vec2> controls, {int steps = 6}) {
  if (controls.length < 3) return List.of(controls);
  final out = <Vec2>[controls.first];
  for (var i = 0; i < controls.length - 1; i++) {
    final p0 = controls[i == 0 ? 0 : i - 1];
    final p1 = controls[i];
    final p2 = controls[i + 1];
    final p3 = controls[i + 2 < controls.length ? i + 2 : controls.length - 1];
    for (var s = 1; s <= steps; s++) {
      final t = s / steps;
      out.add(_catmull(p0, p1, p2, p3, t));
    }
  }
  return out;
}

Vec2 _catmull(Vec2 p0, Vec2 p1, Vec2 p2, Vec2 p3, double t) {
  final t2 = t * t;
  final t3 = t2 * t;
  return Vec2(
    0.5 *
        ((2 * p1.x) +
            (-p0.x + p2.x) * t +
            (2 * p0.x - 5 * p1.x + 4 * p2.x - p3.x) * t2 +
            (-p0.x + 3 * p1.x - 3 * p2.x + p3.x) * t3),
    0.5 *
        ((2 * p1.y) +
            (-p0.y + p2.y) * t +
            (2 * p0.y - 5 * p1.y + 4 * p2.y - p3.y) * t2 +
            (-p0.y + 3 * p1.y - 3 * p2.y + p3.y) * t3),
  );
}
