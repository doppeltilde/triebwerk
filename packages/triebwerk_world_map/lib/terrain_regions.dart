import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:triebwerk_flora/triebwerk_flora.dart';

import 'biome.dart';
import 'flora_marks.dart';
import 'map_lab_data.dart';
import 'map_theme.dart';
import 'coast_mask.dart';
import 'world_theme.dart';
import 'stable_rng.dart';

enum TerrainRegionKind {
  jungle,
  sahara,
  middleEasternDesert,
  canyon,
  badlands,
  grassland,
  farmland,
  pasture,
  europeanWoodland,
  eastAsianForest,
  riceTerraces,
  wetlands,
  orchard,
}

class TerrainRegion {
  const TerrainRegion({
    required this.kind,
    required this.center,
    required this.width,
    required this.height,
    required this.angle,
    required this.seed,
  });

  final TerrainRegionKind kind;
  final Offset center;
  final double width;
  final double height;
  final double angle;
  final int seed;

  String get label => switch (kind) {
    TerrainRegionKind.jungle => 'JUNGLE',
    TerrainRegionKind.sahara => 'SAHARA',
    TerrainRegionKind.middleEasternDesert => 'ARABIAN WADI',
    TerrainRegionKind.canyon => 'GRAND CANYON',
    TerrainRegionKind.badlands => 'BADLANDS',
    TerrainRegionKind.grassland => 'GRASSLANDS',
    TerrainRegionKind.farmland => 'FARMLAND',
    TerrainRegionKind.pasture => 'PASTURE',
    TerrainRegionKind.europeanWoodland => 'WOODLAND',
    TerrainRegionKind.eastAsianForest => 'EAST ASIAN FOREST',
    TerrainRegionKind.riceTerraces => 'RICE TERRACES',
    TerrainRegionKind.wetlands => 'WETLANDS',
    TerrainRegionKind.orchard => 'ORCHARD',
  };

  String get placeName => switch (kind) {
    TerrainRegionKind.jungle => 'Jungle',
    TerrainRegionKind.sahara => 'Sahara',
    TerrainRegionKind.middleEasternDesert => 'Arabian Wadi',
    TerrainRegionKind.canyon => 'Grand Canyon',
    TerrainRegionKind.badlands => 'Badlands',
    TerrainRegionKind.grassland => 'Grasslands',
    TerrainRegionKind.farmland => 'Farmland',
    TerrainRegionKind.pasture => 'Pasture',
    TerrainRegionKind.europeanWoodland => 'Woodland',
    TerrainRegionKind.eastAsianForest => 'East Asian Forest',
    TerrainRegionKind.riceTerraces => 'Rice Terraces',
    TerrainRegionKind.wetlands => 'Wetlands',
    TerrainRegionKind.orchard => 'Orchard',
  };
}

const biomeBackgrounds = {
  'jungle',
  'sahara',
  'middleEasternDesert',
  'canyon',
  'badlands',
  'grassland',
  'farmland',
  'pasture',
  'europeanWoodland',
  'eastAsianForest',
  'riceTerraces',
  'wetlands',
  'orchard',
};

const wildernessBackgrounds = {
  ...biomeBackgrounds,
  'forest',
  'beach',
  'mountain',
  'hills',
  'swamp',
  'desert',
  'plains',
  'lake',
  'ruins',
};

bool isBiomeBackground(String? background) =>
    background != null && biomeBackgrounds.contains(background);

bool isWildernessBackground(String? background) =>
    background != null && wildernessBackgrounds.contains(background);

List<MapLocation> settlementLocations(MapWorld world) => [
  for (final place in world.locations)
    if (!isBiomeBackground(place.background)) place,
];

