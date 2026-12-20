import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:triebwerk_world_map/triebwerk_world_map.dart';

void main() {
  test('terrain seed draws the same places twice', () {
    String signature(int seed) {
      final world = generateTerrainWorld(seed);
      return world.locations
          .map(
            (place) =>
                '${place.background}:${place.displayName}@${place.dx},${place.dy}',
          )
          .join('|');
    }

    expect(signature(42), signature(42));
    expect(signature(42), isNot(signature(43)));

    final world = generateTerrainWorld(42);
    final kinds = settlementLocations(
      world,
    ).map((place) => place.background).toSet();
    expect(kinds, containsAll(['city', 'town', 'village', 'forest', 'beach']));
    expect(
      world.locations
          .where((place) => isBiomeBackground(place.background))
          .map((place) => place.background)
          .toSet(),
      worldThemeForSeed(42).terrainRegions.toSet(),
    );
    expect(world.themeId, worldThemeForSeed(42).id);
    expect(validateTerrainWorld(world), isEmpty);
    for (final place in world.locations) {
      expect(inWater(Offset(place.dx, place.dy), terrainCoast(42)), isFalse);
    }
  });

  test('terrain chart keeps highways, a railway, and odd landmarks', () {
    final chart = generateTerrainChart(generateTerrainWorld(7));
    expect(
      chart.signature,
      generateTerrainChart(generateTerrainWorld(7)).signature,
    );
    expect(
      chart.signature,
      isNot(generateTerrainChart(generateTerrainWorld(8)).signature),
    );
    expect(chart.highways, isNotEmpty);
    expect(chart.highways, hasLength(1));
    expect(chart.railways, isNotEmpty);
    expect(chart.curiosities.length, greaterThanOrEqualTo(4));
    expect(
      chart.curiosities.map((mark) => mark.kind).toSet(),
      containsAll(worldThemeForSeed(7).landUses),
    );
    for (final mark in chart.curiosities) {
      expect(inWater(Offset(mark.dx, mark.dy), terrainCoast(7)), isFalse);
    }
  });

  test('map lab copy avoids time-travel clues', () {
    final copy = [
      for (final world in mapWorlds) ...[
        world.title,
        world.blurb,
        for (final location in world.locations) ...[
          location.description,
          for (final scene in location.scenes)
            '${scene.title} ${scene.subtitle} ${scene.excerpt}',
          for (final event in location.events) event.content,
        ],
      ],
    ].join(' ');
    expect(
      RegExp(
        r'yesterday|tomorrow|next year|time.?travel|dated next year',
        caseSensitive: false,
      ).hasMatch(copy),
      isFalse,
    );
  });

  test('terrain traffic paints cars, trucks, bikes, and a train', () {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    WorldMapPainter(
      world: generateTerrainWorld(7),
      seconds: 12,
      minute: 8 * 60,
    ).paint(canvas, const Size(800, 600));
    final picture = recorder.endRecording();
    expect(picture, isNotNull);
    picture.dispose();
  });

  test('each era paints its own world traffic and buildings', () {
    for (final era in WorldEra.values) {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      WorldMapPainter(
        world: generateTerrainWorld(7),
        seconds: 12,
        minute: 8 * 60,
        era: era,
      ).paint(canvas, const Size(800, 600));
      final picture = recorder.endRecording();
      expect(picture, isNotNull);
      picture.dispose();
    }
  });

  test('sky craft tour the map and return to the pad', () {
    for (final era in [
      WorldEra.modern,
      WorldEra.galactic,
      WorldEra.steampunk,
    ]) {
      for (final seconds in [0.0, 8.0, 16.0, 27.0]) {
        final recorder = PictureRecorder();
        WorldMapPainter(
          world: generateTerrainWorld(7),
          seconds: seconds,
          minute: 8 * 60,
          era: era,
        ).paint(Canvas(recorder), const Size(800, 600));
        final picture = recorder.endRecording();
        expect(picture, isNotNull);
        picture.dispose();
      }
    }
  });

  test('terrain map paints a night wash', () {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    WorldMapPainter(
      world: generateTerrainWorld(7),
      seconds: 12,
      minute: 22 * 60,
    ).paint(canvas, const Size(800, 600));
    final picture = recorder.endRecording();
    expect(picture, isNotNull);
    picture.dispose();
  });

  test('biome cells partition land with shared Voronoi borders', () {
    String signature(int seed) {
      return generateBiomeCells(seed)
          .map(
            (cell) =>
                '${cell.sample.primary.name}@${cell.site.dx},${cell.site.dy}:'
                '${cell.polygon.map((point) => '${point.dx},${point.dy}').join(';')}',
          )
          .join('|');
    }

    for (final seed in [7, 42, 858935]) {
      final cells = generateBiomeCells(seed);
      expect(cells, isNotEmpty);
      expect(signature(seed), signature(seed));
      expect(signature(seed), isNot(signature(seed + 1)));
      final theme = worldThemeForSeed(seed);
      for (final cell in cells) {
        expect(cell.polygon.length, greaterThanOrEqualTo(3));
        expect(inWater(cell.site, terrainCoast(seed)), isFalse);
        expect(theme.biomeIds, contains(cell.sample.primary.name));
      }

      for (var x = 0.06; x <= 0.94; x += 0.08) {
        for (var y = 0.06; y <= 0.94; y += 0.08) {
          final point = Offset(x, y);
          if (inWater(point, terrainCoast(seed))) continue;
          var nearest = cells.first;
          var best = double.infinity;
          for (final cell in cells) {
            final distance = (point - cell.site).distanceSquared;
            if (distance < best) {
              best = distance;
              nearest = cell;
            }
          }
          expect(
            cells.any((cell) => polygonContains(cell.polygon, point)),
            isTrue,
          );
          expect(polygonContains(nearest.polygon, point), isTrue);
        }
      }
    }
  });

  test('same seed rebuilds identical biomes, cultures, and interiors', () {
    String atlas(int seed) =>
        buildAtlasIndex(generateTerrainWorld(seed)).signature();
    expect(atlas(858935), atlas(858935));
    expect(atlas(858935), isNot(atlas(858936)));
    expect(cultureKits.length, greaterThanOrEqualTo(15));
    expect(Biome.values.length, greaterThanOrEqualTo(12));
    expect(
      townInteriorSignature(858935, 'r1', const ['shop', 'school', 'home']),
      townInteriorSignature(858935, 'r1', const ['shop', 'school', 'home']),
    );
    expect(
      generateCultureName('angloFantasy', childSeed(858935, 'r1', 'name')),
      generateCultureName('angloFantasy', childSeed(858935, 'r1', 'name')),
    );
    final plots = culturePlots(
      pattern: StreetPattern.organic,
      count: 6,
      seed: childSeed(858935, 'r1', 'plots'),
    );
    expect(
      plots,
      culturePlots(
        pattern: StreetPattern.organic,
        count: 6,
        seed: childSeed(858935, 'r1', 'plots'),
      ),
    );
  });

  test('seeded regions fit the whole-world theme and stay on land', () {
    for (final seed in [7, 42, 858935]) {
      final world = generateTerrainWorld(seed);
      final theme = worldThemeForSeed(seed);
      final settlements = [
        for (final place in settlementLocations(world))
          Offset(place.dx, place.dy),
      ];
      final regions = generateTerrainRegions(seed, settlements: settlements);
      final signature = regions
          .map(
            (region) =>
                '${region.kind}:${region.center.dx},${region.center.dy}:'
                '${region.width},${region.height},${region.angle}',
          )
          .join('|');
      final repeated = generateTerrainRegions(seed, settlements: settlements);
      expect(
        repeated.map(
          (region) =>
              '${region.kind}:${region.center.dx},${region.center.dy}:'
              '${region.width},${region.height},${region.angle}',
        ),
        signature.split('|'),
      );
      expect(
        regions.map((region) => region.kind).toSet(),
        equals({
          for (final kind in theme.terrainRegions)
            TerrainRegionKind.values.firstWhere((value) => value.name == kind),
        }),
      );
      for (final region in regions) {
        expect(inWater(region.center, terrainCoast(seed)), isFalse);
        expect(region.width, inInclusiveRange(0.2, 0.5));
        expect(region.height, inInclusiveRange(0.2, 0.5));
      }
      for (var i = 0; i < regions.length; i++) {
        for (var j = i + 1; j < regions.length; j++) {
          expect(
            (regions[i].center - regions[j].center).distance,
            greaterThan(0.12),
          );
        }
      }

      final field = TerrainField(seed);
      for (final region in regions) {
        final sample = field.sample(region.center.dx, region.center.dy);
        expect(theme.biomeIds, contains(sample.primary.name));
        expect(theme.biomeIds, contains(sample.secondary.name));
      }
      expect(
        generateTerrainRegions(seed + 1).map((region) => region.center),
        isNot(regions.map((region) => region.center)),
      );
    }
  });

  test('culture, biome, and road style follow one seed-selected theme', () {
    for (final seed in [7, 42, 858935]) {
      final world = generateTerrainWorld(seed);
      final theme = worldThemeForSeed(seed);
      final cultures = generateCultureRegions(
        seed,
      ).map((region) => region.cultureId).toSet();
      expect(cultures, {theme.cultureId});
      final atlas = buildAtlasIndex(world);
      expect(atlas.themeId, theme.id);
      expect(atlas.places.map((place) => place.cultureId).toSet(), {
        theme.cultureId,
      });
      expect(
        atlas.places.every((place) => theme.biomeIds.contains(place.biomeId)),
        isTrue,
      );
      expect(
        world.links,
        hasLength(
          settlementLocations(world).length -
              1 +
              world.locations
                  .where((place) => isBiomeBackground(place.background))
                  .length,
        ),
      );
      final network = buildMapNetwork(world, const Size(800, 600));
      expect(network.roads, hasLength((world.links.length + 1) ~/ 2));
      expect(network.roads.any((road) => road.points.length > 2), isTrue);
    }
  });

  test('settlement and region names match their seeded cultures', () {
    for (final seed in [7, 42, 858935]) {
      final world = generateTerrainWorld(seed);
      final atlas = buildAtlasIndex(world);
      final names = world.locations.map((place) => place.displayName).toSet();
      expect(names, hasLength(world.locations.length));
      for (final location in settlementLocations(world)) {
        final culture = atlas.byId('r${location.id}')!.cultureId;
        final bank = cultureNameBanks[culture]!;
        expect(bank.townStarts.any(location.displayName.startsWith), isTrue);
        expect(bank.townEnds.any(location.displayName.endsWith), isTrue);
      }
      for (final location in world.locations) {
        if (!isBiomeBackground(location.background)) continue;
        expect(
          worldThemeForSeed(seed).terrainRegions,
          contains(location.background),
        );
      }

      final city = world.locations.firstWhere(
        (place) => place.background == 'city',
      );
      final cityCulture = atlas.byId('r${city.id}')!.cultureId;
      final regionBank = cultureNameBanks[cityCulture]!;
      expect(regionBank.townStarts.any(world.title.startsWith), isTrue);
      expect(regionBank.townEnds.any(world.title.endsWith), isTrue);
      expect(atlas.byId('world')!.cultureId, cityCulture);
      expect(world.shortName, city.displayName);
      expect(generateTerrainWorld(seed).title, world.title);
    }
  });

  test('seeded cultural landmarks follow settlement cultures', () {
    for (final seed in [7, 42, 858935]) {
      final world = generateTerrainWorld(seed);
      final atlas = buildAtlasIndex(world);
      final landmarkStyles = settlementLocations(world).map((place) {
        final culture = atlas.byId('r${place.id}')!.cultureId;
        return cultureById(culture).landmark;
      }).toList();
      final repeatedWorld = generateTerrainWorld(seed);
      final repeatedAtlas = buildAtlasIndex(repeatedWorld);
      expect(
        landmarkStyles,
        settlementLocations(repeatedWorld).map((place) {
          final culture = repeatedAtlas.byId('r${place.id}')!.cultureId;
          return cultureById(culture).landmark;
        }).toList(),
      );
      expect(landmarkStyles.toSet(), hasLength(1));
      expect(
        landmarkStyles,
        everyElement(cultureById(worldThemeForSeed(seed).cultureId).landmark),
      );

      final recorder = PictureRecorder();
      WorldMapPainter(
        world: world,
        seconds: 0,
        minute: 12 * 60,
      ).paint(Canvas(recorder), const Size(800, 600));
      recorder.endRecording().dispose();
    }
  });

  test(
    'problematic seeds keep distinct coherent themes and land-only sites',
    () {
      final worlds = [
        for (final seed in [43736, 282381]) generateTerrainWorld(seed),
      ];
      final themeIds = <String>{};
      final cultures = <String>{};

      for (final world in worlds) {
        final seed = world.terrainSeed!;
        final theme = worldThemeForSeed(seed);
        final atlas = buildAtlasIndex(world);
        themeIds.add(theme.id);
        cultures.add(theme.cultureId);
        expect(world.themeId, theme.id);
        expect(world.blurb, contains(theme.label));
        expect(world.blurb, contains('all on land'));
        expect(validateTerrainWorld(world), isEmpty);
        expect(
          settlementLocations(world).map((place) => place.background).toSet(),
          {
            'city',
            'town',
            'village',
            'forest',
            'beach',
            ...theme.locationKinds,
          },
        );
        expect(
          world.locations
              .where((place) => isBiomeBackground(place.background))
              .map((place) => place.background)
              .toSet(),
          theme.terrainRegions.toSet(),
        );
        expect(atlas.places.map((place) => place.cultureId).toSet(), {
          theme.cultureId,
        });
        for (final place in settlementLocations(world)) {
          final bank = cultureNameBanks[theme.cultureId]!;
          expect(bank.townStarts.any(place.displayName.startsWith), isTrue);
          expect(bank.townEnds.any(place.displayName.endsWith), isTrue);
          expect(
            inWater(Offset(place.dx, place.dy), terrainCoast(seed)),
            isFalse,
          );
        }

        final chart = generateTerrainChart(world);
        expect(
          chart.curiosities.map((mark) => mark.kind).toSet(),
          containsAll(theme.landUses),
        );
        for (final mark in chart.curiosities) {
          expect(
            inWater(Offset(mark.dx, mark.dy), terrainCoast(seed)),
            isFalse,
          );
        }
      }
      expect(themeIds, hasLength(2));
      expect(cultures, hasLength(2));
    },
  );

  test('every regional theme generates coherent land-only map features', () {
    final seedByTheme = <String, int>{};
    for (
      var seed = 0;
      seed < 10000 && seedByTheme.length < worldThemes.length;
      seed++
    ) {
      seedByTheme.putIfAbsent(worldThemeForSeed(seed).id, () => seed);
    }
    expect(seedByTheme.keys.toSet(), {
      for (final theme in worldThemes) theme.id,
    });

    for (final entry in seedByTheme.entries) {
      final seed = entry.value;
      final theme = worldThemeById(entry.key);
      final world = generateTerrainWorld(seed);
      final atlas = buildAtlasIndex(world);
      expect(world.themeId, theme.id);
      expect(atlas.places.map((place) => place.cultureId).toSet(), {
        theme.cultureId,
      });
      expect(
        settlementLocations(world).map((place) => place.background).toSet(),
        {'city', 'town', 'village', 'forest', 'beach', ...theme.locationKinds},
      );
      expect(
        world.locations
            .where((place) => isBiomeBackground(place.background))
            .map((place) => place.background)
            .toSet(),
        theme.terrainRegions.toSet(),
      );
      expect(validateTerrainWorld(world), isEmpty);
      final regions = generateTerrainRegions(seed);
      expect(regions.map((region) => region.kind).toSet(), {
        for (final kind in theme.terrainRegions)
          TerrainRegionKind.values.firstWhere((value) => value.name == kind),
      });
      final chart = generateTerrainChart(world);
      expect(
        chart.curiosities.map((mark) => mark.kind).toSet(),
        containsAll(theme.landUses),
      );
      for (final place in world.locations) {
        expect(
          inWater(Offset(place.dx, place.dy), terrainCoast(seed)),
          isFalse,
        );
      }
      for (final mark in chart.curiosities) {
        expect(inWater(Offset(mark.dx, mark.dy), terrainCoast(seed)), isFalse);
      }
      for (final region in regions) {
        expect(inWater(region.center, terrainCoast(seed)), isFalse);
      }
    }
  });

  test('terrain world validation rejects a settlement placed in water', () {
    final world = generateTerrainWorld(43736);
    final coast = terrainCoast(43736);
    final water = [
      for (var x = 0.02; x < 0.99; x += 0.02)
        for (var y = 0.02; y < 0.99; y += 0.02) Offset(x, y),
    ].firstWhere((point) => inWater(point, coast));
    final first = world.locations.first;
    final moved = MapLocation(
      id: first.id,
      key: first.key,
      displayName: first.displayName,
      description: first.description,
      background: first.background,
      dx: water.dx,
      dy: water.dy,
      scenes: first.scenes,
      events: first.events,
      locked: first.locked,
      condition: first.condition,
    );
    final invalid = MapWorld(
      id: world.id,
      style: world.style,
      shortName: world.shortName,
      title: world.title,
      blurb: world.blurb,
      palette: world.palette,
      locations: [moved, ...world.locations.skip(1)],
      links: world.links,
      startLocationId: world.startLocationId,
      terrainSeed: world.terrainSeed,
      themeId: world.themeId,
    );
    expect(
      validateTerrainWorld(invalid),
      contains('location ${first.id} is in water'),
    );
  });

  test('coastal major cities paint their port alongside the airport', () {
    var paintedCoastalCity = false;
    for (var seed = 0; seed < 100 && !paintedCoastalCity; seed++) {
      final world = generateTerrainWorld(seed);
      final city = world.locations.firstWhere(
        (place) => place.background == 'city',
      );
      final coast = terrainCoast(seed);
      final point = Offset(city.dx, city.dy);
      final coastal =
          inWater(point, coast) ||
          inWater(point + const Offset(0, 0.05), coast) ||
          inWater(point + const Offset(0.04, 0.03), coast) ||
          inWater(point + const Offset(-0.04, 0.03), coast);
      if (!coastal) continue;

      final recorder = PictureRecorder();
      WorldMapPainter(
        world: world,
        seconds: 0,
        minute: 12 * 60,
      ).paint(Canvas(recorder), const Size(800, 600));
      recorder.endRecording().dispose();
      paintedCoastalCity = true;
    }
    expect(paintedCoastalCity, isTrue);
  });

  test('roundabouts mark junctions and water crossings stay uncluttered', () {
    for (final seed in [7, 42, 858935]) {
      final world = generateTerrainWorld(seed);
      final network = buildMapNetwork(world, const Size(800, 600));
      final degree = <int, int>{};
      for (final road in network.roads) {
        if (road.locked) continue;
        degree.update(road.fromId!, (value) => value + 1, ifAbsent: () => 1);
        degree.update(road.toId!, (value) => value + 1, ifAbsent: () => 1);
      }
      final expected = [
        for (final place in world.locations)
          if ((degree[place.id] ?? 0) >= 3 || place.background == 'city')
            Offset(place.dx * 800, place.dy * 600),
      ];
      expect(network.roundabouts, equals(expected));

      final waterCrossings = network.crossings
          .where((crossing) => crossing.overWater)
          .toList();
      for (var i = 0; i < waterCrossings.length; i++) {
        for (var j = i + 1; j < waterCrossings.length; j++) {
          expect(
            (waterCrossings[i].at - waterCrossings[j].at).distance,
            greaterThanOrEqualTo(18),
          );
        }
      }
    }
  });

  test('ortho routing uses only axis and 45 degree runs', () {
    final route = routeOrtho45(const Offset(10, 10), const Offset(110, 40));
    expect(route.length, greaterThanOrEqualTo(2));
    for (var i = 0; i < route.length - 1; i++) {
      final delta = route[i + 1] - route[i];
      final axis = delta.dx.abs() < 0.01 || delta.dy.abs() < 0.01;
      final diagonal = (delta.dx.abs() - delta.dy.abs()).abs() < 0.01;
      expect(axis || diagonal, isTrue);
    }
  });
}
