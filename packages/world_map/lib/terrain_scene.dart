import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import 'atlas_model.dart';
import 'biome.dart';
import 'biome_cells.dart';
import 'culture.dart';
import 'map_lab_data.dart';
import 'map_theme.dart';
import 'road_router.dart';
import 'seeded_terrain.dart';
import 'stable_rng.dart';
import 'terrain_chart.dart';
import 'terrain_regions.dart';
import 'town_layout.dart';
import 'world_era.dart';

const _shadowShift = Offset(1.5, 2);
const _font = 'Fredoka';

/// Toy-atlas terrain paint. Generation data stays untouched.
void paintTerrainScene(
  Canvas canvas,
  Size size, {
  required MapWorld world,
  required double seconds,
  required int minute,
  String season = 'Summer',
  String weather = 'Clear',
  int? hereId,
  double zoom = 1,
  WorldEra era = WorldEra.modern,
}) {
  final seed = world.terrainSeed ?? 0;
  final field = TerrainField(seed);
  final mid = field.sample(0.5, 0.5);
  final theme = MapTheme.resolve(
    minute: minute,
    season: season,
    weather: weather,
    biome: mid.primary,
  );
  final coast = terrainCoast(seed);
  final network = buildMapNetwork(world, size);
  final chart = generateTerrainChart(world);
  final atlas = buildAtlasIndex(world);
  final regions = generateTerrainRegions(
    seed,
    settlements: [
      for (final place in settlementLocations(world))
        Offset(place.dx, place.dy),
    ],
  );
  final here = hereId ?? world.startLocationId;

  canvas.drawRect(
    Offset.zero & size,
    Paint()..color = era.isGalactic ? const Color(0xFF3A5A70) : theme.land,
  );
  _paintBiomes(canvas, size, field, theme, season, era);
  paintTerrainRegions(canvas, size, regions, theme);
  _paintWater(canvas, size, coast, theme, world, field);
  _paintRivers(canvas, size, seed, theme, coast);
  _paintLakes(canvas, size, seed, theme, coast);
  _paintFeatures(canvas, size, field, network, world, seed, theme, coast);
  _paintRoads(canvas, network, theme, era);
  _paintHighways(canvas, network, theme, seed, era);
  _paintPlazas(canvas, network, theme);
  _paintRails(canvas, network, theme, era);
  _paintBridges(canvas, network, theme);
  _paintTowns(canvas, size, world, atlas, theme, here, zoom, era);
  paintTerrainRegionLabels(canvas, size, regions, theme, zoom: zoom);
  _paintLandmarks(canvas, size, chart, theme, era);
  _paintTraffic(canvas, network, seconds, minute, theme, era);
  _paintSkyCraft(canvas, size, world, seconds, era);
  _paintLabels(canvas, size, world, chart, theme, here, zoom);
  if (season == 'Winter') {
    _paintSnow(canvas, size, seed, theme);
  }
  if (weather == 'Cloud' || weather == 'Fog') {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0x18FFFFFF),
    );
  }
  if (theme.night) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0x33202838),
    );
  }
}

void _paintBiomes(
  Canvas canvas,
  Size size,
  TerrainField field,
  MapTheme theme,
  String season,
  WorldEra era,
) {
  var wash = field.sample(0.5, 0.5).palette.ground;
  if (theme.night) wash = Color.lerp(wash, theme.land, 0.62)!;
  if (era.isGalactic) wash = Color.lerp(wash, const Color(0xFF3A5A70), 0.38)!;
  canvas.drawRect(Offset.zero & size, Paint()..color = wash);

  for (final cell in generateBiomeCells(field.seed)) {
    var color = cell.sample.palette.ground;
    if (theme.night) {
      color = Color.lerp(color, theme.land, 0.62)!;
    } else if (season == 'Winter') {
      color = Color.lerp(color, theme.snow, 0.1)!;
    } else if (season == 'Autumn') {
      color = Color.lerp(color, const Color(0xFFD8B070), 0.18)!;
    }
    if (era.isGalactic) {
      color = Color.lerp(color, const Color(0xFF3A5A70), 0.38)!;
    }
    final path = Path()
      ..moveTo(
        cell.polygon.first.dx * size.width,
        cell.polygon.first.dy * size.height,
      );
    for (var i = 1; i < cell.polygon.length; i++) {
      path.lineTo(
        cell.polygon[i].dx * size.width,
        cell.polygon[i].dy * size.height,
      );
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }
}

void _paintWater(
  Canvas canvas,
  Size size,
  int coast,
  MapTheme theme,
  MapWorld world,
  TerrainField field,
) {
  final sea = coastPath(size, coast);
  canvas.drawPath(
    sea,
    Paint()
      ..color = theme.shore
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawPath(
    sea,
    Paint()..color = Color.lerp(theme.water, const Color(0xFFB8E0E4), 0.18)!,
  );
  canvas.drawPath(sea, Paint()..color = theme.water);

  canvas.save();
  canvas.clipPath(sea);
  final foam = Paint()
    ..color = theme.shore.withValues(alpha: 0.35)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..strokeCap = StrokeCap.round;
  for (var row = 0; row < 6; row++) {
    final y = size.height * (0.2 + row * 0.12);
    final path = Path()..moveTo(0, y);
    for (var x = 0.0; x <= size.width; x += 28) {
      path.quadraticBezierTo(x + 7, y - 3, x + 14, y);
      path.quadraticBezierTo(x + 21, y + 3, x + 28, y);
    }
    canvas.drawPath(path, foam);
  }
  canvas.restore();

  final name = world.title.replaceFirst('The ', '');
  final labelAt = switch (coast) {
    1 => Offset(size.width * 0.86, size.height * 0.5),
    2 => Offset(size.width * 0.5, size.height * 0.12),
    3 => Offset(size.width * 0.28, size.height * 0.9),
    _ => Offset(size.width * 0.12, size.height * 0.5),
  };
  _drawText(
    canvas,
    name,
    labelAt,
    TextStyle(
      fontFamily: _font,
      fontSize: 15,
      fontStyle: FontStyle.italic,
      color: theme.shore.withValues(alpha: 0.82),
    ),
  );
  if (field.sample(0.5, 0.5).primary == Biome.jungle) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0x14FFFFFF),
    );
  }
}

void _paintRivers(
  Canvas canvas,
  Size size,
  int seed,
  MapTheme theme,
  int coast,
) {
  for (final river in generateRivers(seed)) {
    if (river.points.length < 2) continue;
    final path = Path()
      ..moveTo(
        river.points.first.dx * size.width,
        river.points.first.dy * size.height,
      );
    for (var i = 1; i < river.points.length; i++) {
      path.lineTo(
        river.points[i].dx * size.width,
        river.points[i].dy * size.height,
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = theme.shore,
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = theme.water,
    );
  }
}

void _paintLakes(
  Canvas canvas,
  Size size,
  int seed,
  MapTheme theme,
  int coast,
) {
  for (final lake in generateLakes(seed)) {
    if (inWater(lake, coast)) continue;
    final at = Offset(lake.dx * size.width, lake.dy * size.height);
    canvas.drawOval(
      Rect.fromCenter(center: at, width: 54, height: 36),
      Paint()..color = theme.shore,
    );
    canvas.drawOval(
      Rect.fromCenter(center: at, width: 42, height: 26),
      Paint()..color = theme.water,
    );
  }
}

void _paintFeatures(
  Canvas canvas,
  Size size,
  TerrainField field,
  MapNetwork network,
  MapWorld world,
  int seed,
  MapTheme theme,
  int coast,
) {
  final rng = Mulberry32(childSeed(seed, 'world', 'flora'));
  final towns = [
    for (final place in world.locations)
      Offset(place.dx * size.width, place.dy * size.height),
  ];
  var planted = 0;
  for (var attempt = 0; attempt < 120 && planted < 36; attempt++) {
    final at = Offset(
      rng.nextDouble() * size.width,
      rng.nextDouble() * size.height,
    );
    final n = Offset(at.dx / size.width, at.dy / size.height);
    if (inWater(n, coast)) continue;
    if (nearAnyRoad(at, network, 22)) continue;
    if (towns.any((town) => (town - at).distance < 48)) continue;
    final biome = field.sample(n.dx, n.dy).primary;
    _biomeCluster(canvas, at, biome, rng, theme);
    planted++;
  }
}

void _biomeCluster(
  Canvas canvas,
  Offset at,
  Biome biome,
  Mulberry32 rng,
  MapTheme theme,
) {
  canvas.drawOval(
    Rect.fromCenter(center: at + _shadowShift, width: 18, height: 8),
    Paint()..color = theme.shadow,
  );
  final shades = [theme.treeA, theme.treeB, theme.treeC];
  final count = 2 + rng.nextInt(3);
  for (var i = 0; i < count; i++) {
    final spot =
        at +
        Offset((rng.nextDouble() - 0.5) * 14, (rng.nextDouble() - 0.5) * 10);
    final color = shades[i % shades.length];
    switch (biome) {
      case Biome.mountains || Biome.alpine:
        canvas.drawPath(
          Path()
            ..moveTo(spot.dx, spot.dy - 10)
            ..lineTo(spot.dx - 7, spot.dy + 6)
            ..lineTo(spot.dx + 7, spot.dy + 6)
            ..close(),
          Paint()..color = Color.lerp(theme.landHill, color, 0.4)!,
        );
        canvas.drawPath(
          Path()
            ..moveTo(spot.dx, spot.dy - 10)
            ..lineTo(spot.dx - 3, spot.dy - 4)
            ..lineTo(spot.dx + 3, spot.dy - 4)
            ..close(),
          Paint()..color = theme.snow,
        );
      case Biome.desert:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: spot, width: 4, height: 12),
            const Radius.circular(2),
          ),
          Paint()..color = color,
        );
      case Biome.savanna:
        canvas.drawRect(
          Rect.fromCenter(
            center: spot + const Offset(0, 4),
            width: 2,
            height: 8,
          ),
          Paint()..color = theme.railTie,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: spot + const Offset(0, -2),
            width: 14,
            height: 6,
          ),
          Paint()..color = color,
        );
      case Biome.tundra:
        canvas.drawCircle(spot, 3.5, Paint()..color = color);
      case Biome.volcanic:
        canvas.drawCircle(spot, 4, Paint()..color = theme.landDark);
        canvas.drawCircle(
          spot + const Offset(0, -2),
          1.6,
          Paint()..color = const Color(0xFFE07838),
        );
      default:
        canvas.drawCircle(
          spot,
          5.5 + rng.nextDouble() * 2,
          Paint()..color = color,
        );
        if (theme.winter) {
          canvas.drawCircle(
            spot + const Offset(0, -2),
            1.8,
            Paint()..color = theme.snow,
          );
        }
    }
  }
}

void _paintRoads(
  Canvas canvas,
  MapNetwork network,
  MapTheme theme,
  WorldEra era,
) {
  for (final road in network.roads) {
    final path = roundedPolyline(road.points, 28);
    if (road.locked) {
      _dash(
        canvas,
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..color = theme.muted.withValues(alpha: 0.45),
        dash: 4,
        gap: 6,
      );
      continue;
    }
    _strokeRoad(canvas, path, theme, width: 8, era: era);
  }
}

void _paintHighways(
  Canvas canvas,
  MapNetwork network,
  MapTheme theme,
  int seed,
  WorldEra era,
) {
  var index = 0;
  for (final highway in network.highways) {
    final path = roundedPolyline(highway.points, 34);
    final width = index == 0 ? 13.0 : 10.0;
    final edge = switch (era) {
      WorldEra.fantasy => const Color(0xFF8A6844),
      WorldEra.galactic => const Color(0xFF3E5C72),
      WorldEra.sandEmpire => const Color(0xFFC2A06A),
      WorldEra.steampunk => const Color(0xFF5C564C),
      WorldEra.modern => theme.roadEdge,
    };
    final fill = switch (era) {
      WorldEra.fantasy => const Color(0xFFC9A36A),
      WorldEra.galactic => const Color(0xFF6A8AA0),
      WorldEra.sandEmpire => const Color(0xFFE0C48A),
      WorldEra.steampunk => const Color(0xFF8A8175),
      WorldEra.modern => theme.highway,
    };
    final center = switch (era) {
      WorldEra.fantasy => const Color(0xFFB08958),
      WorldEra.galactic => const Color(0xFF4DE0F0),
      WorldEra.sandEmpire => const Color(0xFFD2B27A),
      WorldEra.steampunk => const Color(0xFF6E675C),
      WorldEra.modern => theme.road,
    };
    canvas.drawPath(
      path.shift(_shadowShift),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width + 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = theme.shadow,
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = edge,
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width - 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width - 7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = center,
    );
    _milestone(canvas, highway.points, theme, seed + index);
    index++;
  }
}