List<TerrainRegion> generateTerrainRegions(
  int worldSeed, {
  List<Offset> settlements = const [],
}) {
  final field = TerrainField(worldSeed);
  final coast = terrainCoast(worldSeed);
  final theme = worldThemeForSeed(worldSeed);
  final rng = Mulberry32(childSeed(worldSeed, 'world', 'terrain-region-sites'));
  final candidates = <({Offset at, BiomeSample sample})>[];
  for (var i = 0; i < 80; i++) {
    final depth = 0.24 + rng.nextDouble() * 0.58;
    final along = 0.12 + rng.nextDouble() * 0.76;
    final at = switch (coast) {
      1 => Offset(1 - depth, along),
      2 => Offset(along, depth),
      3 => Offset(along, 1 - depth),
      _ => Offset(depth, along),
    };
    if (!inWater(at, worldSeed)) {
      candidates.add((at: at, sample: field.sample(at.dx, at.dy)));
    }
  }
  if (candidates.isEmpty) {
    for (var x = 0.04; x <= 0.96; x += 0.03) {
      for (var y = 0.04; y <= 0.96; y += 0.03) {
        final at = Offset(x, y);
        if (!inWater(at, worldSeed)) {
          candidates.add((at: at, sample: field.sample(at.dx, at.dy)));
        }
      }
    }
  }
  if (candidates.isEmpty) {
    throw StateError(
      'No land sites available for terrain regions in seed $worldSeed',
    );
  }

  final selected = <TerrainRegion>[];
  final kinds = [
    for (final id in theme.terrainRegions)
      TerrainRegionKind.values.firstWhere((kind) => kind.name == id),
  ];
  for (final kind in kinds) {
    var best = candidates.first;
    var bestScore = double.negativeInfinity;
    for (final candidate in candidates) {
      var score = _regionSuitability(kind, candidate.sample);
      for (final other in selected) {
        final distance = (candidate.at - other.center).distance;
        if (distance < 0.28) score -= (0.28 - distance) * 1.8;
      }
      for (final settlement in settlements) {
        final distance = (candidate.at - settlement).distance;
        if (distance < 0.24) score -= (0.24 - distance) * 0.8;
      }
      if (score > bestScore) {
        best = candidate;
        bestScore = score;
      }
    }

    final regionRng = Mulberry32(
      childSeed(worldSeed, 'terrain-region', kind.name),
    );
    final (width, height) = switch (kind) {
      TerrainRegionKind.jungle => (0.32, 0.24),
      TerrainRegionKind.sahara => (0.36, 0.22),
      TerrainRegionKind.middleEasternDesert => (0.29, 0.24),
      TerrainRegionKind.canyon => (0.30, 0.27),
      TerrainRegionKind.badlands => (0.31, 0.25),
      TerrainRegionKind.grassland => (0.34, 0.23),
      TerrainRegionKind.farmland => (0.31, 0.22),
      TerrainRegionKind.pasture => (0.30, 0.22),
      TerrainRegionKind.europeanWoodland => (0.29, 0.25),
      TerrainRegionKind.eastAsianForest => (0.30, 0.26),
      TerrainRegionKind.riceTerraces => (0.30, 0.23),
      TerrainRegionKind.wetlands => (0.30, 0.25),
      TerrainRegionKind.orchard => (0.28, 0.21),
    };
    selected.add(
      TerrainRegion(
        kind: kind,
        center: best.at,
        width: width + regionRng.nextDouble() * 0.035,
        height: height + regionRng.nextDouble() * 0.035,
        angle: (regionRng.nextDouble() - 0.5) * 0.28,
        seed: childSeed(worldSeed, 'terrain-region-art', kind.name),
      ),
    );
  }
  return selected;
}

double _regionSuitability(TerrainRegionKind kind, BiomeSample sample) {
  final dry = 1 - sample.moisture;
  return switch (kind) {
    TerrainRegionKind.jungle =>
      sample.moisture * 0.72 +
          sample.temperature * 0.42 -
          sample.elevation * 0.1,
    TerrainRegionKind.sahara =>
      dry * 0.64 +
          sample.temperature * 0.8 -
          sample.elevation * 0.06 -
          math.max(0, 0.38 - sample.temperature),
    TerrainRegionKind.middleEasternDesert =>
      dry * 0.58 +
          sample.temperature * 0.78 +
          sample.elevation * 0.12 -
          math.max(0, 0.36 - sample.temperature),
    TerrainRegionKind.canyon =>
      sample.elevation * 0.76 + dry * 0.34 + (1 - sample.temperature) * 0.08,
    TerrainRegionKind.badlands =>
      sample.elevation * 0.62 + dry * 0.5 + sample.temperature * 0.18,
    TerrainRegionKind.grassland =>
      dry * 0.25 + sample.temperature * 0.22 + (1 - sample.elevation) * 0.2,
    TerrainRegionKind.farmland =>
      sample.moisture * 0.35 +
          sample.temperature * 0.28 +
          (1 - sample.elevation) * 0.34,
    TerrainRegionKind.pasture =>
      dry * 0.28 + sample.temperature * 0.18 + (1 - sample.elevation) * 0.3,
    TerrainRegionKind.europeanWoodland =>
      sample.moisture * 0.45 + (1 - (sample.temperature - 0.52).abs()) * 0.28,
    TerrainRegionKind.eastAsianForest =>
      sample.moisture * 0.52 + sample.temperature * 0.18,
    TerrainRegionKind.riceTerraces =>
      sample.moisture * 0.48 +
          sample.temperature * 0.2 +
          sample.elevation * 0.12,
    TerrainRegionKind.wetlands =>
      sample.moisture * 0.6 + (1 - sample.elevation) * 0.35,
    TerrainRegionKind.orchard =>
      sample.temperature * 0.3 +
          sample.moisture * 0.28 +
          (1 - sample.elevation) * 0.28,
  };
}

