import 'package:material_ui/material_ui.dart';

import 'biome.dart';
import 'culture.dart';
import 'map_lab_data.dart';
import 'stable_rng.dart';
import 'world_theme.dart';

class AtlasPlace {
  const AtlasPlace({
    required this.id,
    required this.type,
    required this.parentId,
    required this.seed,
    required this.name,
    required this.position,
    required this.role,
    required this.biomeId,
    required this.cultureId,
    this.nearestTownId,
  });

  final String id;
  final String type;
  final String? parentId;
  final int seed;
  final String name;
  final Offset position;
  final String role;
  final String biomeId;
  final String cultureId;
  final String? nearestTownId;
}

class AtlasIndex {
  const AtlasIndex({
    required this.worldSeed,
    required this.places,
    required this.regions,
    required this.themeId,
  });

  final int worldSeed;
  final List<AtlasPlace> places;
  final List<CultureRegion> regions;
  final String themeId;

  AtlasPlace? byId(String id) {
    for (final place in places) {
      if (place.id == id) return place;
    }
    return null;
  }

  String signature() {
    return places
        .map(
          (place) =>
              '$themeId:${place.id}:${place.biomeId}:${place.cultureId}:${place.seed}',
        )
        .join('|');
  }
}

AtlasIndex buildAtlasIndex(MapWorld world) {
  final seed = world.terrainSeed ?? 0;
  final field = TerrainField(seed);
  final regions = generateCultureRegions(seed);
  final theme = worldThemeById(world.themeId ?? worldThemeForSeed(seed).id);
  final cultureIds = assignSettlementCultures(seed, {
    for (final location in world.locations)
      location.id: Offset(location.dx, location.dy),
  });
  final city = world.locations
      .where((location) => location.background == 'city')
      .firstOrNull;
  final worldCultureId = city == null ? theme.cultureId : cultureIds[city.id]!;
  final places = <AtlasPlace>[
    AtlasPlace(
      id: 'world',
      type: 'world',
      parentId: null,
      seed: seed,
      name: world.title,
      position: const Offset(0.5, 0.5),
      role: 'world',
      biomeId: field.sample(0.5, 0.5).primary.name,
      cultureId: worldCultureId,
    ),
  ];

  for (final location in world.locations) {
    final point = Offset(location.dx, location.dy);
    final biome = field.sample(point.dx, point.dy).primary;
    places.add(
      AtlasPlace(
        id: 'r${location.id}',
        type: location.background ?? 'plains',
        parentId: 'world',
        seed: childSeed(seed, 'world', 'r${location.id}'),
        name: location.displayName,
        position: point,
        role: location.background ?? 'plains',
        biomeId: biome.name,
        cultureId: cultureIds[location.id]!,
      ),
    );
  }
  return AtlasIndex(
    worldSeed: seed,
    places: places,
    regions: regions,
    themeId: theme.id,
  );
}

String townInteriorSignature(
  int worldSeed,
  String townId,
  List<String> childIds,
) {
  final seed = childSeed(worldSeed, townId, 'interior');
  final rng = Mulberry32(seed);
  final parts = <String>['$townId@$seed'];
  for (final id in childIds) {
    parts.add('$id:${rng.nextDouble().toStringAsFixed(4)}');
  }
  return parts.join('|');
}