void _milestone(Canvas canvas, List<Offset> points, MapTheme theme, int seed) {
  final length = polylineLength(points);
  if (length < 80) return;
  final sample = samplePolyline(points, length * 0.42);
  final at = sample.at + Offset(-sample.dir.dy, sample.dir.dx) * 14;
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: at + _shadowShift, width: 10, height: 12),
      const Radius.circular(2),
    ),
    Paint()..color = theme.shadow,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: at, width: 10, height: 12),
      const Radius.circular(2),
    ),
    Paint()..color = theme.pad,
  );
  canvas.drawRect(
    Rect.fromCenter(center: at + const Offset(0, -2), width: 6, height: 2),
    Paint()..color = theme.roadEdge,
  );
}

void _paintPlazas(Canvas canvas, MapNetwork network, MapTheme theme) {
  for (final at in network.roundabouts) {
    canvas.drawCircle(at + _shadowShift, 12, Paint()..color = theme.shadow);
    canvas.drawCircle(at, 11, Paint()..color = theme.roadEdge);
    canvas.drawCircle(at, 7.5, Paint()..color = theme.road);
    canvas.drawCircle(at, 4, Paint()..color = theme.plaza);
    canvas.drawCircle(at, 2, Paint()..color = theme.treeA);
  }
}

void _paintRails(
  Canvas canvas,
  MapNetwork network,
  MapTheme theme,
  WorldEra era,
) {
  if (era.isFantasy) {
    _paintCaravanTrail(canvas, network, theme);
    return;
  }
  if (era.isGalactic) {
    _paintMaglevGuide(canvas, network);
    return;
  }
  final tie = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.8
    ..strokeCap = StrokeCap.round
    ..color = theme.railTie;
  final rail = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5
    ..strokeCap = StrokeCap.round
    ..color = theme.rail;
  for (final line in network.rails) {
    final path = roundedPolyline(line.points, 26);
    for (final metric in path.computeMetrics()) {
      for (var distance = 0.0; distance < metric.length; distance += 8) {
        final tangent = metric.getTangentForOffset(distance);
        if (tangent == null) continue;
        final normal = tangent.vector;
        final length = normal.distance;
        if (length == 0) continue;
        final unit = Offset(-normal.dy / length, normal.dx / length) * 4.2;
        canvas.drawLine(tangent.position - unit, tangent.position + unit, tie);
      }
      canvas.drawPath(_offsetPath(metric, 2.1), rail);
      canvas.drawPath(_offsetPath(metric, -2.1), rail);
    }
  }
  for (final station in network.stations) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: station + _shadowShift, width: 18, height: 10),
        const Radius.circular(3),
      ),
      Paint()..color = theme.shadow,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: station, width: 18, height: 10),
        const Radius.circular(3),
      ),
      Paint()..color = theme.pad,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: station + const Offset(0, -6),
        width: 16,
        height: 3,
      ),
      Paint()..color = theme.roadEdge,
    );
  }
}

void _paintMaglevGuide(Canvas canvas, MapNetwork network) {
  final bed = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 6.4
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xFF8AA4B6);
  final glow = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xFF4DE0F0);
  for (final line in network.rails) {
    final path = roundedPolyline(line.points, 26);
    canvas.drawPath(path, bed);
    canvas.drawPath(path, glow);
  }
  for (final station in network.stations) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: station, width: 18, height: 10),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFD7E6EE),
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: station + const Offset(0, -1),
        width: 12,
        height: 2.2,
      ),
      Paint()..color = const Color(0xFF4DE0F0),
    );
  }
}

void _paintCaravanTrail(Canvas canvas, MapNetwork network, MapTheme theme) {
  final trail = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 5.5
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xFFC9A36A);
  final edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 7.2
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xFF8A6844);
  for (final line in network.rails) {
    final path = roundedPolyline(line.points, 26);
    canvas.drawPath(path, edge);
    canvas.drawPath(path, trail);
  }
  for (final station in network.stations) {
    _paintInn(canvas, station, theme);
  }
}

void _paintBridges(Canvas canvas, MapNetwork network, MapTheme theme) {
  final rail = Paint()
    ..color = theme.ink.withValues(alpha: 0.45)
    ..strokeWidth = 1.6
    ..strokeCap = StrokeCap.round;
  for (final crossing in network.crossings) {
    if (!crossing.overWater) continue;
    final at = crossing.at;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: at, width: 18, height: 8),
        const Radius.circular(2),
      ),
      Paint()..color = theme.pad,
    );
    canvas.drawLine(at + const Offset(-8, -4), at + const Offset(8, -4), rail);
    canvas.drawLine(at + const Offset(-8, 4), at + const Offset(8, 4), rail);
    canvas.drawRect(
      Rect.fromCenter(center: at + const Offset(-9, 0), width: 2, height: 7),
      Paint()..color = theme.plaza,
    );
    canvas.drawRect(
      Rect.fromCenter(center: at + const Offset(9, 0), width: 2, height: 7),
      Paint()..color = theme.plaza,
    );
  }
}

void _paintTowns(
  Canvas canvas,
  Size size,
  MapWorld world,
  AtlasIndex atlas,
  MapTheme theme,
  int hereId,
  double zoom,
  WorldEra era,
) {
  final seed = world.terrainSeed ?? 0;
  for (final place in world.locations) {
    if (isBiomeBackground(place.background)) continue;
    final at = Offset(place.dx * size.width, place.dy * size.height);
    final coast = terrainCoast(seed);
    final here = Offset(place.dx, place.dy);
    final coastal =
        inWater(here, coast) ||
        inWater(here + const Offset(0, 0.05), coast) ||
        inWater(here + const Offset(0.04, 0.03), coast) ||
        inWater(here + const Offset(-0.04, 0.03), coast);
    if (coastal) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: at + _shadowShift, width: 108, height: 78),
          const Radius.circular(22),
        ),
        Paint()..color = theme.shadow,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: at, width: 108, height: 78),
          const Radius.circular(22),
        ),
        Paint()..color = theme.shore,
      );
    }
    final node = atlas.byId('r${place.id}');
    final kit = cultureById(node?.cultureId ?? 'angloFantasy');
    final kind = place.background ?? 'plains';
    final important = place.id == hereId || kind == 'city' || kind == 'town';
    if (important) {
      canvas.drawOval(
        Rect.fromCenter(center: at + _shadowShift, width: 72, height: 44),
        Paint()..color = theme.shadow,
      );
      canvas.drawOval(
        Rect.fromCenter(center: at, width: 72, height: 44),
        Paint()..color = theme.pad,
      );
    }
    if (kind != 'city' && kind != 'town' && kind != 'village') {
      _paintTerrainLocation(
        canvas,
        at,
        kind,
        theme,
        skylineSeed: seed + place.id,
      );
      if (place.id == hereId) _cultureMarker(canvas, at, kit, theme);
      continue;
    }
    final count = zoom < 0.9
        ? 3
        : switch (kind) {
            'city' => 8,
            'town' => 6,
            'village' => 5,
            _ => 4,
          };
    final skylineSeed = childSeed(seed, 'r${place.id}', 'skyline');
    final rng = Mulberry32(skylineSeed);
    final styleRng = Mulberry32(
      childSeed(seed, 'r${place.id}', 'architecture'),
    );
    final roof = switch (era) {
      WorldEra.fantasy =>
        kind == 'village' ? RoofShape.thatch : RoofShape.gable,
      WorldEra.galactic => RoofShape.flat,
      WorldEra.sandEmpire => RoofShape.dome,
      WorldEra.steampunk => RoofShape.gable,
      WorldEra.modern => kit.roofs[styleRng.nextInt(kit.roofs.length)],
    };
    final wall = switch (era) {
      WorldEra.fantasy => const Color(0xFFE7CBA4),
      WorldEra.galactic => const Color(0xFF6E8CA0),
      WorldEra.sandEmpire => const Color(0xFFE2C48A),
      WorldEra.steampunk => const Color(0xFF8C4A3A),
      WorldEra.modern => kit.walls[styleRng.nextInt(kit.walls.length)],
    };
    final accent = switch (era) {
      WorldEra.fantasy => const Color(0xFF7A4A32),
      WorldEra.galactic => const Color(0xFF4DE0F0),
      WorldEra.sandEmpire => const Color(0xFFC4843A),
      WorldEra.steampunk => const Color(0xFF4A5560),
      WorldEra.modern => kit.accents[styleRng.nextInt(kit.accents.length)],
    };
    final plots = culturePlots(
      pattern: kit.pattern,
      count: count,
      seed: skylineSeed,
    );
    for (var i = 0; i < count; i++) {
      final plot = plots[i];
      final spot = at + Offset((plot.dx - 0.5) * 62, (plot.dy - 0.5) * 42);
      _roofPlot(
        canvas,
        spot,
        Size(13 + rng.nextDouble() * 8, 11 + rng.nextDouble() * 6),
        wall,
        roof,
        accent,
        rng.nextDouble() * 0.4 - 0.2,
        theme,
        kit.id,
      );
      if (era.isSteampunk) _paintSteampunkStack(canvas, spot);
      if (era.isFantasy) _paintFantasyPlot(canvas, spot);
      if (era.isGalactic) _paintGalacticPlot(canvas, spot);
      if (era.isSandEmpire) _paintSandPlot(canvas, spot);
    }
    if (kind == 'city') {
      switch (era) {
        case WorldEra.fantasy:
          _paintCastle(canvas, at, theme);
        case WorldEra.galactic:
          _paintGalacticSpire(canvas, at);
          _paintSpaceport(canvas, size, at);
        case WorldEra.sandEmpire:
          _paintDesertPalace(canvas, at);
          _paintOrnithopterPad(canvas, size, at);
        case WorldEra.steampunk:
          _paintClockTower(canvas, at);
          _paintFactory(canvas, at);
          _paintAirshipDock(canvas, size, at);
        case WorldEra.modern:
          _paintCitySkyline(canvas, at, kit, theme);
          _paintAirport(canvas, size, at, theme);
      }
      if (coastal) _paintPort(canvas, at, coast, theme, era);
    }
    if (important) _cultureMarker(canvas, at, kit, theme);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: at + const Offset(0, 18), width: 16, height: 6),
        const Radius.circular(2),
      ),
      Paint()..color = theme.plaza,
    );
    if (place.locked) {
      canvas.drawCircle(
        at + const Offset(18, -16),
        4,
        Paint()..color = theme.muted,
      );
    }
  }
}

