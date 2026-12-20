import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'culture.dart';
import 'culture_names.dart';
import 'map_lab_data.dart';
import 'stable_rng.dart';
import 'coast_mask.dart';
import 'terrain_regions.dart';
import 'world_theme.dart';

export 'coast_mask.dart' show terrainCoast;

/// Which edge of the map the sea sits on. Shared by the generator and the painter.
enum TerrainKind {
  city,
  town,
  village,
  forest,
  beach,
  mountain,
  hills,
  swamp,
  desert,
  plains,
  lake,
  ruins,
}

const MapPalette terrainPalette = MapPalette(
  backdrop: Color(0xFFC9DBA8),
  paper: Color(0xFFF4F1E8),
  ink: Color(0xFF2E3345),
  muted: Color(0xFF5C6478),
  accent: Color(0xFF2E3345),
  onAccent: Color(0xFFF4F1E8),
  route: Color(0xFFD8CDB8),
  displayFont: 'Fredoka',
  bodyFont: 'Fredoka',
  titleSize: 22,
);

IconData terrainIcon(String? kind) {
  return switch (kind) {
    'city' => Icons.location_city,
    'town' => Icons.apartment,
    'village' => Icons.home_outlined,
    'forest' => Icons.park,
    'beach' => Icons.beach_access,
    'mountain' => Icons.terrain,
    'hills' => Icons.landscape,
    'swamp' => Icons.water_drop,
    'desert' => Icons.wb_sunny,
    'plains' => Icons.grass,
    'lake' => Icons.water,
    'ruins' => Icons.account_balance,
    _ => Icons.place,
  };
}

/// A whole overhead map from [seed]. The same seed always returns the same places.
MapWorld generateTerrainWorld(int seed) {
  final random = math.Random(seed);
  final theme = worldThemeForSeed(seed);
  final kinds = _pickKinds(random, theme);
  final coast = terrainCoast(seed);
  final points = _layout(random, kinds, coast);
  final cultureIds = assignSettlementCultures(seed, {
    for (var i = 0; i < points.length; i++) i + 1: points[i],
  });
  final usedNames = <String>{};
  final drafts = <_Draft>[];

  for (var i = 0; i < kinds.length; i++) {
    final id = i + 1;
    final cultureId = cultureIds[id]!;
    drafts.add(
      _Draft(
        id: id,
        kind: kinds[i],
        cultureId: cultureId,
        name: _uniqueCultureName(seed, id, cultureId, usedNames),
        dx: points[i].dx,
        dy: points[i].dy,
      ),
    );
  }

  final start = drafts.firstWhere(
    (place) => place.kind == TerrainKind.city,
    orElse: () => drafts.first,
  );
  final regionName = generateCultureName(
    start.cultureId,
    childSeed(seed, 'world', 'region-name'),
    kind: 'region',
  );
  final lockedId = _lockId(drafts, start.id);

  final locations = [
    for (final place in drafts)
      place.toLocation(random, locked: place.id == lockedId),
  ];
  final regions = generateTerrainRegions(
    seed,
    settlements: [for (final place in drafts) Offset(place.dx, place.dy)],
  );
  final biomes = [
    for (var i = 0; i < regions.length; i++)
      _biomeLocation(regions[i], locations.length + i + 1),
  ];
  final allLocations = [...locations, ...biomes];

  final world = MapWorld(
    id: 'terrain-$seed',
    style: MapStyle.terrain,
    shortName: start.name,
    title: regionName,
    blurb:
        'Seed $seed · ${theme.label} · ${cultureById(theme.cultureId).label}. '
        '${allLocations.length} named locations, all on land.',
    palette: terrainPalette,
    locations: allLocations,
    links: [..._links(drafts, lockedId), ..._biomeLinks(locations, biomes)],
    startLocationId: start.id,
    terrainSeed: seed,
    themeId: theme.id,
  );
  final failures = validateTerrainWorld(world);
  if (failures.isNotEmpty) {
    throw StateError('Generated invalid terrain world: ${failures.join('; ')}');
  }
  return world;
}

class _Draft {
  _Draft({
    required this.id,
    required this.kind,
    required this.cultureId,
    required this.name,
    required this.dx,
    required this.dy,
  });