void paintTerrainRegions(
  Canvas canvas,
  Size size,
  List<TerrainRegion> regions,
  MapTheme theme,
) {
  canvas.save();
  canvas.clipRect(Offset.zero & size);
  for (final region in regions) {
    canvas.save();
    canvas.translate(
      region.center.dx * size.width,
      region.center.dy * size.height,
    );
    canvas.rotate(region.angle);
    final width = region.width * size.width;
    final height = region.height * size.height;
    final outline = _regionOutline(width, height, region.seed);
    canvas.drawPath(outline, Paint()..color = _regionBase(region.kind, theme));
    canvas.save();
    canvas.clipPath(outline);
    switch (region.kind) {
      case TerrainRegionKind.jungle:
        _paintJungleTexture(canvas, width, height, region.seed, theme);
      case TerrainRegionKind.sahara:
        _paintDunes(canvas, width, height, region.seed);
      case TerrainRegionKind.middleEasternDesert:
        _paintWadi(canvas, width, height, region.seed);
      case TerrainRegionKind.canyon:
        _paintCanyon(canvas, width, height, region.seed);
      case TerrainRegionKind.badlands:
        _paintBadlands(canvas, width, height, region.seed);
      case TerrainRegionKind.grassland || TerrainRegionKind.pasture:
        _paintGrassland(canvas, width, height, region.seed);
      case TerrainRegionKind.farmland:
        _paintFarmland(canvas, width, height, region.seed);
      case TerrainRegionKind.europeanWoodland ||
          TerrainRegionKind.eastAsianForest ||
          TerrainRegionKind.wetlands:
        _paintWoodland(canvas, width, height, region.seed, theme);
      case TerrainRegionKind.riceTerraces:
        _paintTerraces(canvas, width, height, region.seed);
      case TerrainRegionKind.orchard:
        _paintOrchard(canvas, width, height, region.seed);
    }
    canvas.restore();
    canvas.restore();
  }
  canvas.restore();
}

void paintTerrainRegionLabels(
  Canvas canvas,
  Size size,
  List<TerrainRegion> regions,
  MapTheme theme, {
  required double zoom,
}) {
  if (zoom < 0.85) return;
  for (final region in regions) {
    final label = region.label;
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontFamily: 'Fredoka',
          fontSize: 9,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
          color: theme.ink.withValues(alpha: 0.78),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final at = Offset(
      region.center.dx * size.width,
      region.center.dy * size.height + region.height * size.height * 0.34,
    );
    final rect = Rect.fromCenter(
      center: at,
      width: painter.width + 10,
      height: painter.height + 5,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(6)),
      Paint()..color = theme.labelFill.withValues(alpha: 0.82),
    );
    painter.paint(
      canvas,
      Offset(
        rect.center.dx - painter.width / 2,
        rect.center.dy - painter.height / 2,
      ),
    );
  }
}

