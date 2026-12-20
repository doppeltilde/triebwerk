import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'coast_mask.dart';
import 'map_lab_data.dart';
import 'stable_rng.dart';
import 'terrain_chart.dart';
import 'world_theme.dart';

export 'coast_mask.dart' show coastPath, coastPolygon, inWater;

/// One drawn corridor after orthogonal / 45° routing.
class RoutedSpan {
  const RoutedSpan({
    required this.points,
    this.locked = false,
    this.highway = false,
    this.number,
    this.fromId,
    this.toId,
  });

  final List<Offset> points;
  final bool locked;
  final bool highway;
  final int? number;
  final int? fromId;
  final int? toId;
}

class MapCrossing {
  const MapCrossing({required this.at, required this.overWater});

  final Offset at;
  final bool overWater;
}

class MapNetwork {
  const MapNetwork({
    required this.roads,
    required this.highways,
    required this.rails,
    required this.roundabouts,
    required this.crossings,
    required this.stations,
  });

  final List<RoutedSpan> roads;
  final List<RoutedSpan> highways;
  final List<RoutedSpan> rails;
  final List<Offset> roundabouts;
  final List<MapCrossing> crossings;
  final List<Offset> stations;
}

/// Horizontal, vertical, then a 45° run into [b].
List<Offset> routeOrtho45(Offset a, Offset b) {
  final dx = b.dx - a.dx;
  final dy = b.dy - a.dy;
  final adx = dx.abs();
  final ady = dy.abs();
  if (adx < 1.5 || ady < 1.5) return [a, b];
  if ((adx - ady).abs() < 2) return [a, b];
  final sx = dx.sign;
  final sy = dy.sign;
  if (adx > ady) {
    return [a, Offset(a.dx + (adx - ady) * sx, a.dy), b];
  }
  return [a, Offset(a.dx, a.dy + (ady - adx) * sy), b];
}

List<Offset> routePreferLand(Offset a, Offset b, int coast, Size size) {
  final first = routeOrtho45(a, b);
  final alt = _routeOther(a, b);
  final firstWet = _wetCount(first, coast, size);
  final altWet = _wetCount(alt, coast, size);
  return altWet < firstWet ? alt : first;
}

List<Offset> _routeOther(Offset a, Offset b) {
  final dx = b.dx - a.dx;
  final dy = b.dy - a.dy;
  final adx = dx.abs();
  final ady = dy.abs();
  if (adx < 1.5 || ady < 1.5) return [a, b];
  final sx = dx.sign;
  final sy = dy.sign;
  if (adx > ady) {
    return [
      a,
      Offset(a.dx, a.dy + (ady) * sy),
      Offset(a.dx + (adx - ady) * sx, b.dy),
      b,
    ];
  }
  return [
    a,
    Offset(a.dx + adx * sx, a.dy),
    Offset(b.dx, a.dy + (ady - adx) * sy),
    b,
  ];
}

Path roundedPolyline(List<Offset> points, double radius) {
  final path = Path();
  if (points.isEmpty) return path;
  if (points.length == 1) {
    path.moveTo(points.first.dx, points.first.dy);
    return path;
  }
  path.moveTo(points.first.dx, points.first.dy);
  if (points.length == 2) {
    path.lineTo(points.last.dx, points.last.dy);
    return path;
  }
  for (var i = 1; i < points.length - 1; i++) {
    final prev = points[i - 1];
    final corner = points[i];
    final next = points[i + 1];
    final inVec = corner - prev;
    final outVec = next - corner;
    final inLen = inVec.distance;
    final outLen = outVec.distance;
    if (inLen < 1 || outLen < 1) {
      path.lineTo(corner.dx, corner.dy);
      continue;
    }
    final cut = math.min(radius, math.min(inLen, outLen) * 0.45);
    final start = corner - inVec / inLen * cut;
    final end = corner + outVec / outLen * cut;
    path.lineTo(start.dx, start.dy);
    path.quadraticBezierTo(corner.dx, corner.dy, end.dx, end.dy);
  }
  path.lineTo(points.last.dx, points.last.dy);
  return path;
}