  final int id;
  final TerrainKind kind;
  final String cultureId;
  final String name;
  final double dx;
  final double dy;

  MapLocation toLocation(math.Random random, {required bool locked}) {
    final scenes = _scenes(random);
    final first = scenes[random.nextInt(scenes.length)];
    var secondIndex = random.nextInt(scenes.length - 1);
    if (secondIndex >= scenes.indexOf(first)) secondIndex++;
    final second = scenes[secondIndex];
    final slug = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

    return MapLocation(
      id: id,
      key: slug,
      displayName: name,
      description: '${_label(kind)}. ${_blurb(kind)}',
      background: kind.name,
      dx: dx,
      dy: dy,
      locked: locked,
      condition: locked ? 'trail_known == true' : null,
      events: [
        MapEvent(eventKey: '${slug}_arrival', content: _event(kind, name)),
      ],
      scenes: [
        MapScene(
          chapterId: '${slug}_arrival',
          title: first.$1,
          subtitle: name,
          excerpt: first.$2,
        ),
        MapScene(
          chapterId: '${slug}_further',
          title: second.$1,
          subtitle: name,
          excerpt: second.$2,
          isRepeatable: kind == TerrainKind.city || kind == TerrainKind.town,
        ),
      ],
    );
  }
}

List<TerrainKind> _pickKinds(math.Random random, WorldTheme theme) {
  const required = [
    TerrainKind.city,
    TerrainKind.town,
    TerrainKind.village,
    TerrainKind.forest,
    TerrainKind.beach,
  ];
  final regional = [
    for (final id in theme.locationKinds)
      TerrainKind.values.firstWhere((kind) => kind.name == id),
  ];
  final kinds = <TerrainKind>{...required, ...regional}.toList()
    ..shuffle(random);
  return kinds;
}

List<Offset> _layout(math.Random random, List<TerrainKind> kinds, int coast) {
  final points = <Offset>[];
  for (final kind in kinds) {
    Offset? placed;
    for (var attempt = 0; attempt < 80; attempt++) {
      final point = _biasedPoint(random, kind, coast);
      final clear = points.every((other) => (other - point).distance >= 0.14);
      if (clear && !inWater(point, coast)) {
        placed = point;
        break;
      }
    }
    points.add(placed ?? _fallbackLand(points.length, coast, points));
  }
  return points;
}

Offset _biasedPoint(math.Random random, TerrainKind kind, int coast) {
  var x = 0.14 + random.nextDouble() * 0.72;
  var y = 0.16 + random.nextDouble() * 0.68;
  if (kind == TerrainKind.beach) {
    final along = 0.16 + random.nextDouble() * 0.68;
    final depth = 0.31 + random.nextDouble() * 0.08;
    switch (coast) {
      case 0:
        x = depth;
        y = along;
      case 1:
        x = 1 - depth;
        y = along;
      case 2:
        x = along;
        y = depth;
      default:
        x = along;
        y = 1 - depth;
    }
  } else if (kind == TerrainKind.mountain) {
    switch (coast) {
      case 0:
        x = 0.62 + random.nextDouble() * 0.22;
      case 1:
        x = 0.16 + random.nextDouble() * 0.22;
      case 2:
        y = 0.62 + random.nextDouble() * 0.2;
      default:
        y = 0.18 + random.nextDouble() * 0.2;
    }
  }
  return Offset(x.clamp(0.08, 0.92), y.clamp(0.1, 0.9));
}

Offset _fallbackLand(int index, int coast, List<Offset> occupied) {
  final preferred = _fallback(index);
  final candidates = <Offset>[
    for (var xi = 0; xi <= 30; xi++)
      for (var yi = 0; yi <= 30; yi++)
        Offset(0.05 + xi * 0.03, 0.05 + yi * 0.03),
  ].where((point) => !inWater(point, coast));
  Offset? best;
  var bestScore = double.negativeInfinity;
  for (final candidate in candidates) {
    final nearest = occupied.isEmpty
        ? 1.0
        : occupied
              .map((point) => (candidate - point).distance)
              .reduce(math.min);
    final score =
        math.min(nearest, 0.22) - (candidate - preferred).distance * 0.12;
    if (score > bestScore) {
      best = candidate;
      bestScore = score;
    }
  }
  return best ?? const Offset(0.6, 0.5);
}