Color _regionBase(TerrainRegionKind kind, MapTheme theme) => switch (kind) {
  TerrainRegionKind.jungle => Color.lerp(
    biomePalette(Biome.jungle).groundDark,
    theme.land,
    0.08,
  )!,
  TerrainRegionKind.sahara => const Color(0xFFE5C47C),
  TerrainRegionKind.middleEasternDesert => const Color(0xFFC9925E),
  TerrainRegionKind.canyon => const Color(0xFFC77A5D),
  TerrainRegionKind.badlands => const Color(0xFFB96850),
  TerrainRegionKind.grassland => const Color(0xFFBDB56D),
  TerrainRegionKind.farmland => const Color(0xFFC8AD6C),
  TerrainRegionKind.pasture => const Color(0xFF94A66A),
  TerrainRegionKind.europeanWoodland => const Color(0xFF547B59),
  TerrainRegionKind.eastAsianForest => const Color(0xFF477454),
  TerrainRegionKind.riceTerraces => const Color(0xFF70A56B),
  TerrainRegionKind.wetlands => const Color(0xFF72917B),
  TerrainRegionKind.orchard => const Color(0xFF91A65C),
};

Path _regionOutline(double width, double height, int seed) {
  final rng = Mulberry32(seed);
  final path = Path();
  const steps = 40;
  for (var i = 0; i <= steps; i++) {
    final angle = i / steps * math.pi * 2;
    final radius = 0.82 + rng.nextDouble() * 0.16;
    final at = Offset(
      math.cos(angle) * width * 0.5 * radius,
      math.sin(angle) * height * 0.5 * radius,
    );
    if (i == 0) {
      path.moveTo(at.dx, at.dy);
    } else {
      path.lineTo(at.dx, at.dy);
    }
  }
  return path..close();
}

void _paintGrassland(Canvas canvas, double width, double height, int seed) {
  final rng = Mulberry32(seed);
  const colors = FloraColors(
    bark: Color(0xFF6E7040),
    leaf: Color(0xFF7D874B),
    leafDark: Color(0xFF8E9860),
    bloom: Color(0xFFC4B060),
  );
  for (var i = 0; i < 48; i++) {
    final x = (rng.nextDouble() - 0.5) * width * 0.9;
    final y = (rng.nextDouble() - 0.5) * height * 0.9;
    paintFlora(
      canvas,
      Offset(x, y + 3),
      kind: FloraKind.grass,
      seed: seed + i * 13,
      height: 6 + rng.nextDouble() * 3,
      colors: colors,
      shadow: false,
    );
  }
}

void _paintFarmland(Canvas canvas, double width, double height, int seed) {
  final rng = Mulberry32(seed);
  for (var row = 0; row < 8; row++) {
    final y = -height * 0.42 + row * height * 0.12;
    final bend = (rng.nextDouble() - 0.5) * height * 0.12;
    final furrow = Path()
      ..moveTo(-width * 0.54, y)
      ..cubicTo(
        -width * 0.18,
        y + bend,
        width * 0.18,
        y - bend,
        width * 0.54,
        y,
      );
    canvas.drawPath(
      furrow,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = row.isEven
            ? const Color(0x886E7040)
            : const Color(0x887C633D),
    );
    for (var column = 0; column < 9; column++) {
      paintFlora(
        canvas,
        Offset(-width * 0.42 + column * width * 0.1, y + 2),
        kind: FloraKind.grass,
        seed: seed + row * 19 + column,
        height: 5,
        colors: const FloraColors(
          bark: Color(0xFF6E7040),
          leaf: Color(0xFF8A9A48),
          leafDark: Color(0xFF6E7A38),
          bloom: Color(0xFFC4B060),
        ),
        shadow: false,
      );
    }
  }
}

void _paintWoodland(
  Canvas canvas,
  double width,
  double height,
  int seed,
  MapTheme theme,
) {
  final rng = Mulberry32(seed);
  for (var i = 0; i < 46; i++) {
    final at = Offset(
      (rng.nextDouble() - 0.5) * width * 0.92,
      (rng.nextDouble() - 0.5) * height * 0.9,
    );
    paintMapFlora(
      canvas,
      at + const Offset(0, 4),
      kind: i.isEven ? FloraKind.broadleaf : FloraKind.pine,
      seed: seed + i * 19,
      height: 12 + rng.nextDouble() * 6,
      theme: theme,
      leaf: i.isEven ? theme.treeA : theme.treeB,
      shadow: false,
    );
  }
}