void _paintTerrainLocation(
  Canvas canvas,
  Offset at,
  String kind,
  MapTheme theme, {
  required int skylineSeed,
}) {
  final rng = Mulberry32(childSeed(skylineSeed, 'terrain-place', kind));
  final line = Paint()
    ..color = theme.ink.withValues(alpha: 0.7)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.3
    ..strokeCap = StrokeCap.round;
  switch (kind) {
    case 'forest':
      for (var i = 0; i < 12; i++) {
        final x = at.dx - 26 + rng.nextDouble() * 52;
        final y = at.dy - 16 + rng.nextDouble() * 28;
        final height = 11 + rng.nextDouble() * 9;
        canvas.drawPath(
          Path()
            ..moveTo(x, y - height)
            ..lineTo(x - 6, y + 3)
            ..lineTo(x + 6, y + 3)
            ..close(),
          Paint()..color = theme.treeB,
        );
      }
    case 'mountain':
      for (var i = 0; i < 4; i++) {
        final x = at.dx - 24 + i * 16;
        canvas.drawPath(
          Path()
            ..moveTo(x - 13, at.dy + 15)
            ..lineTo(x, at.dy - 13.0 - rng.nextDouble() * 6)
            ..lineTo(x + 13, at.dy + 15),
          line..strokeWidth = 1.8,
        );
      }
    case 'beach':
      canvas.drawOval(
        Rect.fromCenter(center: at, width: 54, height: 28),
        Paint()..color = theme.shore,
      );
      canvas.drawLine(
        at + const Offset(-16, 5),
        at + const Offset(16, 5),
        line,
      );
      canvas.drawLine(at + const Offset(0, -4), at + const Offset(0, 10), line);
      canvas.drawPath(
        Path()
          ..moveTo(at.dx, at.dy - 4)
          ..lineTo(at.dx + 9, at.dy - 1)
          ..lineTo(at.dx, at.dy + 2)
          ..close(),
        Paint()..color = theme.roadEdge,
      );
    case 'hills':
      for (var i = 0; i < 3; i++) {
        canvas.drawArc(
          Rect.fromCenter(
            center: at + Offset(-10 + i * 10, 8),
            width: 38,
            height: 26,
          ),
          math.pi,
          math.pi,
          false,
          line,
        );
      }
    case 'swamp' || 'wetlands':
      for (var i = 0; i < 4; i++) {
        final pond = at + Offset(-18 + i * 12.0, rng.nextDouble() * 9 - 4);
        canvas.drawOval(
          Rect.fromCenter(center: pond, width: 13, height: 6),
          Paint()..color = theme.water,
        );
        canvas.drawLine(
          pond + const Offset(0, -2),
          pond + const Offset(1, -8),
          line,
        );
      }
    case 'desert':
      for (var i = 0; i < 3; i++) {
        canvas.drawArc(
          Rect.fromCenter(
            center: at + Offset(0, 8 - i * 5),
            width: 50 - i * 10,
            height: 18 - i * 3,
          ),
          math.pi,
          math.pi,
          false,
          Paint()
            ..color = i.isEven ? theme.shore : theme.roadEdge
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    case 'plains':
      for (var i = 0; i < 12; i++) {
        final x = at.dx - 23 + rng.nextDouble() * 46;
        final y = at.dy - 8 + rng.nextDouble() * 16;
        canvas.drawLine(
          Offset(x, y + 4),
          Offset(x + 1, y - 4),
          Paint()
            ..color = theme.treeA
            ..strokeWidth = 1,
        );
      }
    case 'lake':
      canvas.drawOval(
        Rect.fromCenter(center: at, width: 56, height: 30),
        Paint()..color = theme.water,
      );
      canvas.drawOval(
        Rect.fromCenter(center: at, width: 60, height: 34),
        Paint()
          ..color = theme.shore
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    case 'ruins':
      for (var i = 0; i < 4; i++) {
        final x = at.dx - 21 + i * 12.0;
        final top = at.dy - 7 - rng.nextDouble() * 4;
        canvas.drawLine(Offset(x, top), Offset(x + 6, at.dy + 10), line);
        canvas.drawLine(
          Offset(x + 6, at.dy + 10),
          Offset(x + 12, top + 2),
          line,
        );
      }
    default:
      canvas.drawCircle(at, 11, Paint()..color = theme.landHill);
  }
}

void _paintCitySkyline(
  Canvas canvas,
  Offset at,
  CultureKit kit,
  MapTheme theme,
) {
  const towers = <(double, double, double)>[
    (-15, 9, 18),
    (-4, 10, 28),
    (8, 9, 23),
    (18, 7, 16),
  ];
  for (var i = 0; i < towers.length; i++) {
    final (x, width, height) = towers[i];
    final body = Rect.fromLTWH(
      at.dx + x - width / 2,
      at.dy - height + 5,
      width,
      height,
    );
    canvas.drawRect(body.shift(_shadowShift), Paint()..color = theme.shadow);
    canvas.drawRect(body, Paint()..color = kit.walls[i % kit.walls.length]);
    canvas.drawRect(
      Rect.fromLTWH(body.left - 1, body.top, body.width + 2, 2),
      Paint()..color = kit.accents[i % kit.accents.length],
    );
    for (var y = body.top + 4; y < body.bottom - 1; y += 4) {
      canvas.drawRect(
        Rect.fromLTWH(body.left + 2, y, body.width - 4, 1.5),
        Paint()..color = theme.ink.withValues(alpha: 0.7),
      );
    }
  }
}

void _paintAirport(Canvas canvas, Size mapSize, Offset at, MapTheme theme) {
  final side = at.dx < mapSize.width / 2 ? 1.0 : -1.0;
  final airport = at + Offset(side * 44, 22);
  canvas.save();
  canvas.translate(airport.dx, airport.dy);
  if (side < 0) canvas.rotate(math.pi);
  canvas.drawRect(
    Rect.fromCenter(center: Offset.zero, width: 36, height: 8),
    Paint()..color = theme.roadEdge,
  );
  for (var x = -13.0; x <= 13; x += 8) {
    canvas.drawRect(
      Rect.fromCenter(center: Offset(x, 0), width: 3, height: 1.2),
      Paint()..color = theme.pad,
    );
  }
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, 9), width: 12, height: 5),
      const Radius.circular(1),
    ),
    Paint()..color = theme.pad,
  );
  canvas.drawRect(
    Rect.fromCenter(center: const Offset(0, 7), width: 8, height: 2),
    Paint()..color = theme.highway,
  );
  canvas.restore();
}

void _paintPort(
  Canvas canvas,
  Offset at,
  int coast,
  MapTheme theme,
  WorldEra era,
) {
  final outward = switch (coast) {
    0 => const Offset(-1, 0),
    1 => const Offset(1, 0),
    2 => const Offset(0, -1),
    _ => const Offset(0, 1),
  };
  final across = Offset(-outward.dy, outward.dx);
  final dockStart = at + outward * 20;
  final dockEnd = at + outward * 43;
  final pierPaint = Paint()
    ..color = theme.roadEdge
    ..strokeWidth = 2.5
    ..strokeCap = StrokeCap.square;
  for (final side in const [-4.0, 4.0]) {
    canvas.drawLine(
      dockStart + across * side,
      dockEnd + across * side,
      pierPaint,
    );
  }
  canvas.drawLine(
    dockEnd - across * 7,
    dockEnd + across * 7,
    pierPaint..strokeWidth = 3.5,
  );
  final ship = dockEnd + outward * 9;
  canvas.save();
  canvas.translate(ship.dx, ship.dy);
  canvas.rotate(math.atan2(outward.dy, outward.dx));
  _paintEraShip(canvas, era, theme);
  canvas.restore();
}

void _roofPlot(
  Canvas canvas,
  Offset at,
  Size size,
  Color wall,
  RoofShape roof,
  Color accent,
  double turn,
  MapTheme theme,
  String cultureId,
) {
  canvas.save();
  canvas.translate(at.dx, at.dy);
  canvas.rotate(turn);
  final plot = RRect.fromRectAndRadius(
    Rect.fromCenter(
      center: Offset.zero,
      width: size.width,
      height: size.height,
    ),
    const Radius.circular(3.5),
  );
  canvas.drawRRect(plot.shift(_shadowShift), Paint()..color = theme.shadow);
  canvas.drawRRect(plot, Paint()..color = wall);
  switch (roof) {
    case RoofShape.dome || RoofShape.tent || RoofShape.cone:
      canvas.drawCircle(
        Offset.zero,
        size.width * 0.28,
        Paint()..color = accent,
      );
    case RoofShape.gable:
      canvas.drawPath(
        Path()
          ..moveTo(-size.width * 0.46, 0)
          ..lineTo(0, -size.height * 0.4)
          ..lineTo(size.width * 0.46, 0)
          ..close(),
        Paint()..color = accent,
      );
    case RoofShape.hip:
      canvas.drawPath(
        Path()
          ..moveTo(-size.width * 0.42, -size.height * 0.02)
          ..lineTo(-size.width * 0.25, -size.height * 0.34)
          ..lineTo(size.width * 0.25, -size.height * 0.34)
          ..lineTo(size.width * 0.42, -size.height * 0.02)
          ..close(),
        Paint()..color = accent,
      );
    case RoofShape.flat:
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: size.width * 0.62,
            height: size.height * 0.5,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = accent.withValues(alpha: 0.55),
      );
    case RoofShape.curvedTile:
      final eave = Path()
        ..moveTo(-size.width * 0.5, -size.height * 0.05)
        ..quadraticBezierTo(
          -size.width * 0.39,
          cultureId == 'chinese' ? -size.height * 0.42 : -size.height * 0.32,
          0,
          -size.height * 0.3,
        )
        ..quadraticBezierTo(
          size.width * 0.39,
          cultureId == 'chinese' ? -size.height * 0.42 : -size.height * 0.32,
          size.width * 0.5,
          -size.height * 0.05,
        )
        ..lineTo(size.width * 0.36, -size.height * 0.14)
        ..quadraticBezierTo(
          0,
          -size.height * 0.48,
          -size.width * 0.36,
          -size.height * 0.14,
        )
        ..close();
      canvas.drawPath(eave, Paint()..color = accent);
      if (cultureId == 'chinese') {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: size.width * 0.1,
            height: size.height * 0.3,
          ),
          Paint()..color = wall,
        );
      }
    case RoofShape.thatch:
      canvas.drawPath(
        Path()
          ..moveTo(-size.width * 0.5, 0)
          ..quadraticBezierTo(0, -size.height * 0.55, size.width * 0.5, 0)
          ..close(),
        Paint()..color = const Color(0xFFC4A15A),
      );
    case RoofShape.barrel:
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset.zero,
          width: size.width * 0.8,
          height: size.height * 0.7,
        ),
        0.2,
        2.6,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = accent,
      );
    default:
      canvas.drawLine(
        Offset(-size.width * 0.32, 0),
        Offset(size.width * 0.32, 0),
        Paint()
          ..color = accent
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
      );
  }
  if (theme.night) {
    canvas.drawCircle(
      const Offset(2, 1),
      1.3,
      Paint()..color = const Color(0xFFE8C878),
    );
  }
  canvas.restore();
}

