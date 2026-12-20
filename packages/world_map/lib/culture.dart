import 'package:material_ui/material_ui.dart';

import 'biome.dart';
import 'culture_names.dart';
import 'stable_rng.dart';
import 'coast_mask.dart';
import 'world_theme.dart';

enum StreetPattern {
  grid,
  radial,
  organic,
  axial,
  riverLinear,
  circularCamp,
  terraced,
  suburban,
  medina,
}

enum RoofShape {
  gable,
  hip,
  flat,
  dome,
  cone,
  curvedTile,
  barrel,
  tent,
  stilt,
  thatch,
}

class CultureKit {
  const CultureKit({
    required this.id,
    required this.label,
    required this.pattern,
    required this.roofs,
    required this.walls,
    required this.accents,
    required this.landmark,
    required this.vehicle,
    required this.favouredBiomes,
  });

  final String id;
  final String label;
  final StreetPattern pattern;
  final List<RoofShape> roofs;
  final List<Color> walls;
  final List<Color> accents;
  final String landmark;
  final String vehicle;
  final List<Biome> favouredBiomes;
}

const cultureKits = <CultureKit>[
  CultureKit(
    id: 'angloFantasy',
    label: 'Anglo-fantasy',
    pattern: StreetPattern.organic,
    roofs: [RoofShape.gable, RoofShape.hip, RoofShape.thatch],
    walls: [Color(0xFFE8D7B8), Color(0xFFD8C4A0), Color(0xFFC4B090)],
    accents: [Color(0xFF8C4A32), Color(0xFF4A5C48)],
    landmark: 'market square',
    vehicle: 'cart',
    favouredBiomes: [Biome.temperate, Biome.boreal],
  ),
  CultureKit(
    id: 'westernEuropean',
    label: 'Western European',
    pattern: StreetPattern.organic,
    roofs: [RoofShape.gable, RoofShape.hip],
    walls: [Color(0xFFE8DCC8), Color(0xFFD0C0A8), Color(0xFFB8A088)],
    accents: [Color(0xFF6A4030), Color(0xFF3E4A58)],
    landmark: 'church spire',
    vehicle: 'cart',
    favouredBiomes: [Biome.temperate, Biome.mediterranean],
  ),
  CultureKit(
    id: 'mediterranean',
    label: 'Mediterranean',
    pattern: StreetPattern.organic,
    roofs: [RoofShape.barrel, RoofShape.flat],
    walls: [Color(0xFFF4EDE0), Color(0xFFE8D8C0), Color(0xFFD8C4A8)],
    accents: [Color(0xFFC46A3A), Color(0xFF4A7A88)],
    landmark: 'piazza fountain',
    vehicle: 'scooter',
    favouredBiomes: [Biome.mediterranean, Biome.savanna],
  ),
  CultureKit(
    id: 'easternEuropean',
    label: 'Eastern European',
    pattern: StreetPattern.radial,
    roofs: [RoofShape.gable, RoofShape.hip, RoofShape.dome],
    walls: [Color(0xFFE8C8B0), Color(0xFFD8E0C8), Color(0xFFC8D0E0)],
    accents: [Color(0xFF8C3A3A), Color(0xFF3A5A48)],
    landmark: 'arcaded square',
    vehicle: 'tram',
    favouredBiomes: [Biome.temperate, Biome.steppe],
  ),
  CultureKit(
    id: 'russian',
    label: 'Russian',
    pattern: StreetPattern.radial,
    roofs: [RoofShape.gable, RoofShape.dome],
    walls: [Color(0xFFD8C4A0), Color(0xFFE8E0D0), Color(0xFFC4A888)],
    accents: [Color(0xFF8C3030), Color(0xFF3A4A68)],
    landmark: 'hill fort',
    vehicle: 'cart',
    favouredBiomes: [Biome.boreal, Biome.steppe, Biome.tundra],
  ),
  CultureKit(
    id: 'nordic',
    label: 'Nordic',
    pattern: StreetPattern.riverLinear,
    roofs: [RoofShape.gable, RoofShape.thatch],
    walls: [Color(0xFFC4503A), Color(0xFFE0C060), Color(0xFFD8A050)],
    accents: [Color(0xFF3A4A58), Color(0xFF2F4A40)],
    landmark: 'harbour sheds',
    vehicle: 'boat',
    favouredBiomes: [Biome.boreal, Biome.tundra, Biome.alpine],
  ),
  CultureKit(
    id: 'alpine',
    label: 'Alpine',
    pattern: StreetPattern.terraced,
    roofs: [RoofShape.gable, RoofShape.hip],
    walls: [Color(0xFFD8C4A0), Color(0xFFC4B090), Color(0xFFE8DCC8)],
    accents: [Color(0xFF6A4030), Color(0xFF4A6A48)],
    landmark: 'chapel',
    vehicle: 'cable car',
    favouredBiomes: [Biome.alpine, Biome.mountains],
  ),
  CultureKit(
    id: 'middleEastern',
    label: 'Middle Eastern',
    pattern: StreetPattern.medina,
    roofs: [RoofShape.flat, RoofShape.dome],
    walls: [Color(0xFFE0C090), Color(0xFFD4B078), Color(0xFFC4A068)],
    accents: [Color(0xFF4A7A78), Color(0xFF8C5A32)],
    landmark: 'courtyard gate',
    vehicle: 'cart',
    favouredBiomes: [Biome.desert, Biome.badlands, Biome.mediterranean],
  ),
  CultureKit(
    id: 'westAfrican',
    label: 'West African',
    pattern: StreetPattern.organic,
    roofs: [RoofShape.cone, RoofShape.flat],
    walls: [Color(0xFFC4925A), Color(0xFFB07A48), Color(0xFFD4A86A)],
    accents: [Color(0xFF6A4030), Color(0xFF3E5A40)],
    landmark: 'meeting tree',
    vehicle: 'cart',
    favouredBiomes: [Biome.savanna, Biome.desert, Biome.jungle],
  ),
  CultureKit(
    id: 'swahili',
    label: 'Swahili coast',
    pattern: StreetPattern.riverLinear,
    roofs: [RoofShape.flat, RoofShape.hip],
    walls: [Color(0xFFE8DCC8), Color(0xFFD8C8B0), Color(0xFFC8B8A0)],
    accents: [Color(0xFF3A6A68), Color(0xFF8C5A32)],
    landmark: 'harbour',
    vehicle: 'dhow',
    favouredBiomes: [Biome.tropicalCoast, Biome.savanna],
  ),
  CultureKit(
    id: 'southernAfrican',
    label: 'Southern African',
    pattern: StreetPattern.circularCamp,
    roofs: [RoofShape.thatch, RoofShape.cone],
    walls: [Color(0xFFD8C4A0), Color(0xFFC4A878), Color(0xFFB09068)],
    accents: [Color(0xFF6A4A30), Color(0xFF4A5A38)],
    landmark: 'homestead ring',
    vehicle: 'cart',
    favouredBiomes: [Biome.savanna, Biome.steppe],
  ),
  CultureKit(
    id: 'northAmerican',
    label: 'North American',
    pattern: StreetPattern.suburban,
    roofs: [RoofShape.gable, RoofShape.hip],
    walls: [Color(0xFFE8E0D4), Color(0xFFD0C8B8), Color(0xFFC4B8A8)],
    accents: [Color(0xFF8C3A32), Color(0xFF3A5A78)],
    landmark: 'main street',
    vehicle: 'car',
    favouredBiomes: [Biome.temperate, Biome.steppe, Biome.boreal],
  ),
  CultureKit(
    id: 'latinAmerican',
    label: 'Latin American',
    pattern: StreetPattern.grid,
    roofs: [RoofShape.barrel, RoofShape.flat],
    walls: [Color(0xFFE8C070), Color(0xFFD87858), Color(0xFF70A8A0)],
    accents: [Color(0xFF8C3A32), Color(0xFF3A5A48)],
    landmark: 'plaza mayor',
    vehicle: 'bus',
    favouredBiomes: [Biome.tropicalCoast, Biome.jungle, Biome.savanna],
  ),
  CultureKit(
    id: 'andean',
    label: 'Andean',
    pattern: StreetPattern.terraced,
    roofs: [RoofShape.thatch, RoofShape.flat],
    walls: [Color(0xFFC4A070), Color(0xFFB08858), Color(0xFFD8C4A0)],
    accents: [Color(0xFF8C3A32), Color(0xFF3A5A68)],
    landmark: 'plaza church',
    vehicle: 'cart',
    favouredBiomes: [Biome.mountains, Biome.alpine, Biome.steppe],
  ),
  CultureKit(
    id: 'chinese',
    label: 'Chinese',
    pattern: StreetPattern.axial,
    roofs: [RoofShape.hip, RoofShape.curvedTile],
    walls: [Color(0xFFE8D8C0), Color(0xFFD0C0A0), Color(0xFFC4B090)],
    accents: [Color(0xFF8C3030), Color(0xFF3A4A40)],
    landmark: 'gate tower',
    vehicle: 'cart',
    favouredBiomes: [Biome.temperate, Biome.wetlands, Biome.mountains],
  ),
  CultureKit(
    id: 'japanese',
    label: 'Japanese',
    pattern: StreetPattern.grid,
    roofs: [RoofShape.curvedTile, RoofShape.hip],
    walls: [Color(0xFFE8DCC8), Color(0xFFD0C4B0), Color(0xFFB8A890)],
    accents: [Color(0xFF8C3A32), Color(0xFF3A4A40)],
    landmark: 'shrine gate',
    vehicle: 'tram',
    favouredBiomes: [Biome.temperate, Biome.mountains, Biome.tropicalCoast],
  ),
  CultureKit(
    id: 'korean',
    label: 'Korean',
    pattern: StreetPattern.organic,
    roofs: [RoofShape.curvedTile, RoofShape.thatch],
    walls: [Color(0xFFE8DCC8), Color(0xFFD8C8B0), Color(0xFFC4B8A0)],
    accents: [Color(0xFF3A5A48), Color(0xFF8C4030)],
    landmark: 'palace gate',
    vehicle: 'cart',
    favouredBiomes: [Biome.temperate, Biome.mountains],
  ),
  CultureKit(
    id: 'mongolian',
    label: 'Mongolian',
    pattern: StreetPattern.circularCamp,
    roofs: [RoofShape.tent, RoofShape.dome],
    walls: [Color(0xFFE8E0D0), Color(0xFFD8D0C0), Color(0xFFC8C0B0)],
    accents: [Color(0xFF8C5A32), Color(0xFF3A5A68)],
    landmark: 'cairn',
    vehicle: 'cart',
    favouredBiomes: [Biome.steppe, Biome.tundra],
  ),
  CultureKit(
    id: 'southeastAsian',
    label: 'Southeast Asian',
    pattern: StreetPattern.riverLinear,
    roofs: [RoofShape.stilt, RoofShape.gable, RoofShape.hip],
    walls: [Color(0xFFD8C4A0), Color(0xFFC4A878), Color(0xFFE0D0B0)],
    accents: [Color(0xFF8C4A32), Color(0xFF3A6A58)],
    landmark: 'stupa',
    vehicle: 'scooter',
    favouredBiomes: [Biome.jungle, Biome.wetlands, Biome.tropicalCoast],
  ),
  CultureKit(
    id: 'southAsian',
    label: 'South Asian',
    pattern: StreetPattern.organic,
    roofs: [RoofShape.flat, RoofShape.dome],
    walls: [Color(0xFFE0C090), Color(0xFFD4A878), Color(0xFFC49068)],
    accents: [Color(0xFF8C3A32), Color(0xFF3A5A78)],
    landmark: 'stepped well',
    vehicle: 'rickshaw',
    favouredBiomes: [Biome.savanna, Biome.wetlands, Biome.jungle],
  ),
  CultureKit(
    id: 'pacific',
    label: 'Pacific',
    pattern: StreetPattern.riverLinear,
    roofs: [RoofShape.thatch, RoofShape.stilt],
    walls: [Color(0xFFE8D8B0), Color(0xFFD4C090), Color(0xFFC4B080)],
    accents: [Color(0xFF3A6A68), Color(0xFF8C5A32)],
    landmark: 'lagoon village',
    vehicle: 'canoe',
    favouredBiomes: [Biome.tropicalCoast, Biome.jungle],
  ),
];