void _paintTerraces(Canvas canvas, double width, double height, int seed) {
  final rng = Mulberry32(seed);
  for (var row = 0; row < 7; row++) {
    final y = -height * 0.42 + row * height * 0.13;
    final inset = row * width * 0.018;
    final path = Path()
      ..moveTo(-width * 0.48 + inset, y)
      ..cubicTo(
        -width * 0.12,
        y - height * (0.03 + rng.nextDouble() * 0.02),
        width * 0.12,
        y + height * (0.03 + rng.nextDouble() * 0.02),
        width * 0.48 - inset,
        y,
      );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xAA4F8052),
    );
    for (var column = 0; column < 8; column++) {
      paintFlora(
        canvas,
        Offset(-width * 0.4 + column * width * 0.11, y + 2),
        kind: FloraKind.reed,
        seed: seed + row * 11 + column,
        height: 6,
        colors: const FloraColors(
          bark: Color(0xFF4F8052),
          leaf: Color(0xFF6A9A58),
          leafDark: Color(0xFF3E6A40),
          bloom: Color(0xFFC4B060),
        ),
        shadow: false,
      );
    }
  }
}

void _paintOrchard(Canvas canvas, double width, double height, int seed) {
  final rng = Mulberry32(seed);
  const colors = FloraColors(
    bark: Color(0xFF6A4A30),
    leaf: Color(0xFF5F8245),
    leafDark: Color(0xFF3E5A38),
    bloom: Color(0xFFD48848),
  );
  for (var row = 0; row < 4; row++) {
    for (var column = 0; column < 7; column++) {
      final at = Offset(
        -width * 0.38 + column * width * 0.12,
        -height * 0.32 + row * height * 0.2,
      );
      paintFlora(
        canvas,
        at + const Offset(0, 4),
        kind: FloraKind.broadleaf,
        seed: seed + row * 17 + column,
        height: 8 + rng.nextDouble() * 2,
        colors: colors,
        shadow: false,
      );
    }
  }
}

void _paintBadlands(Canvas canvas, double width, double height, int seed) {
  final rng = Mulberry32(seed);
  for (var i = 0; i < 7; i++) {
    final centerX = -width * 0.42 + i * width * 0.14;
    final mesaWidth = width * (0.08 + rng.nextDouble() * 0.05);
    final top = -height * (0.2 + rng.nextDouble() * 0.23);
    final path = Path()
      ..moveTo(centerX - mesaWidth, height * 0.48)
      ..lineTo(centerX - mesaWidth * 0.72, top + 5)
      ..lineTo(centerX - mesaWidth * 0.48, top)
      ..lineTo(centerX + mesaWidth * 0.48, top)
      ..lineTo(centerX + mesaWidth * 0.72, top + 5)
      ..lineTo(centerX + mesaWidth, height * 0.48)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = i.isEven ? const Color(0x99A34E40) : const Color(0x998C493C),
    );
  }
}

void _paintJungleTexture(
  Canvas canvas,
  double width,
  double height,
  int seed,
  MapTheme theme,
) {
  final rng = Mulberry32(seed);
  final greens = [
    for (final color in biomePalette(Biome.jungle).vegetation)
      Color.lerp(color, theme.snow, theme.winter ? 0.12 : 0)!,
  ];
  for (var i = 0; i < 56; i++) {
    final at = Offset(
      (rng.nextDouble() - 0.5) * width * 0.94,
      (rng.nextDouble() - 0.5) * height * 0.94,
    );
    paintFlora(
      canvas,
      at + const Offset(0, 5),
      kind: i.isEven ? FloraKind.fern : FloraKind.palm,
      seed: seed + i * 23,
      height: 13 + rng.nextDouble() * 7,
      colors: FloraColors(
        bark: const Color(0xFF3A4A32),
        leaf: greens[i % greens.length],
        leafDark: greens[(i + 1) % greens.length],
        bloom: const Color(0xFF48A968),
        snow: theme.snow,
        shadow: const Color(0x44202B24),
      ),
      winter: theme.winter,
      shadow: false,
    );
  }
}