void _cultureMarker(Canvas canvas, Offset at, CultureKit kit, MapTheme theme) {
  final marker = at + const Offset(0, -27);
  final red = kit.accents.first;
  final gold = kit.accents.last;
  final wall = kit.walls.first;
  final dark = theme.ink;
  canvas.save();
  canvas.translate(marker.dx, marker.dy);
  switch (kit.landmark) {
    case 'shrine gate':
      canvas.drawRect(
        const Rect.fromLTWH(-8, -1, 2.5, 14),
        Paint()..color = red,
      );
      canvas.drawRect(
        const Rect.fromLTWH(5.5, -1, 2.5, 14),
        Paint()..color = red,
      );
      canvas.drawPath(
        Path()
          ..moveTo(-12, -3)
          ..lineTo(-10, -8)
          ..lineTo(-7, -6)
          ..lineTo(0, -7)
          ..lineTo(7, -6)
          ..lineTo(10, -8)
          ..lineTo(12, -3)
          ..close(),
        Paint()..color = red,
      );
      canvas.drawLine(
        const Offset(-9, 0),
        const Offset(9, 0),
        Paint()
          ..color = gold
          ..strokeWidth = 1.8,
      );
    case 'gate tower':
      canvas.drawRect(
        const Rect.fromLTWH(-6, -2, 12, 14),
        Paint()..color = wall,
      );
      for (var level = 0; level < 3; level++) {
        final y = -5.0 + level * 4;
        final half = 11.0 - level * 2.5;
        canvas.drawPath(
          Path()
            ..moveTo(-half, y + 2)
            ..lineTo(-half + 2.5, y - 1)
            ..lineTo(half - 2.5, y - 1)
            ..lineTo(half, y + 2)
            ..close(),
          Paint()..color = level.isEven ? red : gold,
        );
      }
      canvas.drawRect(
        const Rect.fromLTWH(-1.5, 3, 3, 7),
        Paint()..color = dark,
      );
    case 'palace gate':
      canvas.drawRect(const Rect.fromLTWH(-8, -1, 3, 13), Paint()..color = red);
      canvas.drawRect(
        const Rect.fromLTWH(-1.5, -1, 3, 13),
        Paint()..color = wall,
      );
      canvas.drawRect(const Rect.fromLTWH(5, -1, 3, 13), Paint()..color = red);
      canvas.drawPath(
        Path()
          ..moveTo(-12, -2)
          ..lineTo(-9, -8)
          ..lineTo(-5, -5)
          ..lineTo(0, -6)
          ..lineTo(5, -5)
          ..lineTo(9, -8)
          ..lineTo(12, -2)
          ..close(),
        Paint()..color = gold,
      );
    case 'church spire' || 'chapel' || 'plaza church':
      canvas.drawRect(
        const Rect.fromLTWH(-8, 1, 16, 11),
        Paint()..color = wall,
      );
      canvas.drawPath(
        Path()
          ..moveTo(-10, 2)
          ..lineTo(-5, -2)
          ..lineTo(-2, -2)
          ..lineTo(0, -12)
          ..lineTo(3, -2)
          ..lineTo(5, -2)
          ..lineTo(10, 2)
          ..close(),
        Paint()..color = red,
      );
      canvas.drawRect(const Rect.fromLTWH(-1, 5, 2, 7), Paint()..color = dark);
      if (kit.landmark == 'plaza church') {
        for (var step = 0; step < 3; step++) {
          canvas.drawLine(
            Offset(-11 + step * 2, 13 - step * 2.2),
            Offset(11 - step * 2, 13 - step * 2.2),
            Paint()
              ..color = gold
              ..strokeWidth = 1,
          );
        }
      }
    case 'piazza fountain':
      canvas.drawCircle(const Offset(0, 5), 8, Paint()..color = gold);
      canvas.drawCircle(
        const Offset(0, 5),
        5,
        Paint()..color = const Color(0xFF5A9AB0),
      );
      canvas.drawRect(
        const Rect.fromLTWH(-1, -8, 2, 10),
        Paint()..color = wall,
      );
      canvas.drawCircle(const Offset(0, -9), 2, Paint()..color = red);
    case 'arcaded square' || 'plaza mayor':
      canvas.drawRect(
        const Rect.fromLTWH(-12, -1, 24, 13),
        Paint()..color = wall,
      );
      for (var i = 0; i < 3; i++) {
        canvas.drawArc(
          Rect.fromCenter(center: Offset(-7 + i * 7.0, 7), width: 5, height: 8),
          math.pi,
          math.pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..color = red,
        );
      }
      if (kit.landmark == 'plaza mayor') {
        canvas.drawPath(
          Path()
            ..moveTo(-14, -2)
            ..lineTo(-9, -7)
            ..lineTo(0, -5)
            ..lineTo(9, -7)
            ..lineTo(14, -2)
            ..close(),
          Paint()..color = gold,
        );
      }
    case 'hill fort':
      canvas.drawRect(
        const Rect.fromLTWH(-12, -1, 24, 13),
        Paint()..color = wall,
      );
      for (var x = -10.0; x <= 8; x += 6) {
        canvas.drawRect(Rect.fromLTWH(x, -4, 3, 4), Paint()..color = red);
      }
      canvas.drawRect(const Rect.fromLTWH(-2, 4, 4, 8), Paint()..color = dark);
    case 'courtyard gate':
      canvas.drawRect(
        const Rect.fromLTWH(-9, 0, 18, 12),
        Paint()..color = wall,
      );
      canvas.drawCircle(const Offset(0, -1), 6, Paint()..color = gold);
      canvas.drawRect(
        const Rect.fromLTWH(-7, -1, 14, 8),
        Paint()..color = wall,
      );
      canvas.drawPath(
        Path()
          ..moveTo(-2, 1)
          ..lineTo(-2, -4)
          ..lineTo(0, -8)
          ..lineTo(2, -4)
          ..lineTo(2, 1)
          ..close(),
        Paint()..color = dark,
      );
      canvas.drawRect(const Rect.fromLTWH(9, -7, 2, 19), Paint()..color = red);
      canvas.drawCircle(const Offset(10, -8), 2, Paint()..color = gold);
    case 'meeting tree':
      canvas.drawRect(
        const Rect.fromLTWH(-1.5, -1, 3, 13),
        Paint()..color = const Color(0xFF6A4A30),
      );
      for (final canopy in const [
        Rect.fromLTWH(-12, -10, 24, 13),
        Rect.fromLTWH(-8, -15, 16, 10),
      ]) {
        canvas.drawOval(canopy, Paint()..color = red);
      }
      canvas.drawOval(
        const Rect.fromLTWH(-5, -12, 10, 5),
        Paint()..color = gold,
      );
    case 'harbour sheds':
      canvas.drawLine(
        const Offset(-12, 8),
        const Offset(12, 8),
        Paint()
          ..color = const Color(0xFF568FA0)
          ..strokeWidth = 3,
      );
      for (var i = 0; i < 3; i++) {
        final x = -8.0 + i * 8;
        canvas.drawRect(Rect.fromLTWH(x, 0, 6, 6), Paint()..color = wall);
        canvas.drawPath(
          Path()
            ..moveTo(x - 1, 0)
            ..lineTo(x + 3, -5)
            ..lineTo(x + 7, 0)
            ..close(),
          Paint()..color = red,
        );
      }
      canvas.drawPath(
        Path()
          ..moveTo(-4, 6)
          ..lineTo(5, 6)
          ..lineTo(2, 10)
          ..lineTo(-2, 10)
          ..close(),
        Paint()..color = dark,
      );
    case 'harbour':
      canvas.drawLine(
        const Offset(-12, 8),
        const Offset(12, 8),
        Paint()
          ..color = const Color(0xFF568FA0)
          ..strokeWidth = 3,
      );
      canvas.drawPath(
        Path()
          ..moveTo(-11, 6)
          ..lineTo(11, 6)
          ..lineTo(6, 11)
          ..lineTo(-7, 11)
          ..close(),
        Paint()..color = dark,
      );
      canvas.drawLine(
        const Offset(0, -10),
        const Offset(0, 7),
        Paint()
          ..color = wall
          ..strokeWidth = 1.5,
      );
      canvas.drawPath(
        Path()
          ..moveTo(1, -8)
          ..lineTo(9, 3)
          ..lineTo(1, 3)
          ..close(),
        Paint()..color = red,
      );
      canvas.drawPath(
        Path()
          ..moveTo(-1, -5)
          ..lineTo(-8, 3)
          ..lineTo(-1, 3)
          ..close(),
        Paint()..color = gold,
      );
    case 'homestead ring':
      canvas.drawCircle(
        Offset.zero,
        10,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = gold,
      );
      for (var i = 0; i < 5; i++) {
        final angle = i * math.pi * 2 / 5;
        final hut = Offset(math.cos(angle) * 8, math.sin(angle) * 8);
        canvas.drawCircle(hut, 2.7, Paint()..color = wall);
        canvas.drawPath(
          Path()
            ..moveTo(hut.dx - 3, hut.dy)
            ..lineTo(hut.dx, hut.dy - 4)
            ..lineTo(hut.dx + 3, hut.dy)
            ..close(),
          Paint()..color = red,
        );
      }
    case 'main street':
      canvas.drawRect(
        const Rect.fromLTWH(-2, -10, 4, 22),
        Paint()..color = dark,
      );
      for (var i = 0; i < 4; i++) {
        final x = i.isEven ? -10.0 : 4.0;
        final y = i < 2 ? -7.0 : 3.0;
        canvas.drawRect(Rect.fromLTWH(x, y, 6, 7), Paint()..color = wall);
        canvas.drawRect(Rect.fromLTWH(x, y, 6, 2), Paint()..color = red);
      }
    case 'cairn':
      canvas.drawPath(
        Path()
          ..moveTo(-9, 6)
          ..quadraticBezierTo(-9, -5, 0, -9)
          ..quadraticBezierTo(9, -5, 9, 6)
          ..close(),
        Paint()..color = wall,
      );
      canvas.drawRect(const Rect.fromLTWH(-2, 1, 4, 8), Paint()..color = dark);
      for (var i = 0; i < 4; i++) {
        final stoneWidth = 12.0 - i * 2.5;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, 8 - i * 4.4),
            width: stoneWidth,
            height: 4.5,
          ),
          Paint()..color = i.isEven ? wall : gold,
        );
      }
    case 'stupa':
      canvas.drawRect(const Rect.fromLTWH(-7, 7, 14, 3), Paint()..color = red);
      canvas.drawPath(
        Path()
          ..moveTo(-6, 6)
          ..quadraticBezierTo(-5, -1, 0, -4)
          ..quadraticBezierTo(5, -1, 6, 6)
          ..close(),
        Paint()..color = wall,
      );
      canvas.drawRect(
        const Rect.fromLTWH(-1, -10, 2, 6),
        Paint()..color = gold,
      );
      canvas.drawCircle(const Offset(0, -11), 2, Paint()..color = red);
    case 'stepped well':
      for (var i = 0; i < 4; i++) {
        final inset = i * 2.5;
        canvas.drawRect(
          Rect.fromLTWH(-11 + inset, -8 + inset, 22 - inset * 2, 17 - inset),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = i.isEven ? red : gold,
        );
      }
      canvas.drawRect(
        const Rect.fromLTWH(-2, -1, 4, 5),
        Paint()..color = const Color(0xFF5A9AB0),
      );
    case 'lagoon village':
      canvas.drawLine(
        const Offset(-11, 8),
        const Offset(11, 8),
        Paint()
          ..color = const Color(0xFF4A9A94)
          ..strokeWidth = 2,
      );
      canvas.drawRect(
        const Rect.fromLTWH(-6, -4, 12, 8),
        Paint()..color = wall,
      );
      canvas.drawPath(
        Path()
          ..moveTo(-8, -4)
          ..lineTo(0, -10)
          ..lineTo(8, -4)
          ..close(),
        Paint()..color = red,
      );
      for (final x in const [-4.0, 4.0]) {
        canvas.drawLine(
          Offset(x, 3),
          Offset(x, 8),
          Paint()
            ..color = gold
            ..strokeWidth = 1.5,
        );
      }
    case 'market square':
      canvas.drawRect(
        const Rect.fromLTWH(-10, -4, 20, 12),
        Paint()..color = wall,
      );
      canvas.drawRect(
        const Rect.fromLTWH(-12, -7, 24, 4),
        Paint()..color = red,
      );
      for (final x in const [-8.0, -2.0, 4.0, 10.0]) {
        canvas.drawLine(
          Offset(x, -7),
          Offset(x, -3),
          Paint()
            ..color = gold
            ..strokeWidth = 1,
        );
      }
    default:
      canvas.drawRect(
        const Rect.fromLTWH(-8, 0, 16, 12),
        Paint()..color = wall,
      );
      canvas.drawPath(
        Path()
          ..moveTo(-10, 1)
          ..lineTo(0, -8)
          ..lineTo(10, 1)
          ..close(),
        Paint()..color = red,
      );
  }
  canvas.restore();
}

void _paintLandmarks(
  Canvas canvas,
  Size size,
  TerrainChart chart,
  MapTheme theme,
  WorldEra era,
) {
  for (final mark in chart.curiosities) {
    final at = Offset(mark.dx * size.width, mark.dy * size.height);
    final ground = Paint()..color = theme.pad;
    final line = Paint()
      ..color = theme.ink.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(
      Rect.fromCenter(center: at + _shadowShift, width: 24, height: 14),
      Paint()..color = theme.shadow,
    );
    switch (mark.kind) {
      case 'farmland':
      case 'riceTerrace':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: at, width: 22, height: 13),
            const Radius.circular(2),
          ),
          ground,
        );
        for (var row = -4.0; row <= 4; row += 3) {
          canvas.drawLine(
            at + Offset(-9, row),
            at + Offset(9, row),
            line..color = const Color(0xFF8F7542),
          );
        }
      case 'pasture':
        canvas.drawOval(
          Rect.fromCenter(center: at, width: 22, height: 12),
          Paint()..color = const Color(0xFF93A86A),
        );
        for (var x = -7.0; x <= 7; x += 7) {
          canvas.drawCircle(
            at + Offset(x, x == 0 ? 0 : 1),
            2.2,
            Paint()..color = const Color(0xFFF0E8D6),
          );
        }
        canvas.drawLine(
          at + const Offset(-10, 5),
          at + const Offset(10, 5),
          line,
        );
      case 'industrial':
        if (era.isFantasy) {
          _paintSmithy(canvas, at, theme);
          break;
        }
        if (era.isGalactic) {
          _paintRelay(canvas, at);
          break;
        }
        if (era.isSandEmpire) {
          _paintSpiceSilo(canvas, at);
          break;
        }
        if (era.isSteampunk) {
          _paintFactory(canvas, at);
          break;
        }
        for (var i = 0; i < 3; i++) {
          canvas.drawRect(
            Rect.fromLTWH(at.dx - 10 + i * 7, at.dy - 3, 6, 8),
            Paint()..color = const Color(0xFF8B7867),
          );
        }
        canvas.drawRect(
          Rect.fromLTWH(at.dx + 4, at.dy - 9, 2.4, 8),
          Paint()..color = const Color(0xFF6D625B),
        );
        canvas.drawLine(
          at + const Offset(-11, 5),
          at + const Offset(11, 5),
          line,
        );
      case 'park':
      case 'forest':
        for (var i = 0; i < 4; i++) {
          final x = at.dx - 8 + i * 5.3;
          canvas.drawCircle(
            Offset(x, at.dy + (i.isEven ? 1 : -1)),
            4,
            Paint()..color = i.isEven ? theme.treeA : theme.treeB,
          );
          canvas.drawLine(Offset(x, at.dy + 3), Offset(x, at.dy + 7), line);
        }
      case 'quarry':
      case 'mine':
        for (var i = 0; i < 3; i++) {
          canvas.drawArc(
            Rect.fromCenter(
              center: at + Offset(0, 5.0 - i * 3.0),
              width: 19.0 - i * 4.0,
              height: 8.0 - i,
            ),
            math.pi,
            math.pi,
            false,
            line..color = const Color(0xFF9D7659),
          );
        }
      case 'port':
      case 'harbour':
        canvas.drawLine(
          at + const Offset(-2, -10),
          at + const Offset(2, 8),
          line..strokeWidth = 2,
        );
        canvas.drawLine(
          at + const Offset(-2, 4),
          at + const Offset(10, 4),
          line..strokeWidth = 2,
        );
        canvas.save();
        canvas.translate(at.dx + 2, at.dy + 8);
        _paintEraShip(canvas, era, theme);
        canvas.restore();
      case 'logisticsHub':
      case 'station':
        if (era.isFantasy) {
          _paintInn(canvas, at, theme);
          break;
        }
        if (era.isGalactic) {
          _paintDock(canvas, at);
          break;
        }
        if (era.isSandEmpire) {
          _paintCaravanPost(canvas, at);
          break;
        }
        if (era.isSteampunk) {
          _paintRailHall(canvas, at);
          break;
        }
        for (var i = 0; i < 3; i++) {
          canvas.drawRect(
            Rect.fromLTWH(at.dx - 10 + i * 7, at.dy - 3, 6, 7),
            Paint()..color = theme.pad,
          );
          canvas.drawRect(
            Rect.fromLTWH(at.dx - 10 + i * 7, at.dy - 3, 6, 7),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.8
              ..color = theme.ink,
          );
        }
        canvas.drawLine(
          at + const Offset(-12, 6),
          at + const Offset(12, 6),
          line,
        );
      case 'orchard':
        for (var i = 0; i < 3; i++) {
          for (var row = 0; row < 2; row++) {
            canvas.drawCircle(
              at + Offset(-6 + i * 6, -2 + row * 5),
              2.1,
              Paint()..color = theme.treeA,
            );
          }
        }
      case 'ruralSettlement':
        for (var i = 0; i < 3; i++) {
          final x = at.dx - 7 + i * 7;
          canvas.drawRect(
            Rect.fromLTWH(x - 2, at.dy - 1, 5, 6),
            Paint()..color = theme.pad,
          );
          canvas.drawLine(Offset(x - 3, at.dy - 1), Offset(x, at.dy - 5), line);
          canvas.drawLine(Offset(x, at.dy - 5), Offset(x + 3, at.dy - 1), line);
        }
      default:
        canvas.drawCircle(at, 4, Paint()..color = theme.roadEdge);
    }
  }
}