MapNetwork buildMapNetwork(MapWorld world, Size size) {
  final coast = terrainCoast(world.terrainSeed ?? 0);
  final theme = worldThemeById(
    world.themeId ?? worldThemeForSeed(world.terrainSeed ?? 0).id,
  );
  Offset at(MapLocation place) =>
      Offset(place.dx * size.width, place.dy * size.height);

  final roads = <RoutedSpan>[];
  final seen = <String>{};
  final degree = <int, int>{};
  for (final link in _primaryRoadLinks(world)) {
    final a = math.min(link.fromId, link.toId);
    final b = math.max(link.fromId, link.toId);
    if (!seen.add('$a-$b')) continue;
    final from = world.locationById(a);
    final to = world.locationById(b);
    final locked = from.locked || to.locked || link.condition != null;
    roads.add(
      RoutedSpan(
        points: _organicRoad(
          routePreferLand(at(from), at(to), coast, size),
          coast: coast,
          size: size,
          seed: childSeed(world.terrainSeed ?? 0, 'road', '$a-$b'),
          style: theme.roadStyle,
        ),
        locked: locked,
        fromId: a,
        toId: b,
      ),
    );
    if (!locked) {
      degree[a] = (degree[a] ?? 0) + 1;
      degree[b] = (degree[b] ?? 0) + 1;
    }
  }

  final chart = generateTerrainChart(world);
  final highways = <RoutedSpan>[];
  for (var i = 0; i < chart.highways.length; i++) {
    final span = chart.highways[i];
    final raw = [
      for (final point in span.points)
        Offset(point.dx * size.width, point.dy * size.height),
    ];
    highways.add(
      RoutedSpan(
        points: [
          for (final point in _routeChain(raw, coast, size))
            _inland(point, coast, size),
        ],
        highway: true,
        number: i + 1,
      ),
    );
  }

  final rails = <RoutedSpan>[];
  final stations = <Offset>[];
  for (final span in chart.railways) {
    final raw = [
      for (final point in span.points)
        Offset(point.dx * size.width, point.dy * size.height),
    ];
    stations.addAll(raw);
    rails.add(
      RoutedSpan(
        points: _keepOnLand(_routeChain(raw, coast, size), coast, size),
      ),
    );
  }

  final roundabouts = <Offset>[
    for (final place in world.locations)
      if ((degree[place.id] ?? 0) >= 3 || place.background == 'city') at(place),
  ];

  final crossings = _deduplicateCrossings([
    ..._crossings(
      roads.where((span) => !span.locked).toList(),
      rails,
      coast,
      size,
    ),
    ..._waterCrossings([...roads, ...highways, ...rails], coast, size),
  ]);

  return MapNetwork(
    roads: roads,
    highways: highways,
    rails: rails,
    roundabouts: roundabouts,
    crossings: crossings,
    stations: stations,
  );
}

List<MapLink> _primaryRoadLinks(MapWorld world) {
  if (world.links.length <= 2) return world.links;
  final city =
      world.locations
          .where((place) => place.background == 'city')
          .firstOrNull ??
      world.locations.firstOrNull;
  if (city == null) return world.links;
  final target = (world.links.length + 1) ~/ 2;

  int priority(MapLink link) {
    final from = world.locationById(link.fromId);
    final to = world.locationById(link.toId);
    if (from.id == city.id || to.id == city.id) return 0;
    if (from.background == 'town' ||
        from.background == 'village' ||
        to.background == 'town' ||
        to.background == 'village') {
      return 1;
    }
    return 2;
  }

  final sorted = [...world.links]
    ..sort((a, b) {
      final byPriority = priority(a).compareTo(priority(b));
      if (byPriority != 0) return byPriority;
      final fromA = world.locationById(a.fromId);
      final toA = world.locationById(a.toId);
      final fromB = world.locationById(b.fromId);
      final toB = world.locationById(b.toId);
      final distanceA =
          (Offset(fromA.dx, fromA.dy) - Offset(toA.dx, toA.dy)).distance;
      final distanceB =
          (Offset(fromB.dx, fromB.dy) - Offset(toB.dx, toB.dy)).distance;
      if (distanceA != distanceB) return distanceA.compareTo(distanceB);
      return math.min(a.fromId, a.toId).compareTo(math.min(b.fromId, b.toId));
    });
  return sorted.take(target).toList();
}