CultureKit cultureById(String id) {
  return cultureKits.firstWhere(
    (kit) => kit.id == id,
    orElse: () => cultureKits.first,
  );
}

class CultureRegion {
  const CultureRegion({
    required this.center,
    required this.cultureId,
    required this.seed,
  });

  final Offset center;
  final String cultureId;
  final int seed;
}

List<CultureRegion> generateCultureRegions(int worldSeed) {
  final rng = Mulberry32(childSeed(worldSeed, 'world', 'cultures'));
  final theme = worldThemeForSeed(worldSeed);
  final coast = terrainCoast(worldSeed);
  final regions = <CultureRegion>[];
  for (var i = 0; i < 4; i++) {
    Offset? center;
    for (var attempt = 0; attempt < 60; attempt++) {
      final candidate = Offset(
        0.12 + rng.nextDouble() * 0.76,
        0.12 + rng.nextDouble() * 0.76,
      );
      if (!inWater(candidate, coast)) {
        center = candidate;
        break;
      }
    }
    if (center == null) continue;
    regions.add(
      CultureRegion(
        center: center,
        cultureId: theme.cultureId,
        seed: childSeed(worldSeed, 'culture', '$i'),
      ),
    );
  }
  if (regions.isEmpty) {
    regions.add(
      CultureRegion(
        center: const Offset(0.5, 0.5),
        cultureId: theme.cultureId,
        seed: childSeed(worldSeed, 'culture', 'fallback'),
      ),
    );
  }
  return regions;
}

CultureRegion cultureAt(int worldSeed, Offset point) {
  return _nearestCultureRegion(generateCultureRegions(worldSeed), point);
}

Map<int, String> assignSettlementCultures(
  int worldSeed,
  Map<int, Offset> positions,
) {
  final cultureId = worldThemeForSeed(worldSeed).cultureId;
  return {for (final id in positions.keys) id: cultureId};
}

CultureRegion _nearestCultureRegion(List<CultureRegion> regions, Offset point) {
  var best = regions.first;
  var bestDist = double.infinity;
  for (final region in regions) {
    final dist = biomeDistance(point, region.center);
    if (dist < bestDist) {
      bestDist = dist;
      best = region;
    }
  }
  return best;
}

String cultureStreetName(String cultureId, int seed) {
  return generateCultureName(cultureId, seed, kind: 'street');
}