void _paintTraffic(
  Canvas canvas,
  MapNetwork network,
  double seconds,
  int minute,
  MapTheme theme,
  WorldEra era,
) {
  var lane = 0;
  for (final road in [
    ...network.roads.where((span) => !span.locked),
    ...network.highways,
  ]) {
    switch (era) {
      case WorldEra.fantasy:
        _carriagesOn(canvas, road.points, lane, seconds, minute, theme);
      case WorldEra.galactic:
        _speedersOn(canvas, road.points, lane, seconds, minute);
      case WorldEra.sandEmpire:
        _skiffsOn(canvas, road.points, lane, seconds, minute);
      case WorldEra.steampunk:
        _steamCarsOn(canvas, road.points, lane, seconds, minute);
      case WorldEra.modern:
        _carsOn(canvas, road.points, lane, seconds, minute, theme);
    }
    lane++;
  }
  for (final rail in network.rails) {
    switch (era) {
      case WorldEra.fantasy:
        _wagonTrainOn(canvas, rail.points, seconds, theme);
      case WorldEra.galactic:
        _maglevOn(canvas, rail.points, seconds);
      case WorldEra.sandEmpire:
        _sandTrainOn(canvas, rail.points, seconds);
      case WorldEra.steampunk:
        _steamTrainOn(canvas, rail.points, seconds);
      case WorldEra.modern:
        _trainOn(canvas, rail.points, seconds, theme);
    }
  }
}

void _carsOn(
  Canvas canvas,
  List<Offset> points,
  int lane,
  double seconds,
  int minute,
  MapTheme theme,
) {
  final length = polylineLength(points);
  if (length < 30) return;
  final rng = Mulberry32(childSeed(lane, 'traffic', 'cars'));
  final count = _spanTrafficCount(length, rng, minute);
  for (var i = 0; i < count; i++) {
    final forward = rng.nextBool();
    final kind = rng.nextDouble();
    final pace = kind < 0.18
        ? 18.0 + rng.nextDouble() * 8
        : kind < 0.38
        ? 34.0 + rng.nextDouble() * 14
        : 24.0 + rng.nextDouble() * 18;
    final travel =
        (seconds * pace + rng.nextDouble() * length + i * length / count) %
        length;
    final along = forward ? travel : length - travel;
    final sample = samplePolyline(points, along);
    final laneShift = 2.6 + rng.nextDouble() * 1.4;
    final side =
        Offset(-sample.dir.dy, sample.dir.dx) *
        (forward ? laneShift : -laneShift);
    final at = sample.at + side;
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(
      forward ? sample.dir.direction : sample.dir.direction + math.pi,
    );
    if (rng.nextDouble() < 0.08) {
      _paintWorldEmergency(canvas, WorldEra.modern, seconds, rng);
    } else {
      _paintWorldRoadVehicle(canvas, theme, rng, kind);
    }
    canvas.restore();
  }
}

void _trainOn(
  Canvas canvas,
  List<Offset> points,
  double seconds,
  MapTheme theme,
) {
  final length = polylineLength(points);
  if (length < 40) return;
  const speed = 42.0;
  final cycle = length * 2;
  final travel = (seconds * speed) % cycle;
  final forward = travel <= length;
  final head = forward ? travel : cycle - travel;
  for (var i = 0; i < 4; i++) {
    final along = (head - i * 14).clamp(0.0, length);
    final sample = samplePolyline(points, along);
    canvas.save();
    canvas.translate(sample.at.dx, sample.at.dy);
    canvas.rotate(sample.dir.direction + (forward ? 0 : math.pi));
    final width = i == 0 ? 13.0 : 12.0;
    final height = i == 0 ? 8.0 : 7.0;
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: width, height: height),
      Paint()..color = i == 0 ? const Color(0xFFD95B48) : theme.pad,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(i == 0 ? 2 : 0, 0),
        width: i == 0 ? 3 : 6,
        height: 3,
      ),
      Paint()..color = theme.rail,
    );
    canvas.restore();
  }
}

void _paintLabels(
  Canvas canvas,
  Size size,
  MapWorld world,
  TerrainChart chart,
  MapTheme theme,
  int hereId,
  double zoom,
) {
  final placed = <Rect>[];
  final towns = [...settlementLocations(world)]
    ..sort((a, b) {
      int rank(MapLocation place) {
        if (place.id == hereId) return 0;
        if (place.background == 'city') return 1;
        return 2;
      }

      return rank(a).compareTo(rank(b));
    });
  for (final place in towns) {
    final at = Offset(place.dx * size.width, place.dy * size.height + 40);
    _placeLabel(canvas, place.displayName, at, placed, theme, town: true);
  }
  if (zoom >= 1.05) {
    for (final mark in chart.curiosities) {
      final at = Offset(mark.dx * size.width, mark.dy * size.height + 16);
      _placeLabel(canvas, mark.name, at, placed, theme, town: false);
    }
  }
}

void _placeLabel(
  Canvas canvas,
  String text,
  Offset at,
  List<Rect> placed,
  MapTheme theme, {
  required bool town,
}) {
  final style = TextStyle(
    fontFamily: _font,
    fontSize: town ? 13 : 10,
    fontWeight: town ? FontWeight.w600 : FontWeight.w400,
    color: town ? theme.ink : theme.muted,
  );
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  var origin = at - Offset(painter.width / 2, 0);
  var rect = Rect.fromLTWH(
    origin.dx - 6,
    origin.dy - 3,
    painter.width + 12,
    painter.height + 6,
  );
  var hops = 0;
  while (placed.any((other) => other.overlaps(rect)) && hops < 8) {
    origin += Offset(hops.isEven ? 18 : -18, 14);
    rect = Rect.fromLTWH(
      origin.dx - 6,
      origin.dy - 3,
      painter.width + 12,
      painter.height + 6,
    );
    hops++;
  }
  if (placed.any((other) => other.overlaps(rect))) {
    if (!town) return;
    canvas.drawLine(
      at,
      origin + Offset(painter.width / 2, 0),
      Paint()
        ..color = theme.muted.withValues(alpha: 0.5)
        ..strokeWidth = 1,
    );
  }
  placed.add(rect);
  if (town) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.shift(_shadowShift),
        const Radius.circular(10),
      ),
      Paint()..color = theme.shadow,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(10)),
      Paint()..color = theme.labelFill,
    );
  } else {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(8)),
      Paint()..color = theme.land.withValues(alpha: 0.45),
    );
  }
  painter.paint(canvas, origin);
}

void _paintSnow(Canvas canvas, Size size, int seed, MapTheme theme) {
  final rng = Mulberry32(childSeed(seed, 'world', 'snow'));
  for (var i = 0; i < 18; i++) {
    final at = Offset(
      rng.nextDouble() * size.width,
      rng.nextDouble() * size.height,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: at,
        width: 18 + rng.nextDouble() * 16,
        height: 8 + rng.nextDouble() * 8,
      ),
      Paint()..color = theme.snow.withValues(alpha: 0.35),
    );
  }
}

void _strokeRoad(
  Canvas canvas,
  Path path,
  MapTheme theme, {
  required double width,
  WorldEra era = WorldEra.modern,
}) {
  final casing = switch (era) {
    WorldEra.fantasy => const Color(0xFF8A6844),
    WorldEra.galactic => const Color(0xFF3E5C72),
    WorldEra.sandEmpire => const Color(0xFFC2A06A),
    WorldEra.steampunk => const Color(0xFF5C564C),
    WorldEra.modern => theme.roadCasing,
  };
  final fill = switch (era) {
    WorldEra.fantasy => const Color(0xFFC9A36A),
    WorldEra.galactic => const Color(0xFF6A8AA0),
    WorldEra.sandEmpire => const Color(0xFFE0C48A),
    WorldEra.steampunk => const Color(0xFF8A8175),
    WorldEra.modern => theme.road,
  };
  canvas.drawPath(
    path.shift(_shadowShift),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = theme.shadow,
  );
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = casing,
  );
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width - 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = fill,
  );
}

Path _offsetPath(PathMetric metric, double offset) {
  final path = Path();
  var started = false;
  for (var distance = 0.0; distance <= metric.length; distance += 4) {
    final tangent = metric.getTangentForOffset(
      distance.clamp(0, metric.length),
    );
    if (tangent == null) continue;
    final normal = tangent.vector;
    final length = normal.distance;
    if (length == 0) continue;
    final point =
        tangent.position +
        Offset(-normal.dy / length, normal.dx / length) * offset;
    if (!started) {
      path.moveTo(point.dx, point.dy);
      started = true;
    } else {
      path.lineTo(point.dx, point.dy);
    }
  }
  return path;
}

void _dash(
  Canvas canvas,
  Path path,
  Paint paint, {
  double dash = 9,
  double gap = 6,
}) {
  for (final metric in path.computeMetrics()) {
    var distance = 0.0;
    while (distance < metric.length) {
      final next = math.min(distance + dash, metric.length);
      canvas.drawPath(metric.extractPath(distance, next), paint);
      distance = next + gap;
    }
  }
}

void _paintCastle(Canvas canvas, Offset at, MapTheme theme) {
  final stone = const Color(0xFFC8B7A2);
  final roof = const Color(0xFF7A4A32);
  canvas.drawRect(
    Rect.fromCenter(center: at + const Offset(0, 4), width: 28, height: 16),
    Paint()..color = theme.shadow,
  );
  canvas.drawRect(
    Rect.fromCenter(center: at, width: 26, height: 14),
    Paint()..color = stone,
  );
  for (var i = 0; i < 5; i++) {
    canvas.drawRect(
      Rect.fromLTWH(at.dx - 12 + i * 5.2, at.dy - 9, 3.2, 3.4),
      Paint()..color = stone,
    );
  }
  for (final x in const [-11.0, 11.0]) {
    canvas.drawRect(
      Rect.fromCenter(center: at + Offset(x, -8), width: 7, height: 16),
      Paint()..color = stone,
    );
    canvas.drawRect(
      Rect.fromCenter(center: at + Offset(x, -17), width: 9, height: 3),
      Paint()..color = roof,
    );
    canvas.drawRect(
      Rect.fromCenter(center: at + Offset(x, -4), width: 1.6, height: 3.2),
      Paint()..color = const Color(0xFF4A3428),
    );
  }
  canvas.drawPath(
    Path()
      ..moveTo(at.dx - 8, at.dy - 6)
      ..lineTo(at.dx, at.dy - 16)
      ..lineTo(at.dx + 8, at.dy - 6)
      ..close(),
    Paint()..color = roof,
  );
  canvas.drawRect(
    Rect.fromCenter(center: at + const Offset(0, 4), width: 5, height: 6),
    Paint()..color = const Color(0xFF4A3428),
  );
  canvas.drawRect(
    Rect.fromLTWH(at.dx + 1, at.dy - 20, 6, 3.4),
    Paint()..color = const Color(0xFF8A3A32),
  );
}