List<String> validateTerrainWorld(MapWorld world) {
  final failures = <String>[];
  final seed = world.terrainSeed ?? 0;
  final coast = terrainCoast(seed);
  if (world.themeId != null && world.themeId != worldThemeForSeed(seed).id) {
    failures.add('world theme does not match the seed');
  }
  for (final location in world.locations) {
    final point = Offset(location.dx, location.dy);
    if (location.dx < 0 ||
        location.dx > 1 ||
        location.dy < 0 ||
        location.dy > 1) {
      failures.add('location ${location.id} is outside map bounds');
    }
    if (inWater(point, coast)) {
      failures.add('location ${location.id} is in water');
    }
  }
  return List.unmodifiable(failures);
}

Offset _fallback(int index) {
  const slots = [
    Offset(0.24, 0.28),
    Offset(0.5, 0.24),
    Offset(0.74, 0.32),
    Offset(0.28, 0.52),
    Offset(0.55, 0.5),
    Offset(0.76, 0.58),
    Offset(0.32, 0.74),
    Offset(0.58, 0.76),
    Offset(0.78, 0.8),
  ];
  return slots[index % slots.length];
}

int? _lockId(List<_Draft> places, int startId) {
  _Draft? chosen;
  var best = -1.0;
  final start = places.firstWhere((place) => place.id == startId);
  for (final place in places) {
    if (place.id == startId) continue;
    if (place.kind != TerrainKind.ruins && place.kind != TerrainKind.mountain) {
      continue;
    }
    final distance = math.sqrt(
      math.pow(place.dx - start.dx, 2) + math.pow(place.dy - start.dy, 2),
    );
    if (distance > best) {
      best = distance;
      chosen = place;
    }
  }
  return chosen?.id;
}

List<MapLink> _links(List<_Draft> places, int? lockedId) {
  final remaining = places.map((place) => place.id).toSet();
  final linked = <int>{places.first.id};
  remaining.remove(places.first.id);
  final links = <MapLink>[];

  while (remaining.isNotEmpty) {
    _Draft? from;
    _Draft? to;
    var best = double.infinity;
    for (final fromId in linked) {
      final source = _byId(places, fromId);
      for (final toId in remaining) {
        final target = _byId(places, toId);
        final distance = _distance(source, target);
        if (distance < best) {
          best = distance;
          from = source;
          to = target;
        }
      }
    }
    final source = from!;
    final target = to!;
    links.add(
      MapLink(
        fromId: source.id,
        toId: target.id,
        travelText: _road(source.kind, target.kind),
        condition: target.id == lockedId ? 'trail_known == true' : null,
      ),
    );
    linked.add(target.id);
    remaining.remove(target.id);
  }

  return links;
}

_Draft _byId(List<_Draft> places, int id) {
  return places.firstWhere((place) => place.id == id);
}

double _distance(_Draft a, _Draft b) {
  final dx = a.dx - b.dx;
  final dy = a.dy - b.dy;
  return math.sqrt(dx * dx + dy * dy);
}

MapLocation _biomeLocation(TerrainRegion region, int id) {
  final slug = region.placeName.toLowerCase().replaceAll(
    RegExp(r'[^a-z0-9]+'),
    '_',
  );
  return MapLocation(
    id: id,
    key: slug,
    displayName: region.placeName,
    description: '${region.placeName}. ${_biomeBlurb(region.kind)}',
    background: region.kind.name,
    dx: region.center.dx,
    dy: region.center.dy,
    events: [
      MapEvent(
        eventKey: '${slug}_arrival',
        content: 'You walk into the ${region.placeName.toLowerCase()}.',
      ),
    ],
    scenes: [
      MapScene(
        chapterId: '${slug}_arrival',
        title: region.placeName,
        subtitle: region.placeName,
        excerpt: _biomeBlurb(region.kind),
      ),
    ],
  );
}

List<MapLink> _biomeLinks(
  List<MapLocation> settlements,
  List<MapLocation> biomes,
) {
  return [
    for (final biome in biomes)
      MapLink(
        fromId: _nearestSettlement(settlements, biome).id,
        toId: biome.id,
        travelText: _biomeRoad(biome.background),
      ),
  ];
}

