import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'coast_mask.dart';
import 'culture_names.dart';
import 'map_lab_data.dart';
import 'stable_rng.dart';
import 'terrain_regions.dart';
import 'world_theme.dart';

/// Extra ink on a terrain map: highways, a railway, and odd landmarks.
class TerrainChart {
  const TerrainChart({
    required this.highways,
    required this.railways,
    required this.curiosities,
  });

  final List<ChartSpan> highways;
  final List<ChartSpan> railways;
  final List<ChartMark> curiosities;

  String get signature {
    String spans(List<ChartSpan> items) => items
        .map((span) => span.points.map((p) => '${p.dx},${p.dy}').join('>'))
        .join(';');
    final marks = curiosities
        .map((mark) => '${mark.kind}:${mark.name}@${mark.dx},${mark.dy}')
        .join(';');
    return '${spans(highways)}|${spans(railways)}|$marks';
  }
}

class ChartSpan {
  const ChartSpan(this.points);

  final List<Offset> points;
}

class ChartMark {
  const ChartMark({
    required this.kind,
    required this.name,
    required this.dx,
    required this.dy,
  });

  final String kind;
  final String name;
  final double dx;
  final double dy;
}

/// Built from the terrain seed, so the same map always wears the same circus.
TerrainChart generateTerrainChart(MapWorld world) {
  final places = settlementLocations(world);
  if (world.style != MapStyle.terrain || places.isEmpty) {
    return const TerrainChart(highways: [], railways: [], curiosities: []);
  }

  final seed = world.terrainSeed ?? 0;
  final theme = worldThemeById(world.themeId ?? worldThemeForSeed(seed).id);
  final random = math.Random(seed * 91 + 13);
  final coast = terrainCoast(seed);
  final city =
      places.where((place) => place.background == 'city').firstOrNull ??
      places.first;

  final highways = <ChartSpan>[
    ChartSpan([
      Offset(0.05, _clampY(city.dy + 0.08)),
      Offset(city.dx, city.dy),
      Offset(0.95, _clampY(city.dy - 0.07)),
    ]),
  ];

  final railStops = _spread(places, 3);
  final railways = <ChartSpan>[
    if (railStops.length >= 2)
      ChartSpan([for (final stop in railStops) Offset(stop.dx, stop.dy)]),
  ];

  final placed = <Offset>[
    for (final place in places) Offset(place.dx, place.dy),
  ];
  final curiosities = <ChartMark>[];
  final landUses = [...theme.landUses]..shuffle(random);
  for (var index = 0; index < landUses.length; index++) {
    final kind = landUses[index];
    final anchor = _anchorFor(kind);
    final spot =
        _near(anchor, kind, places, placed, random, coast) ??
        _open(random, placed, coast);
    if (spot == null) continue;
    placed.add(spot);
    curiosities.add(
      ChartMark(
        kind: kind,
        name: _landUseName(world, kind, index),
        dx: spot.dx,
        dy: spot.dy,
      ),
    );
  }

  return TerrainChart(
    highways: highways,
    railways: railways,
    curiosities: curiosities,
  );
}

double _clampY(double y) => y.clamp(0.16, 0.84);

List<MapLocation> _spread(List<MapLocation> places, int count) {
  if (places.length < 2) return places;
  final chosen = <MapLocation>[places.first];
  while (chosen.length < count && chosen.length < places.length) {
    MapLocation? next;
    var score = -1.0;
    for (final place in places) {
      if (chosen.any((picked) => picked.id == place.id)) continue;
      final nearest = chosen
          .map((picked) => _gap(picked, place))
          .reduce(math.min);
      if (nearest > score) {
        score = nearest;
        next = place;
      }
    }
    if (next == null) break;
    chosen.add(next);
  }
  chosen.sort((a, b) => a.dx.compareTo(b.dx));
  return chosen;
}

Offset? _near(
  String anchor,
  String kind,
  List<MapLocation> places,
  List<Offset> placed,
  math.Random random,
  int coast,
) {
  final homes = places.where((place) => place.background == anchor).toList();
  if (homes.isEmpty) return null;
  final home = homes.first;
  for (var attempt = 0; attempt < 14; attempt++) {
    final angle = random.nextDouble() * math.pi * 2;
    final distance = kind == 'port' || kind == 'harbour'
        ? 0.035 + random.nextDouble() * 0.035
        : 0.09 + random.nextDouble() * 0.08;
    final spot = Offset(
      home.dx + math.cos(angle) * distance,
      home.dy + math.sin(angle) * distance,
    );
    if (_fits(spot, placed, coast)) return spot;
  }
  return null;
}

Offset? _open(math.Random random, List<Offset> placed, int coast) {
  for (var attempt = 0; attempt < 80; attempt++) {
    final spot = Offset(
      0.12 + random.nextDouble() * 0.76,
      0.16 + random.nextDouble() * 0.68,
    );
    if (_fits(spot, placed, coast)) return spot;
  }
  return null;
}

bool _fits(Offset spot, List<Offset> placed, int coast) {
  if (spot.dx < 0.07 || spot.dx > 0.93 || spot.dy < 0.12 || spot.dy > 0.9) {
    return false;
  }
  if (inWater(spot, coast)) return false;
  return placed.every((other) => (other - spot).distance >= 0.075);
}

String _anchorFor(String kind) => switch (kind) {
  'farmland' || 'pasture' || 'orchard' || 'riceTerrace' => 'plains',
  'forest' => 'forest',
  'quarry' || 'mine' => 'mountain',
  'port' || 'harbour' => 'beach',
  'station' || 'logisticsHub' || 'industrial' => 'city',
  'park' || 'ruralSettlement' => 'village',
  _ => 'town',
};

String _landUseName(MapWorld world, String kind, int index) {
  final seed = world.terrainSeed ?? 0;
  final theme = worldThemeById(world.themeId ?? worldThemeForSeed(seed).id);
  final placeName = generateCultureName(
    theme.cultureId,
    childSeed(seed, 'land-use', '$kind:$index'),
    kind: 'region',
  );
  final label = switch (kind) {
    'farmland' => 'Fields',
    'pasture' => 'Pasture',
    'industrial' => 'Works',
    'park' => 'Gardens',
    'quarry' => 'Quarry',
    'mine' => 'Mine',
    'port' || 'harbour' => 'Harbour',
    'logisticsHub' => 'Freight Yard',
    'station' => 'Station',
    'forest' => 'Woodland',
    'orchard' => 'Orchard',
    'riceTerrace' => 'Rice Terraces',
    'ruralSettlement' => 'Farmstead',
    _ => kind,
  };
  return '$placeName $label';
}

double _gap(MapLocation a, MapLocation b) {
  final dx = a.dx - b.dx;
  final dy = a.dy - b.dy;
  return math.sqrt(dx * dx + dy * dy);
}