void _paintSmithy(Canvas canvas, Offset at, MapTheme theme) {
  canvas.drawRect(
    Rect.fromCenter(center: at, width: 14, height: 9),
    Paint()..color = const Color(0xFF8B6B4A),
  );
  canvas.drawPath(
    Path()
      ..moveTo(at.dx - 8, at.dy - 3)
      ..lineTo(at.dx, at.dy - 10)
      ..lineTo(at.dx + 8, at.dy - 3)
      ..close(),
    Paint()..color = const Color(0xFF6B3E2E),
  );
  canvas.drawRect(
    Rect.fromLTWH(at.dx + 4, at.dy - 12, 2, 6),
    Paint()..color = theme.ink,
  );
}

void _paintInn(Canvas canvas, Offset at, MapTheme theme) {
  canvas.drawRect(
    Rect.fromCenter(center: at, width: 16, height: 10),
    Paint()..color = const Color(0xFFE7CBA4),
  );
  canvas.drawPath(
    Path()
      ..moveTo(at.dx - 10, at.dy - 3)
      ..lineTo(at.dx, at.dy - 11)
      ..lineTo(at.dx + 10, at.dy - 3)
      ..close(),
    Paint()..color = const Color(0xFF7A4A32),
  );
  canvas.drawRect(
    Rect.fromCenter(center: at + const Offset(0, 2), width: 3, height: 4),
    Paint()..color = theme.ink,
  );
}

void _carriagesOn(
  Canvas canvas,
  List<Offset> points,
  int lane,
  double seconds,
  int minute,
  MapTheme theme,
) {
  final length = polylineLength(points);
  if (length < 30) return;
  final rng = Mulberry32(childSeed(lane, 'traffic', 'carriages'));
  final count = _spanTrafficCount(length, rng, minute);
  for (var i = 0; i < count; i++) {
    final forward = rng.nextBool();
    final pace = 11.0 + rng.nextDouble() * 12;
    final travel =
        (seconds * pace + rng.nextDouble() * length + i * length / count) %
        length;
    final along = forward ? travel : length - travel;
    final sample = samplePolyline(points, along);
    final laneShift = 2.6 + rng.nextDouble() * 1.4;
    final side =
        Offset(-sample.dir.dy, sample.dir.dx) *
        (forward ? laneShift : -laneShift);
    canvas.save();
    canvas.translate((sample.at + side).dx, (sample.at + side).dy);
    canvas.rotate(
      forward ? sample.dir.direction : sample.dir.direction + math.pi,
    );
    if (rng.nextDouble() < 0.08) {
      _paintWorldEmergency(canvas, WorldEra.fantasy, seconds, rng);
    } else {
      _drawCarriage(
        canvas,
        theme,
        rng.nextInt(theme.buildings.length),
        wagon: rng.nextDouble() < 0.35,
        horse: rng.nextInt(4),
      );
    }
    canvas.restore();
  }
}

void _wagonTrainOn(
  Canvas canvas,
  List<Offset> points,
  double seconds,
  MapTheme theme,
) {
  final length = polylineLength(points);
  if (length < 40) return;
  const speed = 16.0;
  final cycle = length * 2;
  final travel = (seconds * speed) % cycle;
  final forward = travel <= length;
  final head = forward ? travel : cycle - travel;
  for (var i = 0; i < 3; i++) {
    final along = (head - i * 16).clamp(0.0, length);
    final sample = samplePolyline(points, along);
    canvas.save();
    canvas.translate(sample.at.dx, sample.at.dy);
    canvas.rotate(sample.dir.direction + (forward ? 0 : math.pi));
    if (i == 0) {
      _drawHorse(
        canvas,
        coat: (points.first.dx.round() + points.first.dy.round()).abs(),
      );
    } else {
      _drawWagon(canvas, theme);
    }
    canvas.restore();
  }
}

void _drawCarriage(
  Canvas canvas,
  MapTheme theme,
  int colorIndex, {
  bool wagon = false,
  int horse = 0,
}) {
  _drawHorse(canvas, coat: horse);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(
        -11,
        wagon ? -3.8 : -3.2,
        wagon ? 10 : 8,
        wagon ? 7.4 : 6.4,
      ),
      const Radius.circular(1.4),
    ),
    Paint()..color = theme.buildings[colorIndex % theme.buildings.length],
  );
  if (wagon) {
    canvas.drawRect(
      const Rect.fromLTWH(-10, -4.6, 8, 1.4),
      Paint()..color = const Color(0xFF7A4A32),
    );
  }
  canvas.drawCircle(
    const Offset(-9.5, 3.4),
    1.6,
    Paint()..color = const Color(0xFF3A2A22),
  );
  canvas.drawCircle(
    const Offset(-4.2, 3.4),
    1.6,
    Paint()..color = const Color(0xFF3A2A22),
  );
}

void _drawHorse(Canvas canvas, {int coat = 0}) {
  const coats = [
    Color(0xFF8A5A32),
    Color(0xFF3A2A22),
    Color(0xFFC4A882),
    Color(0xFF6B3E24),
  ];
  canvas.drawOval(
    const Rect.fromLTWH(1, -2.2, 7, 4.4),
    Paint()..color = coats[coat % coats.length],
  );
  canvas.drawCircle(
    const Offset(8.2, -0.4),
    2.1,
    Paint()..color = const Color(0xFF6E4526),
  );
  canvas.drawLine(
    const Offset(2.2, 1.6),
    const Offset(2.2, 3.4),
    Paint()
      ..color = const Color(0xFF3A2A22)
      ..strokeWidth = 0.8,
  );
  canvas.drawLine(
    const Offset(6.4, 1.6),
    const Offset(6.4, 3.4),
    Paint()
      ..color = const Color(0xFF3A2A22)
      ..strokeWidth = 0.8,
  );
}

void _drawWagon(Canvas canvas, MapTheme theme) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(-7, -3.4, 12, 6.8),
      const Radius.circular(1.2),
    ),
    Paint()..color = theme.pad,
  );
  canvas.drawPath(
    Path()
      ..moveTo(-6, -3)
      ..lineTo(0, -6.2)
      ..lineTo(5, -3)
      ..close(),
    Paint()..color = const Color(0xFF7A4A32),
  );
  canvas.drawCircle(
    const Offset(-4, 3.6),
    1.5,
    Paint()..color = const Color(0xFF3A2A22),
  );
  canvas.drawCircle(
    const Offset(3, 3.6),
    1.5,
    Paint()..color = const Color(0xFF3A2A22),
  );
}

void _paintGalacticSpire(Canvas canvas, Offset at) {
  for (final tower in const [(-8.0, 22.0), (2.0, 30.0), (11.0, 18.0)]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: at + Offset(tower.$1, -tower.$2 / 2 + 6),
          width: 7,
          height: tower.$2,
        ),
        const Radius.circular(1.2),
      ),
      Paint()..color = const Color(0xFF6E8CA0),
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: at + Offset(tower.$1, -tower.$2 / 2 + 4),
        width: 4.4,
        height: 1.4,
      ),
      Paint()..color = const Color(0xFF4DE0F0),
    );
    canvas.drawLine(
      at + Offset(tower.$1, -tower.$2 + 6),
      at + Offset(tower.$1, -tower.$2 + 1),
      Paint()
        ..color = const Color(0xFFD7E6EE)
        ..strokeWidth = 0.9,
    );
    canvas.drawCircle(
      at + Offset(tower.$1, -tower.$2 + 1),
      1.8,
      Paint()
        ..color = tower.$1 == 2.0
            ? const Color(0xFFE24B8A)
            : const Color(0xFF4DE0F0),
    );
  }
}

void _paintSpaceport(Canvas canvas, Size mapSize, Offset at) {
  final side = at.dx < mapSize.width / 2 ? 1.0 : -1.0;
  final pad = at + Offset(side * 44, 22);
  canvas.drawOval(
    Rect.fromCenter(center: pad, width: 30, height: 14),
    Paint()..color = const Color(0xFF4A6578),
  );
  canvas.drawCircle(
    pad,
    9,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFF4DE0F0),
  );
  canvas.drawRect(
    Rect.fromCenter(center: pad + Offset(side * -10, -2), width: 3, height: 16),
    Paint()..color = const Color(0xFF6A8AA0),
  );
  canvas.drawRect(
    Rect.fromCenter(center: pad + Offset(side * -10, -8), width: 8, height: 2),
    Paint()..color = const Color(0xFFD7E6EE),
  );
}

void _paintDesertPalace(Canvas canvas, Offset at) {
  canvas.drawRect(
    Rect.fromCenter(center: at + const Offset(0, 3), width: 26, height: 12),
    Paint()..color = const Color(0xFFE2C48A),
  );
  canvas.drawRect(
    Rect.fromCenter(center: at + const Offset(0, -2), width: 26, height: 2),
    Paint()..color = const Color(0xFFC4843A),
  );
  canvas.drawCircle(
    at + const Offset(0, -6),
    8,
    Paint()..color = const Color(0xFFC4843A),
  );
  canvas.drawCircle(
    at + const Offset(0, -8),
    3.2,
    Paint()..color = const Color(0xFFE0A050),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: at + const Offset(0, 5), width: 5, height: 6),
      const Radius.circular(2.4),
    ),
    Paint()..color = const Color(0xFF6A4A28),
  );
  for (final x in const [-11.0, 11.0]) {
    canvas.drawRect(
      Rect.fromCenter(center: at + Offset(x, -2), width: 6, height: 14),
      Paint()..color = const Color(0xFFD7B57A),
    );
    canvas.drawCircle(
      at + Offset(x, -10),
      3.4,
      Paint()..color = const Color(0xFFC4843A),
    );
    canvas.drawLine(
      at + Offset(x, -8),
      at + Offset(x, -1),
      Paint()
        ..color = const Color(0xFF6A4A28)
        ..strokeWidth = 0.8,
    );
  }
}

void _paintOrnithopterPad(Canvas canvas, Size mapSize, Offset at) {
  final side = at.dx < mapSize.width / 2 ? 1.0 : -1.0;
  final pad = at + Offset(side * 44, 22);
  canvas.drawOval(
    Rect.fromCenter(center: pad, width: 26, height: 12),
    Paint()..color = const Color(0xFFC2A06A),
  );
  canvas.drawOval(
    Rect.fromCenter(center: pad, width: 12, height: 5),
    Paint()..color = const Color(0xFF8A6844),
  );
  canvas.drawLine(
    pad + const Offset(-10, 0),
    pad + const Offset(10, 0),
    Paint()
      ..color = const Color(0xFFE8D2A0)
      ..strokeWidth = 1.4,
  );
}

void _paintRelay(Canvas canvas, Offset at) {
  canvas.drawRect(
    Rect.fromCenter(center: at, width: 8, height: 10),
    Paint()..color = const Color(0xFF6E8CA0),
  );
  canvas.drawCircle(
    at + const Offset(0, -8),
    3,
    Paint()..color = const Color(0xFF4DE0F0),
  );
}

void _paintSpiceSilo(Canvas canvas, Offset at) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: at, width: 8, height: 12),
      const Radius.circular(3),
    ),
    Paint()..color = const Color(0xFFC4843A),
  );
}

void _paintDock(Canvas canvas, Offset at) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: at, width: 16, height: 8),
      const Radius.circular(3),
    ),
    Paint()..color = const Color(0xFFD7E6EE),
  );
  canvas.drawCircle(at, 2.4, Paint()..color = const Color(0xFF4DE0F0));
}

void _paintCaravanPost(Canvas canvas, Offset at) {
  canvas.drawRect(
    Rect.fromCenter(center: at, width: 14, height: 8),
    Paint()..color = const Color(0xFFE2C48A),
  );
  canvas.drawCircle(
    at + const Offset(0, -5),
    4,
    Paint()..color = const Color(0xFFC4843A),
  );
}

void _speedersOn(
  Canvas canvas,
  List<Offset> points,
  int lane,
  double seconds,
  int minute,
) {
  _eraCraftOn(
    canvas,
    points,
    lane,
    seconds,
    minute: minute,
    pace: 34,
    era: WorldEra.galactic,
    paint: (canvas, rng) {
      const colors = [
        Color(0xFFD7E6EE),
        Color(0xFF8AA4B6),
        Color(0xFF4DE0F0),
        Color(0xFFE24B8A),
        Color(0xFF6A8AA0),
      ];
      final long = rng.nextDouble() < 0.28;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(long ? -9 : -7, -2.4, long ? 18 : 14, long ? 5.4 : 4.8),
          const Radius.circular(2.4),
        ),
        Paint()..color = colors[rng.nextInt(colors.length)],
      );
      canvas.drawCircle(
        Offset(long ? 7 : 5, 0),
        1.5,
        Paint()..color = const Color(0xFF4DE0F0),
      );
    },
  );
}