MapLocation _nearestSettlement(
  List<MapLocation> settlements,
  MapLocation biome,
) {
  var best = settlements.first;
  var bestDistance = double.infinity;
  for (final place in settlements) {
    final dx = place.dx - biome.dx;
    final dy = place.dy - biome.dy;
    final distance = dx * dx + dy * dy;
    if (distance < bestDistance) {
      best = place;
      bestDistance = distance;
    }
  }
  return best;
}

String _biomeRoad(String? kind) {
  return switch (kind) {
    'jungle' ||
    'europeanWoodland' ||
    'eastAsianForest' => 'A path through the trees',
    'canyon' || 'badlands' => 'A track along the rock',
    'sahara' || 'middleEasternDesert' => 'Across the sand',
    'wetlands' => 'The boardwalk',
    'riceTerraces' || 'farmland' || 'orchard' => 'The field road',
    _ => 'Open country',
  };
}

String _biomeBlurb(TerrainRegionKind kind) {
  return switch (kind) {
    TerrainRegionKind.jungle =>
      'A closed canopy, wet air, and trails that vanish into green.',
    TerrainRegionKind.sahara =>
      'Dunes, hard light, and a horizon that keeps its distance.',
    TerrainRegionKind.middleEasternDesert =>
      'Dry stone, a wadi cut, and shade that is worth finding.',
    TerrainRegionKind.canyon =>
      'Layered walls drop away from a rim path above the river.',
    TerrainRegionKind.badlands =>
      'Striped ridges, cracked clay, and gullies between the buttes.',
    TerrainRegionKind.grassland =>
      'Tall grass to the edge of sight, cut by wind and one track.',
    TerrainRegionKind.farmland =>
      'Worked fields, hedges, and the smell of turned earth.',
    TerrainRegionKind.pasture =>
      'Open grazing, fences, and animals that ignore the path.',
    TerrainRegionKind.europeanWoodland =>
      'Broadleaf trees, leaf litter, and a path that prefers the shade.',
    TerrainRegionKind.eastAsianForest =>
      'Steep woods, moss, and a trail that climbs between trunks.',
    TerrainRegionKind.riceTerraces =>
      'Stepped paddies hold the sky in still water.',
    TerrainRegionKind.wetlands =>
      'Reeds, black water, and boards where the ground gives way.',
    TerrainRegionKind.orchard =>
      'Rows of fruit trees and lanes that follow the planting.',
  };
}

String _road(TerrainKind a, TerrainKind b) {
  final kinds = {a, b};
  if (kinds.contains(TerrainKind.forest)) return 'A path through the trees';
  if (kinds.contains(TerrainKind.mountain)) return 'A steep track';
  if (kinds.contains(TerrainKind.beach)) return 'Along the shore';
  if (kinds.contains(TerrainKind.swamp)) return 'The boardwalk';
  if (kinds.contains(TerrainKind.desert)) return 'Across the sand';
  if (kinds.contains(TerrainKind.lake)) return 'The shore path';
  if (kinds.contains(TerrainKind.city) || kinds.contains(TerrainKind.town)) {
    return 'The road';
  }
  return 'Open country';
}

String _uniqueCultureName(
  int worldSeed,
  int locationId,
  String cultureId,
  Set<String> used,
) {
  final bank = cultureNameBanks[cultureId] ?? cultureNameBanks['angloFantasy']!;
  final endCount = bank.townEnds.length;
  final nameCount = bank.townStarts.length * endCount;
  final startIndex =
      childSeed(worldSeed, 'location-$locationId', 'name') % nameCount;
  for (var offset = 0; offset < nameCount; offset++) {
    final index = (startIndex + offset) % nameCount;
    final name =
        '${bank.townStarts[index ~/ endCount]}${bank.townEnds[index % endCount]}';
    if (used.add(name)) return name;
  }
  throw StateError('Unable to generate a unique name for location $locationId');
}

String _label(TerrainKind kind) {
  return switch (kind) {
    TerrainKind.city => 'City',
    TerrainKind.town => 'Town',
    TerrainKind.village => 'Village',
    TerrainKind.forest => 'Forest',
    TerrainKind.beach => 'Beach',
    TerrainKind.mountain => 'Mountain',
    TerrainKind.hills => 'Hills',
    TerrainKind.swamp => 'Swamp',
    TerrainKind.desert => 'Desert',
    TerrainKind.plains => 'Plains',
    TerrainKind.lake => 'Lake',
    TerrainKind.ruins => 'Ruins',
  };
}