void _paintDunes(Canvas canvas, double width, double height, int seed) {
  final rng = Mulberry32(seed);
  const colors = [
    Color(0x77B18443),
    Color(0x55926E3D),
    Color(0x66F1D99A),
    Color(0x668F6B3F),
  ];
  for (var row = 0; row < 9; row++) {
    final y = -height * 0.44 + row * height * 0.11;
    final drift = (rng.nextDouble() - 0.5) * height * 0.08;
    final path = Path()
      ..moveTo(-width * 0.56, y + drift)
      ..cubicTo(
        -width * 0.22,
        y - height * (0.12 + rng.nextDouble() * 0.06),
        width * 0.16,
        y + height * (0.12 + rng.nextDouble() * 0.06),
        width * 0.56,
        y + drift,
      );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 + rng.nextDouble() * 4
        ..strokeCap = StrokeCap.round
        ..color = colors[row % colors.length],
    );
  }
}

void _paintWadi(Canvas canvas, double width, double height, int seed) {
  final rng = Mulberry32(seed);
  for (var i = 0; i < 5; i++) {
    final centerX = -width * 0.42 + i * width * 0.2;
    final top = -height * (0.30 + rng.nextDouble() * 0.14);
    final plateau = width * (0.08 + rng.nextDouble() * 0.035);
    final path = Path()
      ..moveTo(centerX - plateau, height * 0.48)
      ..lineTo(centerX - plateau * 0.82, top + 5)
      ..lineTo(centerX - plateau * 0.55, top)
      ..lineTo(centerX + plateau * 0.55, top)
      ..lineTo(centerX + plateau * 0.82, top + 5)
      ..lineTo(centerX + plateau, height * 0.48)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = i.isEven ? const Color(0xFFB77C4E) : const Color(0xFFD6A36B),
    );
    canvas.drawLine(
      Offset(centerX - plateau * 0.55, top + 2),
      Offset(centerX + plateau * 0.55, top + 2),
      Paint()
        ..color = const Color(0x88F2D59B)
        ..strokeWidth = 1.5,
    );
  }

  final wadi = Path()
    ..moveTo(-width * 0.32, -height * 0.48)
    ..cubicTo(
      width * 0.15,
      -height * 0.22,
      -width * 0.25,
      -height * 0.02,
      width * 0.06,
      height * 0.14,
    )
    ..cubicTo(
      width * 0.32,
      height * 0.28,
      -width * 0.08,
      height * 0.4,
      width * 0.28,
      height * 0.52,
    );
  canvas.drawPath(
    wadi,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x88F0D8A4),
  );
  canvas.drawPath(
    wadi,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x996E7554),
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(width * 0.28, height * 0.17),
      width: 18,
      height: 8,
    ),
    Paint()..color = const Color(0xFF4A9A94),
  );
  for (var i = 0; i < 3; i++) {
    final x = width * 0.25 + i * 5.0;
    paintFlora(
      canvas,
      Offset(x, height * 0.18),
      kind: FloraKind.palm,
      seed: seed + i * 9,
      height: 12,
      colors: const FloraColors(
        bark: Color(0xFF6A4A30),
        leaf: Color(0xFF47784A),
        leafDark: Color(0xFF466C45),
        bloom: Color(0xFFC4B060),
      ),
      shadow: false,
    );
  }
}

void _paintCanyon(Canvas canvas, double width, double height, int seed) {
  final rng = Mulberry32(seed);
  final centerline = Path();
  var x = (rng.nextDouble() - 0.5) * width * 0.25;
  centerline.moveTo(x, -height * 0.56);
  for (var i = 0; i < 6; i++) {
    final nextX = (rng.nextDouble() - 0.5) * width * 0.42;
    final y = -height * 0.56 + (i + 1) * height * 0.19;
    centerline.cubicTo(
      x + (rng.nextDouble() - 0.5) * width * 0.3,
      y - height * 0.12,
      nextX + (rng.nextDouble() - 0.5) * width * 0.3,
      y - height * 0.04,
      nextX,
      y,
    );
    x = nextX;
  }
  const layers = [
    (0.44, Color(0xFFDA9A6E)),
    (0.32, Color(0xFFC87458)),
    (0.20, Color(0xFFA95549)),
    (0.09, Color(0xFF703F42)),
  ];
  for (final (fraction, color) in layers) {
    canvas.drawPath(
      centerline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * fraction
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }
  canvas.drawPath(
    centerline,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x99F0C48A),
  );
}