void _skiffsOn(
  Canvas canvas,
  List<Offset> points,
  int lane,
  double seconds,
  int minute,
) {
  _eraCraftOn(
    canvas,
    points,
    lane,
    seconds,
    minute: minute,
    pace: 22,
    era: WorldEra.sandEmpire,
    paint: (canvas, rng) {
      const hulls = [
        Color(0xFFC4843A),
        Color(0xFF8A6844),
        Color(0xFFE0A050),
        Color(0xFFC45A32),
      ];
      final wide = rng.nextDouble() < 0.3;
      canvas.drawOval(
        Rect.fromLTWH(
          wide ? -9 : -7,
          wide ? -3.2 : -2.6,
          wide ? 18 : 14,
          wide ? 6.4 : 5.2,
        ),
        Paint()..color = hulls[rng.nextInt(hulls.length)],
      );
      canvas.drawRect(
        Rect.fromLTWH(-3, -1.4, wide ? 8 : 6, 2.8),
        Paint()..color = const Color(0xFFE2C48A),
      );
    },
  );
}

void _maglevOn(Canvas canvas, List<Offset> points, double seconds) {
  _eraTrainOn(
    canvas,
    points,
    seconds,
    paint: (canvas) {
      canvas.drawPath(
        Path()
          ..moveTo(-8.4, -2.8)
          ..lineTo(5.6, -2.8)
          ..quadraticBezierTo(9.4, -2.6, 10.2, 0)
          ..quadraticBezierTo(9.4, 2.6, 5.6, 2.8)
          ..lineTo(-8.4, 2.8)
          ..close(),
        Paint()..color = const Color(0xFFE8F4FA),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-6.2, -1.15, 11.4, 2.3),
          const Radius.circular(1.1),
        ),
        Paint()..color = const Color(0xFF4DE0F0),
      );
      canvas.drawCircle(
        const Offset(7.4, 0),
        1.15,
        Paint()..color = const Color(0xFFE24B8A),
      );
    },
  );
}

void _sandTrainOn(Canvas canvas, List<Offset> points, double seconds) {
  _eraTrainOn(
    canvas,
    points,
    seconds,
    paint: (canvas) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-7, -3.2, 14, 6.4),
          const Radius.circular(1.5),
        ),
        Paint()..color = const Color(0xFFC4843A),
      );
    },
  );
}

void _eraCraftOn(
  Canvas canvas,
  List<Offset> points,
  int lane,
  double seconds, {
  required double pace,
  required int minute,
  required void Function(Canvas canvas, Mulberry32 rng) paint,
  WorldEra era = WorldEra.modern,
}) {
  final length = polylineLength(points);
  if (length < 30) return;
  final rng = Mulberry32(childSeed(lane, 'traffic', 'era-craft'));
  final count = _spanTrafficCount(length, rng, minute);
  for (var i = 0; i < count; i++) {
    final forward = rng.nextBool();
    final travel =
        (seconds * (pace + rng.nextDouble() * 16) +
            rng.nextDouble() * length +
            i * length / count) %
        length;
    final along = forward ? travel : length - travel;
    final sample = samplePolyline(points, along);
    final laneShift = 2.6 + rng.nextDouble() * 1.4;
    final side =
        Offset(-sample.dir.dy, sample.dir.dx) *
        (forward ? laneShift : -laneShift);
    canvas.save();
    canvas.translate((sample.at + side).dx, (sample.at + side).dy);
    canvas.rotate(
      forward ? sample.dir.direction : sample.dir.direction + math.pi,
    );
    if (rng.nextDouble() < 0.08) {
      _paintWorldEmergency(canvas, era, seconds, rng);
    } else {
      paint(canvas, rng);
    }
    canvas.restore();
  }
}

void _eraTrainOn(
  Canvas canvas,
  List<Offset> points,
  double seconds, {
  required void Function(Canvas canvas) paint,
}) {
  final length = polylineLength(points);
  if (length < 40) return;
  const speed = 28.0;
  final cycle = length * 2;
  final travel = (seconds * speed) % cycle;
  final forward = travel <= length;
  final head = forward ? travel : cycle - travel;
  for (var i = 0; i < 3; i++) {
    final along = (head - i * 14).clamp(0.0, length);
    final sample = samplePolyline(points, along);
    canvas.save();
    canvas.translate(sample.at.dx, sample.at.dy);
    canvas.rotate(sample.dir.direction + (forward ? 0 : math.pi));
    paint(canvas);
    canvas.restore();
  }
}

void _paintEraShip(Canvas canvas, WorldEra era, MapTheme theme) {
  switch (era) {
    case WorldEra.fantasy:
    case WorldEra.sandEmpire:
      canvas.drawPath(
        Path()
          ..moveTo(-7, -2.4)
          ..lineTo(6, -2.4)
          ..lineTo(4, 2.4)
          ..lineTo(-5, 2.4)
          ..close(),
        Paint()
          ..color = era.isSandEmpire
              ? const Color(0xFFC4843A)
              : const Color(0xFF8A5A32),
      );
      canvas.drawLine(
        const Offset(0, 0),
        const Offset(0, -8),
        Paint()
          ..color = const Color(0xFF3A2A22)
          ..strokeWidth = 1.1,
      );
      canvas.drawPath(
        Path()
          ..moveTo(0, -1)
          ..lineTo(0, -7.4)
          ..lineTo(era.isSandEmpire ? 5.5 : 5, -1.4)
          ..close(),
        Paint()
          ..color = era.isSandEmpire
              ? const Color(0xFFE8D2A0)
              : const Color(0xFFE7CBA4),
      );
    case WorldEra.galactic:
      canvas.drawPath(
        Path()
          ..moveTo(-6.4, -2.4)
          ..lineTo(4.2, -2.4)
          ..quadraticBezierTo(7.2, -2.2, 7.6, 0)
          ..quadraticBezierTo(7.2, 2.2, 4.2, 2.4)
          ..lineTo(-6.4, 2.4)
          ..close(),
        Paint()..color = const Color(0xFFE8F4FA),
      );
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 6, height: 1.8),
        Paint()..color = const Color(0xFF4DE0F0),
      );
    case WorldEra.steampunk:
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 13, height: 5),
          const Radius.circular(1.2),
        ),
        Paint()..color = const Color(0xFF3A4148),
      );
      canvas.drawCircle(
        const Offset(-1, 3.2),
        2.1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = const Color(0xFF6B3E24),
      );
      canvas.drawRect(
        Rect.fromCenter(center: const Offset(1.5, -3.2), width: 1.8, height: 4),
        Paint()..color = const Color(0xFF4A5560),
      );
    case WorldEra.modern:
      canvas.drawPath(
        Path()
          ..moveTo(-7, -3)
          ..lineTo(6, -3)
          ..lineTo(4, 3)
          ..lineTo(-5, 3)
          ..close(),
        Paint()..color = theme.ink,
      );
      canvas.drawRect(
        Rect.fromCenter(center: const Offset(-1, 0), width: 5, height: 2),
        Paint()..color = theme.pad,
      );
  }
}

void _paintClockTower(Canvas canvas, Offset at) {
  canvas.drawRect(
    Rect.fromCenter(center: at + const Offset(0, 2), width: 10, height: 22),
    Paint()..color = const Color(0xFF8C4A3A),
  );
  canvas.drawRect(
    Rect.fromCenter(center: at + const Offset(0, -4), width: 11.2, height: 1.5),
    Paint()..color = const Color(0xFFC4A15A),
  );
  canvas.drawRect(
    Rect.fromCenter(center: at + const Offset(0, -12), width: 12, height: 8),
    Paint()..color = const Color(0xFF4A5560),
  );
  canvas.drawPath(
    Path()
      ..moveTo(at.dx - 7, at.dy - 16)
      ..lineTo(at.dx, at.dy - 22)
      ..lineTo(at.dx + 7, at.dy - 16)
      ..close(),
    Paint()..color = const Color(0xFF3E4A52),
  );
  canvas.drawCircle(
    at + const Offset(0, -12),
    2.6,
    Paint()..color = const Color(0xFFE8DCC4),
  );
  canvas.drawCircle(
    at + const Offset(0, -12),
    2.6,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = const Color(0xFFC4A15A),
  );
  canvas.drawCircle(
    at + const Offset(6.4, 4),
    2.4,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFFC4A15A),
  );
}

void _paintFantasyPlot(Canvas canvas, Offset at) {
  canvas.drawRect(
    Rect.fromCenter(
      center: at + const Offset(4.4, -6.2),
      width: 2.2,
      height: 6.4,
    ),
    Paint()..color = const Color(0xFF6A4A38),
  );
  canvas.drawCircle(
    at + const Offset(4.4, -9.6),
    1.5,
    Paint()..color = const Color(0x55D9D2C5),
  );
  canvas.drawLine(
    at + const Offset(-5.2, -1),
    at + const Offset(-5.2, 4),
    Paint()
      ..color = const Color(0xFF5A3A28)
      ..strokeWidth = 0.9,
  );
}

void _paintGalacticPlot(Canvas canvas, Offset at) {
  canvas.drawLine(
    at + const Offset(3.6, -4),
    at + const Offset(3.6, -9.4),
    Paint()
      ..color = const Color(0xFFD7E6EE)
      ..strokeWidth = 0.9,
  );
  canvas.drawCircle(
    at + const Offset(3.6, -9.6),
    1.5,
    Paint()..color = const Color(0xFF4DE0F0),
  );
  canvas.drawRect(
    Rect.fromCenter(center: at + const Offset(0, 0.4), width: 8, height: 1.2),
    Paint()..color = const Color(0xFF4DE0F0),
  );
}

void _paintSandPlot(Canvas canvas, Offset at) {
  canvas.drawRect(
    Rect.fromCenter(
      center: at + const Offset(4.6, -6.4),
      width: 2.6,
      height: 7,
    ),
    Paint()..color = const Color(0xFFD7B57A),
  );
  canvas.drawRect(
    Rect.fromCenter(
      center: at + const Offset(4.6, -10),
      width: 3.4,
      height: 1.4,
    ),
    Paint()..color = const Color(0xFF8A6844),
  );
  canvas.drawCircle(
    at + const Offset(0, -1.2),
    2.4,
    Paint()..color = const Color(0xFFC4843A),
  );
}

void _paintSteampunkStack(Canvas canvas, Offset at) {
  canvas.drawRect(
    Rect.fromCenter(
      center: at + const Offset(4.2, -6.5),
      width: 2.4,
      height: 7,
    ),
    Paint()..color = const Color(0xFF3A4148),
  );
  canvas.drawRect(
    Rect.fromCenter(
      center: at + const Offset(4.2, -10.2),
      width: 3.2,
      height: 1.4,
    ),
    Paint()..color = const Color(0xFFC4A15A),
  );
  canvas.drawCircle(
    at + const Offset(4.2, -12.2),
    1.7,
    Paint()..color = const Color(0x66D9D2C5),
  );
  canvas.drawLine(
    at + const Offset(-5, 1),
    at + const Offset(-5, -4),
    Paint()
      ..color = const Color(0xFFC4A15A)
      ..strokeWidth = 0.9,
  );
}

void _paintFactory(Canvas canvas, Offset at) {
  canvas.drawRect(
    Rect.fromCenter(center: at + const Offset(-2, 3), width: 18, height: 10),
    Paint()..color = const Color(0xFF8C4A3A),
  );
  canvas.drawRect(
    Rect.fromCenter(
      center: at + const Offset(-2, -2.4),
      width: 18,
      height: 1.6,
    ),
    Paint()..color = const Color(0xFFC4A15A),
  );
  for (final x in const [-6.0, 0.0, 6.0]) {
    canvas.drawRect(
      Rect.fromCenter(center: at + Offset(x, -6), width: 3.2, height: 10),
      Paint()..color = const Color(0xFF4A5560),
    );
    canvas.drawRect(
      Rect.fromCenter(center: at + Offset(x, -11.2), width: 4, height: 1.5),
      Paint()..color = const Color(0xFFC4A15A),
    );
    canvas.drawCircle(
      at + Offset(x, -13.4),
      2.2,
      Paint()..color = const Color(0x66D9D2C5),
    );
    canvas.drawCircle(
      at + Offset(x + 1.6, -15.4),
      1.5,
      Paint()..color = const Color(0x44D9D2C5),
    );
  }
  canvas.drawCircle(
    at + const Offset(8, 4),
    3.2,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFFC4A15A),
  );
}

void _paintAirshipDock(Canvas canvas, Size mapSize, Offset at) {
  final side = at.dx < mapSize.width / 2 ? 1.0 : -1.0;
  final pad = at + Offset(side * 44, 22);
  canvas.drawOval(
    Rect.fromCenter(center: pad, width: 28, height: 12),
    Paint()..color = const Color(0xFFC4B8A4),
  );
  canvas.drawRect(
    Rect.fromCenter(center: pad + const Offset(0, 2), width: 3.2, height: 12),
    Paint()..color = const Color(0xFF4A5560),
  );
  canvas.drawRect(
    Rect.fromCenter(center: pad + const Offset(0, -5), width: 12, height: 2),
    Paint()..color = const Color(0xFFC4A15A),
  );
}

