import 'package:material_ui/material_ui.dart';

/// One Voronoi cell clipped to [bounds].
class VoronoiCell {
  const VoronoiCell({
    required this.index,
    required this.site,
    required this.polygon,
  });

  final int index;
  final Offset site;
  final List<Offset> polygon;
}

const _unitBounds = Rect.fromLTRB(0, 0, 1, 1);

/// Builds a Voronoi diagram by clipping each site against every other site.
List<VoronoiCell> buildVoronoiCells(
  List<Offset> sites, {
  Rect bounds = _unitBounds,
}) {
  if (sites.isEmpty) return const [];
  final cells = <VoronoiCell>[];
  for (var i = 0; i < sites.length; i++) {
    var polygon = _rectPolygon(bounds);
    final site = sites[i];
    for (var j = 0; j < sites.length; j++) {
      if (i == j) continue;
      if ((sites[j] - site).distanceSquared < 1e-16) continue;
      polygon = clipCloserTo(polygon, site, sites[j]);
      if (polygon.length < 3) break;
    }
    if (polygon.length >= 3) {
      cells.add(VoronoiCell(index: i, site: site, polygon: polygon));
    }
  }
  return cells;
}

/// Keeps the part of [polygon] that is closer to [keep] than to [other].
List<Offset> clipCloserTo(List<Offset> polygon, Offset keep, Offset other) {
  if (polygon.isEmpty) return polygon;
  final clipped = <Offset>[];
  var previous = polygon.last;
  var previousInside = _closerOrEqual(previous, keep, other);
  for (final current in polygon) {
    final currentInside = _closerOrEqual(current, keep, other);
    if (currentInside) {
      if (!previousInside) {
        clipped.add(_bisectorHit(previous, current, keep, other));
      }
      clipped.add(current);
    } else if (previousInside) {
      clipped.add(_bisectorHit(previous, current, keep, other));
    }
    previous = current;
    previousInside = currentInside;
  }
  return clipped;
}

Offset polygonCentroid(List<Offset> polygon) {
  if (polygon.isEmpty) return Offset.zero;
  if (polygon.length < 3) {
    var x = 0.0;
    var y = 0.0;
    for (final point in polygon) {
      x += point.dx;
      y += point.dy;
    }
    return Offset(x / polygon.length, y / polygon.length);
  }
  var twiceArea = 0.0;
  var cx = 0.0;
  var cy = 0.0;
  for (var i = 0; i < polygon.length; i++) {
    final a = polygon[i];
    final b = polygon[(i + 1) % polygon.length];
    final cross = a.dx * b.dy - b.dx * a.dy;
    twiceArea += cross;
    cx += (a.dx + b.dx) * cross;
    cy += (a.dy + b.dy) * cross;
  }
  if (twiceArea.abs() < 1e-12) {
    var x = 0.0;
    var y = 0.0;
    for (final point in polygon) {
      x += point.dx;
      y += point.dy;
    }
    return Offset(x / polygon.length, y / polygon.length);
  }
  return Offset(cx / (3 * twiceArea), cy / (3 * twiceArea));
}

bool polygonContains(List<Offset> polygon, Offset point) {
  var inside = false;
  for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    final a = polygon[i];
    final b = polygon[j];
    final crosses =
        (a.dy > point.dy) != (b.dy > point.dy) &&
        point.dx < (b.dx - a.dx) * (point.dy - a.dy) / (b.dy - a.dy) + a.dx;
    if (crosses) inside = !inside;
  }
  return inside;
}

List<Offset> _rectPolygon(Rect bounds) => [
  Offset(bounds.left, bounds.top),
  Offset(bounds.right, bounds.top),
  Offset(bounds.right, bounds.bottom),
  Offset(bounds.left, bounds.bottom),
];

bool _closerOrEqual(Offset point, Offset keep, Offset other) {
  return (point - keep).distanceSquared <=
      (point - other).distanceSquared + 1e-12;
}

Offset _bisectorHit(Offset from, Offset to, Offset keep, Offset other) {
  final delta = to - from;
  final fromKeep = from - keep;
  final fromOther = from - other;
  final denom =
      2 *
      ((fromKeep.dx - fromOther.dx) * delta.dx +
          (fromKeep.dy - fromOther.dy) * delta.dy);
  if (denom.abs() < 1e-18) return from;
  final t =
      ((fromOther.dx * fromOther.dx + fromOther.dy * fromOther.dy) -
          (fromKeep.dx * fromKeep.dx + fromKeep.dy * fromKeep.dy)) /
      denom;
  final clamped = t.clamp(0.0, 1.0);
  return Offset(from.dx + delta.dx * clamped, from.dy + delta.dy * clamped);
}