String _blurb(TerrainKind kind) {
  return switch (kind) {
    TerrainKind.city =>
      'Walls, a market, and roads that arrive from every other kind of ground.',
    TerrainKind.town =>
      'A smaller set of streets, still large enough to get lost in for an afternoon.',
    TerrainKind.village =>
      'A handful of roofs and a well that everyone has an opinion about.',
    TerrainKind.forest => 'Tall trees and a path that prefers the shade.',
    TerrainKind.beach => 'Sand, wrack, and the sound of water pulling stones.',
    TerrainKind.mountain =>
      'Stone above the tree line. The wind is doing most of the talking.',
    TerrainKind.hills =>
      'Low ridges and sheep-paths that all claim to be the short way.',
    TerrainKind.swamp =>
      'Black water between the tussocks. The boards are the polite route.',
    TerrainKind.desert => 'Open sand and a horizon that refuses to get closer.',
    TerrainKind.plains =>
      'Grass to the edge of sight, cut by one road and a lot of sky.',
    TerrainKind.lake => 'Still water with a path that follows the bank.',
    TerrainKind.ruins =>
      'Walls that used to be a place. The ground remembers the plan.',
  };
}

String _event(TerrainKind kind, String name) {
  return switch (kind) {
    TerrainKind.city =>
      'The gate at $name is open. A guard asks your name and then forgets it.',
    TerrainKind.town =>
      'Someone in $name is already telling the story of your arrival.',
    TerrainKind.village => 'A dog at $name decides you are allowed to pass.',
    TerrainKind.forest =>
      'The trees at $name close the path behind you without quite moving.',
    TerrainKind.beach =>
      'The tide at $name has left a line of shells at your feet.',
    TerrainKind.mountain =>
      'The air at $name is thin enough that your voice sounds borrowed.',
    TerrainKind.hills =>
      'From $name you can see two roads and neither looks like the map.',
    TerrainKind.swamp =>
      'Something under the water at $name matches your pace.',
    TerrainKind.desert =>
      'Your shadow at $name is the only company for a long while.',
    TerrainKind.plains =>
      'The grass at $name leans the way you came, not the way you are going.',
    TerrainKind.lake =>
      'The lake at $name holds the sky more carefully than the sky does.',
    TerrainKind.ruins =>
      'A stair at $name goes down farther than the ruin is tall.',
  };
}

List<(String, String)> _scenes(math.Random random) {
  const bank = [
    ('The Gate', 'You are let through with a nod that could mean anything.'),
    (
      'Market Hour',
      'Someone is selling directions. The honest ones cost more.',
    ),
    ('After Dark', 'The streets keep their names. The people do not.'),
    ('The Well', 'The bucket comes up colder than the day.'),
    ('A Roof for the Night', 'The room faces the road. Sleep is optional.'),
    (
      'Under the Trees',
      'Light arrives in coins, and spends itself on the moss.',
    ),
    (
      'The Marked Trail',
      'Cloth on the branches. Someone wanted this path found.',
    ),
    ('A Clearing', 'The stumps are newer than the story you were told.'),
    ('Tideline', 'The sea has written a sentence and is already wiping it.'),
    ('The Shelf', 'Dry sand, then stone, then water that does not invite you.'),
    ('Above the Trees', 'The country below looks arranged, which it was not.'),
    ('The Pass', 'Wind in the gap. You walk when it lets you.'),
    ('Sheep Path', 'Every ridge offers a better view and a worse shortcut.'),
    ('The Boards', 'They knock when you step, which feels like a greeting.'),
    (
      'Open Sand',
      'You walk toward a mark that turns out to be another person.',
    ),
    ('The Long Grass', 'The road is a rumor the grass mostly agrees with.'),
    ('Still Water', 'You throw nothing in. The lake notices anyway.'),
    ('The Fallen Wall', 'A doorway stands with no house behind it.'),
    ('Below', 'The stair smells like rain that fell somewhere else.'),
  ];
  final copy = [...bank]..shuffle(random);
  return copy.take(3).toList();
}