void _paintSkyCraft(
  Canvas canvas,
  Size size,
  MapWorld world,
  double seconds,
  WorldEra era,
) {
  if (era.isFantasy || era.isSandEmpire) return;
  for (final place in world.locations) {
    if (place.background != 'city') continue;
    final at = Offset(place.dx * size.width, place.dy * size.height);
    final side = at.dx < size.width / 2 ? 1.0 : -1.0;
    final pad = at + Offset(side * 44, 22);
    final hop = _skyTour(
      elapsed: seconds + place.id * 1.7,
      pad: pad,
      map: size,
      cycle: era.isSteampunk ? 34 : 28,
      rocket: era.isGalactic,
      runwayStart: era.isModern ? pad + Offset(-side * 14, 0) : null,
      runwayEnd: era.isModern ? pad + Offset(side * 14, 0) : null,
    );
    canvas.save();
    canvas.translate(hop.pos.dx, hop.pos.dy - hop.lift * 0.35);
    canvas.rotate(hop.angle);
    if (era.isGalactic) {
      _paintWorldRocket(canvas, hop.lift);
    } else if (era.isSteampunk) {
      _paintWorldZeppelin(canvas);
    } else {
      _paintWorldPlane(canvas);
    }
    canvas.restore();
  }
}

({Offset pos, double angle, double lift}) _skyTour({
  required double elapsed,
  required Offset pad,
  required Size map,
  required double cycle,
  required bool rocket,
  Offset? runwayStart,
  Offset? runwayEnd,
}) {
  final t = (elapsed % cycle) / cycle;
  final inset = math.min(map.width, map.height) * 0.08;
  final loop = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          inset,
          inset,
          map.width - inset * 2,
          map.height - inset * 2,
        ),
        Radius.circular(inset * 1.4),
      ),
    );
  final metric = loop.computeMetrics().first;
  final len = metric.length;
  final join = runwayEnd ?? pad;
  var bestD = 0.0;
  var best = double.infinity;
  for (var d = 0.0; d < len; d += 12) {
    final point = metric.getTangentForOffset(d)!.position;
    final dist = (point - join).distance;
    if (dist < best) {
      best = dist;
      bestD = d;
    }
  }
  Offset atLoop(double u) {
    final d = (bestD + u * len) % len;
    return metric.getTangentForOffset(d)!.position;
  }

  double headingAt(double u) {
    final d = (bestD + u * len) % len;
    final tan = metric.getTangentForOffset(d)!;
    return math.atan2(tan.vector.dy, tan.vector.dx);
  }

  final cruise = rocket ? 18.0 : 12.0;
  final runway = runwayStart != null && runwayEnd != null;
  final park = runwayStart ?? pad;
  final roll = runwayEnd ?? pad;
  final runwayHeading = math.atan2(roll.dy - park.dy, roll.dx - park.dx);
  if (runway) {
    if (t < 0.06) {
      return (pos: park, angle: runwayHeading, lift: 0);
    }
    if (t < 0.16) {
      final u = (t - 0.06) / 0.10;
      return (
        pos: Offset.lerp(park, roll, u)!,
        angle: runwayHeading,
        lift: u > 0.72 ? (u - 0.72) / 0.28 * 6 : 0,
      );
    }
    if (t < 0.24) {
      final u = (t - 0.16) / 0.08;
      final dest = atLoop(0);
      return (
        pos: Offset.lerp(roll, dest, u)!,
        angle: math.atan2(dest.dy - roll.dy, dest.dx - roll.dx),
        lift: 6 + u * (cruise - 6),
      );
    }
    if (t < 0.74) {
      final u = (t - 0.24) / 0.50;
      return (pos: atLoop(u), angle: headingAt(u), lift: cruise);
    }
    if (t < 0.82) {
      final u = (t - 0.74) / 0.08;
      final from = atLoop(0);
      return (
        pos: Offset.lerp(from, roll, u)!,
        angle: math.atan2(roll.dy - from.dy, roll.dx - from.dx),
        lift: cruise * (1 - u) + 5 * u,
      );
    }
    if (t < 0.94) {
      final u = (t - 0.82) / 0.12;
      return (
        pos: Offset.lerp(roll, park, u)!,
        angle: math.atan2(park.dy - roll.dy, park.dx - roll.dx),
        lift: 5 * (1 - u),
      );
    }
    return (pos: park, angle: runwayHeading, lift: 0);
  }
  if (t < 0.08) {
    return (pos: pad, angle: 0, lift: 0);
  }
  if (t < 0.18) {
    final u = (t - 0.08) / 0.10;
    final dest = atLoop(0);
    final travel = math.atan2(dest.dy - pad.dy, dest.dx - pad.dx);
    return (
      pos: Offset.lerp(pad, dest, u)!,
      angle: rocket ? 0 : travel,
      lift: u * cruise,
    );
  }
  if (t < 0.78) {
    final u = (t - 0.18) / 0.60;
    final travel = headingAt(u);
    return (
      pos: atLoop(u),
      angle: rocket ? travel + math.pi / 2 : travel,
      lift: cruise,
    );
  }
  if (t < 0.92) {
    final u = (t - 0.78) / 0.14;
    final from = atLoop(0);
    final travel = math.atan2(pad.dy - from.dy, pad.dx - from.dx);
    return (
      pos: Offset.lerp(from, pad, u)!,
      angle: rocket ? math.pi : travel,
      lift: cruise * (1 - u),
    );
  }
  return (pos: pad, angle: 0, lift: 0);
}

void _paintWorldPlane(Canvas canvas) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 12, height: 3.4),
      const Radius.circular(1.6),
    ),
    Paint()..color = const Color(0xFFF7F7F5),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 3.4, height: 11),
      const Radius.circular(1.2),
    ),
    Paint()..color = const Color(0xFFF7F7F5),
  );
}

void _paintWorldRocket(Canvas canvas, double lift) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 3.6, height: 12),
      const Radius.circular(1.6),
    ),
    Paint()..color = const Color(0xFFE8F4FA),
  );
  canvas.drawPath(
    Path()
      ..moveTo(0, -8)
      ..lineTo(1.8, -4.6)
      ..lineTo(-1.8, -4.6)
      ..close(),
    Paint()..color = const Color(0xFF4DE0F0),
  );
  if (lift > 1) {
    canvas.drawPath(
      Path()
        ..moveTo(-1.3, 6)
        ..lineTo(0, 10)
        ..lineTo(1.3, 6)
        ..close(),
      Paint()..color = const Color(0xCC4DE0F0),
    );
  }
}

void _paintWorldZeppelin(Canvas canvas) {
  canvas.drawOval(
    Rect.fromCenter(center: Offset.zero, width: 16, height: 7),
    Paint()..color = const Color(0xFFC4A15A),
  );
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(0, 1.6), width: 6, height: 3),
    Paint()..color = const Color(0xFF8C4A3A),
  );
}

void _paintRailHall(Canvas canvas, Offset at) {
  canvas.drawRect(
    Rect.fromCenter(center: at, width: 16, height: 9),
    Paint()..color = const Color(0xFF8C4A3A),
  );
  canvas.drawPath(
    Path()
      ..moveTo(at.dx - 10, at.dy - 4)
      ..lineTo(at.dx, at.dy - 11)
      ..lineTo(at.dx + 10, at.dy - 4)
      ..close(),
    Paint()..color = const Color(0xFF4A5560),
  );
}

void _steamCarsOn(
  Canvas canvas,
  List<Offset> points,
  int lane,
  double seconds,
  int minute,
) {
  _eraCraftOn(
    canvas,
    points,
    lane,
    seconds,
    minute: minute,
    pace: 20,
    era: WorldEra.steampunk,
    paint: (canvas, rng) {
      const bodies = [
        Color(0xFF6B3E24),
        Color(0xFF8C4A3A),
        Color(0xFF4A5560),
        Color(0xFFC4A15A),
      ];
      final long = rng.nextDouble() < 0.3;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(long ? -9 : -7, -2.6, long ? 18 : 14, long ? 5.8 : 5.2),
          const Radius.circular(1.4),
        ),
        Paint()..color = bodies[rng.nextInt(bodies.length)],
      );
      canvas.drawCircle(
        const Offset(-4, 2.4),
        1.5,
        Paint()..color = const Color(0xFF2A241E),
      );
      canvas.drawCircle(
        const Offset(4, 2.4),
        1.5,
        Paint()..color = const Color(0xFF2A241E),
      );
      canvas.drawCircle(
        const Offset(5.2, -0.4),
        1.1,
        Paint()..color = const Color(0xFFC4A15A),
      );
    },
  );
}

void _steamTrainOn(Canvas canvas, List<Offset> points, double seconds) {
  _eraTrainOn(
    canvas,
    points,
    seconds,
    paint: (canvas) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-7, -3.2, 14, 6.4),
          const Radius.circular(1.4),
        ),
        Paint()..color = const Color(0xFF3A4148),
      );
      canvas.drawRect(
        const Rect.fromLTWH(-2, -5.2, 3.2, 3),
        Paint()..color = const Color(0xFF4A5560),
      );
      canvas.drawCircle(
        const Offset(-0.4, -6.2),
        1.6,
        Paint()..color = const Color(0x66D9D2C5),
      );
    },
  );
}

int _spanTrafficCount(double length, Mulberry32 rng, int minute) {
  final hour = minute / 60;
  final density = hour >= 6 && hour < 18 ? 1.0 : 0.35;
  if (length < 40) {
    return rng.nextDouble() < 0.45 * density ? 1 : 0;
  }
  if (rng.nextDouble() < 0.12) return 0;
  final base = (length / 110).clamp(1, 4).floor();
  return math.max(0, ((base + rng.nextInt(2)) * density).round());
}

void _paintWorldRoadVehicle(
  Canvas canvas,
  MapTheme theme,
  Mulberry32 rng,
  double kind,
) {
  const extras = [
    Color(0xFFE25B4C),
    Color(0xFFF0C84A),
    Color(0xFF3CB8C8),
    Color(0xFFF7F7F4),
    Color(0xFF6C8EBF),
    Color(0xFF2E3345),
  ];
  final color = rng.nextBool()
      ? extras[rng.nextInt(extras.length)]
      : theme.buildings[rng.nextInt(theme.buildings.length)];
  if (kind < 0.18) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(-1.4, 0), width: 11, height: 5.4),
        const Radius.circular(1.4),
      ),
      Paint()..color = color,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(5.2, 0), width: 4.2, height: 4.8),
        const Radius.circular(1.2),
      ),
      Paint()..color = Color.lerp(color, const Color(0xFF2C313A), 0.25)!,
    );
    return;
  }
  if (kind < 0.38) {
    canvas.drawCircle(
      const Offset(-2.4, 0),
      1.4,
      Paint()..color = const Color(0xFF2C313A),
    );
    canvas.drawCircle(
      const Offset(2.6, 0),
      1.4,
      Paint()..color = const Color(0xFF2C313A),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 7.2, height: 2.8),
        const Radius.circular(1.2),
      ),
      Paint()..color = color,
    );
    return;
  }
  final wide = kind > 0.82;
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset.zero,
        width: wide ? 11 : 9,
        height: wide ? 5.6 : 5,
      ),
      const Radius.circular(1.8),
    ),
    Paint()..color = color,
  );
}

void _paintWorldEmergency(
  Canvas canvas,
  WorldEra era,
  double seconds,
  Mulberry32 rng,
) {
  const modern = [Color(0xFFF7F7F5), Color(0xFF1E3A6E), Color(0xFFD23A32)];
  final body = switch (era) {
    WorldEra.fantasy => const Color(0xFF8A3A32),
    WorldEra.galactic => const Color(0xFFE8F4FA),
    WorldEra.sandEmpire => const Color(0xFFE2C48A),
    WorldEra.steampunk => const Color(0xFF8C4A3A),
    WorldEra.modern => modern[rng.nextInt(modern.length)],
  };
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 10, height: 5.2),
      const Radius.circular(1.6),
    ),
    Paint()..color = body,
  );
  final flash = (seconds * 8).floor().isEven;
  canvas.drawCircle(
    const Offset(1.2, -1.2),
    1.1,
    Paint()..color = flash ? const Color(0xFFFF3B3B) : const Color(0xFF3B7BFF),
  );
  canvas.drawCircle(
    const Offset(1.2, 1.2),
    1.1,
    Paint()..color = flash ? const Color(0xFF3B7BFF) : const Color(0xFFFF3B3B),
  );
}

void _drawText(Canvas canvas, String text, Offset center, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
  )..layout();
  painter.paint(canvas, center - Offset(painter.width / 2, painter.height / 2));
}