List<Offset> _organicRoad(
  List<Offset> route, {
  required int coast,
  required Size size,
  required int seed,
  required String style,
}) {
  if (route.length < 2) return route;
  final random = Mulberry32(seed);
  final maximumBend = math.min(switch (style) {
    'grid' => 0.0,
    'axial' => 5.0,
    'riverLinear' => 9.0,
    'radial' => 12.0,
    'medina' => 14.0,
    'canyon' => 18.0,
    _ => 10.0,
  }, size.shortestSide * 0.035);
  final points = <Offset>[route.first];
  for (var i = 0; i < route.length - 1; i++) {
    final start = route[i];
    final end = route[i + 1];
    final span = end - start;
    final length = span.distance;
    if (length >= 70) {
      final normal = Offset(-span.dy / length, span.dx / length);
      final bend = (random.nextDouble() * 2 - 1) * maximumBend;
      final midpoint = Offset.lerp(start, end, 0.5)!;
      var candidate = midpoint + normal * bend;
      bool wet(Offset point) =>
          inWater(Offset(point.dx / size.width, point.dy / size.height), coast);
      if (wet(candidate)) candidate = midpoint - normal * bend;
      if (!wet(candidate) && (candidate - midpoint).distance > 3) {
        points.add(candidate);
      }
    }
    points.add(end);
  }
  return points;
}

List<Offset> _keepOnLand(List<Offset> points, int coast, Size size) {
  if (points.length < 3) return points;
  return [
    points.first,
    for (final point in points.skip(1).take(points.length - 2))
      _inland(point, coast, size),
    points.last,
  ];
}

bool _nearShore(Offset n, int coast) {
  const deltas = [
    Offset(0.02, 0),
    Offset(-0.02, 0),
    Offset(0, 0.02),
    Offset(0, -0.02),
    Offset(0.03, 0.03),
    Offset(-0.03, 0.03),
  ];
  return deltas.any((delta) => inWater(n + delta, coast));
}

Offset _inland(Offset point, int coast, Size size) {
  var current = point;
  for (var step = 0; step < 40; step++) {
    final n = Offset(current.dx / size.width, current.dy / size.height);
    if (!inWater(n, coast) && !_nearShore(n, coast)) return current;
    final center = Offset(size.width * 0.5, size.height * 0.5);
    current = Offset.lerp(current, center, 0.12)!;
  }
  return current;
}

List<Offset> _routeChain(List<Offset> raw, int coast, Size size) {
  if (raw.length < 2) return raw;
  final points = <Offset>[raw.first];
  for (var i = 0; i < raw.length - 1; i++) {
    final piece = routePreferLand(raw[i], raw[i + 1], coast, size);
    points.addAll(piece.skip(1));
  }
  return points;
}

List<MapCrossing> _crossings(
  List<RoutedSpan> roads,
  List<RoutedSpan> rails,
  int coast,
  Size size,
) {
  final hits = <MapCrossing>[];
  void consider(List<Offset> a, List<Offset> b) {
    for (var i = 0; i < a.length - 1; i++) {
      for (var j = 0; j < b.length - 1; j++) {
        final hit = segmentHit(a[i], a[i + 1], b[j], b[j + 1]);
        if (hit == null) continue;
        if (_nearEnd(hit, a) || _nearEnd(hit, b)) continue;
        hits.add(
          MapCrossing(
            at: hit,
            overWater: inWater(
              Offset(hit.dx / size.width, hit.dy / size.height),
              coast,
            ),
          ),
        );
      }
    }
  }

  for (final road in roads) {
    for (final rail in rails) {
      consider(road.points, rail.points);
    }
  }
  return hits;
}

List<MapCrossing> _deduplicateCrossings(List<MapCrossing> crossings) {
  const spacing = 18.0;
  final unique = <MapCrossing>[];
  for (final crossing in crossings) {
    final duplicate = unique.any(
      (existing) =>
          existing.overWater == crossing.overWater &&
          (existing.at - crossing.at).distance < spacing,
    );
    if (!duplicate) unique.add(crossing);
  }
  return unique;
}

List<MapCrossing> _waterCrossings(
  List<RoutedSpan> spans,
  int coast,
  Size size,
) {
  final hits = <MapCrossing>[];
  for (final span in spans) {
    for (var i = 0; i < span.points.length - 1; i++) {
      final a = span.points[i];
      final b = span.points[i + 1];
      var wasWet = inWater(
        Offset(a.dx / size.width, a.dy / size.height),
        coast,
      );
      for (var step = 1; step <= 12; step++) {
        final t = step / 12;
        final point = Offset.lerp(a, b, t)!;
        final wet = inWater(
          Offset(point.dx / size.width, point.dy / size.height),
          coast,
        );
        if (wet != wasWet) {
          hits.add(MapCrossing(at: point, overWater: true));
          wasWet = wet;
        }
      }
    }
  }
  return hits;
}

bool _nearEnd(Offset hit, List<Offset> points) {
  return (hit - points.first).distance < 18 ||
      (hit - points.last).distance < 18;
}

Offset? segmentHit(Offset a, Offset b, Offset c, Offset d) {
  final den = (a.dx - b.dx) * (c.dy - d.dy) - (a.dy - b.dy) * (c.dx - d.dx);
  if (den.abs() < 0.0001) return null;
  final t =
      ((a.dx - c.dx) * (c.dy - d.dy) - (a.dy - c.dy) * (c.dx - d.dx)) / den;
  final u =
      ((a.dx - c.dx) * (a.dy - b.dy) - (a.dy - c.dy) * (a.dx - b.dx)) / den;
  if (t <= 0.02 || t >= 0.98 || u <= 0.02 || u >= 0.98) return null;
  return Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t);
}

int _wetCount(List<Offset> points, int coast, Size size) {
  var wet = 0;
  for (var i = 0; i < points.length - 1; i++) {
    for (var step = 0; step <= 6; step++) {
      final point = Offset.lerp(points[i], points[i + 1], step / 6)!;
      if (inWater(
        Offset(point.dx / size.width, point.dy / size.height),
        coast,
      )) {
        wet++;
      }
    }
  }
  return wet;
}

double polylineLength(List<Offset> points) {
  var length = 0.0;
  for (var i = 0; i < points.length - 1; i++) {
    length += (points[i + 1] - points[i]).distance;
  }
  return length;
}

({Offset at, Offset dir}) samplePolyline(List<Offset> points, double distance) {
  var walked = 0.0;
  for (var i = 0; i < points.length - 1; i++) {
    final a = points[i];
    final b = points[i + 1];
    final span = (b - a).distance;
    if (span <= 0) continue;
    if (walked + span >= distance) {
      final t = ((distance - walked) / span).clamp(0.0, 1.0);
      return (at: Offset.lerp(a, b, t)!, dir: (b - a) / span);
    }
    walked += span;
  }
  final last = points.last;
  final prev = points[points.length - 2];
  final span = (last - prev).distance;
  return (at: last, dir: span == 0 ? const Offset(1, 0) : (last - prev) / span);
}

bool nearAnyRoad(Offset point, MapNetwork network, double radius) {
  bool near(List<RoutedSpan> spans) {
    for (final span in spans) {
      for (var i = 0; i < span.points.length - 1; i++) {
        if (_distToSegment(point, span.points[i], span.points[i + 1]) <
            radius) {
          return true;
        }
      }
    }
    return false;
  }

  return near(network.roads) || near(network.highways) || near(network.rails);
}

double _distToSegment(Offset p, Offset a, Offset b) {
  final span = b - a;
  final length = span.distanceSquared;
  if (length == 0) return (p - a).distance;
  final t = (((p - a).dx * span.dx + (p - a).dy * span.dy) / length).clamp(
    0.0,
    1.0,
  );
  return (p - (a + span * t)).distance;
}
