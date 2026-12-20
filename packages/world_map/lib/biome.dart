import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'seeded_terrain.dart';
import 'stable_rng.dart';
import 'world_theme.dart';

enum Biome {
  temperate,
  jungle,
  desert,
  badlands,
  savanna,
  mountains,
  alpine,
  boreal,
  steppe,
  tundra,
  wetlands,
  tropicalCoast,
  mediterranean,
  volcanic,
}

class BiomePalette {
  const BiomePalette({
    required this.ground,
    required this.groundDark,
    required this.water,
    required this.shore,
    required this.vegetation,
  });

  final Color ground;
  final Color groundDark;
  final Color water;
  final Color shore;
  final List<Color> vegetation;
}

class BiomeSample {
  const BiomeSample({
    required this.primary,
    required this.secondary,
    required this.mix,
    required this.elevation,
    required this.moisture,
    required this.temperature,
  });

  final Biome primary;
  final Biome secondary;
  final double mix;
  final double elevation;
  final double moisture;
  final double temperature;

  BiomePalette get palette {
    final a = biomePalette(primary);
    if (mix < 0.18) return a;
    final b = biomePalette(secondary);
    return BiomePalette(
      ground: Color.lerp(a.ground, b.ground, mix)!,
      groundDark: Color.lerp(a.groundDark, b.groundDark, mix)!,
      water: Color.lerp(a.water, b.water, mix)!,
      shore: Color.lerp(a.shore, b.shore, mix)!,
      vegetation: mix < 0.5 ? a.vegetation : b.vegetation,
    );
  }
}

const biomeCount = 14;

BiomePalette biomePalette(Biome biome) {
  return switch (biome) {
    Biome.temperate => const BiomePalette(
      ground: Color(0xFFC9DBA8),
      groundDark: Color(0xFFA9C79A),
      water: Color(0xFF7EB8C9),
      shore: Color(0xFFE8D7B0),
      vegetation: [Color(0xFF6F9A62), Color(0xFF547A4C), Color(0xFF3F6848)],
    ),
    Biome.jungle => const BiomePalette(
      ground: Color(0xFF3F7A58),
      groundDark: Color(0xFF2F6248),
      water: Color(0xFF3E8F8A),
      shore: Color(0xFFD8C89A),
      vegetation: [Color(0xFF2F6B4A), Color(0xFF24583C), Color(0xFF1E4A40)],
    ),
    Biome.desert => const BiomePalette(
      ground: Color(0xFFE6C98A),
      groundDark: Color(0xFFD4B06A),
      water: Color(0xFF6AA8B0),
      shore: Color(0xFFF0DDB0),
      vegetation: [Color(0xFF7A8A4A), Color(0xFFC4A05A), Color(0xFF8A7040)],
    ),
    Biome.badlands => const BiomePalette(
      ground: Color(0xFFC47858),
      groundDark: Color(0xFFA85A42),
      water: Color(0xFF6A8A90),
      shore: Color(0xFFE0C4A0),
      vegetation: [Color(0xFF8A6A48), Color(0xFF6E5438), Color(0xFFA87850)],
    ),
    Biome.savanna => const BiomePalette(
      ground: Color(0xFFD2C878),
      groundDark: Color(0xFFB8B060),
      water: Color(0xFF6A9AAA),
      shore: Color(0xFFE8D8A8),
      vegetation: [Color(0xFF8A9A48), Color(0xFF6E7A38), Color(0xFFC4B060)],
    ),
    Biome.mountains => const BiomePalette(
      ground: Color(0xFFB7C0C8),
      groundDark: Color(0xFF8E9AA6),
      water: Color(0xFF6A90A8),
      shore: Color(0xFFD8D4CC),
      vegetation: [Color(0xFF4A6458), Color(0xFF3A5248), Color(0xFFD8E0E4)],
    ),
    Biome.alpine => const BiomePalette(
      ground: Color(0xFFB7D48A),
      groundDark: Color(0xFF8FBE72),
      water: Color(0xFF8EC4D8),
      shore: Color(0xFFE8F0F2),
      vegetation: [Color(0xFF4E7A48), Color(0xFF3A623C), Color(0xFFF4F7F8)],
    ),
    Biome.boreal => const BiomePalette(
      ground: Color(0xFFD5DDD0),
      groundDark: Color(0xFFB7C4B4),
      water: Color(0xFF7AA0B0),
      shore: Color(0xFFE4E8E0),
      vegetation: [Color(0xFF2F4A3C), Color(0xFF243C32), Color(0xFF1C3028)],
    ),
    Biome.steppe => const BiomePalette(
      ground: Color(0xFFD8D4A0),
      groundDark: Color(0xFFC4C088),
      water: Color(0xFF7AA8B0),
      shore: Color(0xFFE8E0C0),
      vegetation: [Color(0xFFB0B070), Color(0xFF8A9A58), Color(0xFFC8C890)],
    ),
    Biome.tundra => const BiomePalette(
      ground: Color(0xFFE4EEF2),
      groundDark: Color(0xFFC8D8E0),
      water: Color(0xFF9EC4D4),
      shore: Color(0xFFF4F8FA),
      vegetation: [Color(0xFF8AA0A0), Color(0xFF6A8888), Color(0xFFD0DCE0)],
    ),
    Biome.wetlands => const BiomePalette(
      ground: Color(0xFFB7C9A0),
      groundDark: Color(0xFF8EAA88),
      water: Color(0xFF6A9EAA),
      shore: Color(0xFFD8D0B0),
      vegetation: [Color(0xFF6A8A58), Color(0xFF4E7048), Color(0xFF8AAA70)],
    ),
    Biome.tropicalCoast => const BiomePalette(
      ground: Color(0xFFE8D8A8),
      groundDark: Color(0xFFD4C490),
      water: Color(0xFF5EC4C8),
      shore: Color(0xFFF4E6C4),
      vegetation: [Color(0xFF3E8A62), Color(0xFF2F6E50), Color(0xFFD8C070)],
    ),
    Biome.mediterranean => const BiomePalette(
      ground: Color(0xFFC8C48A),
      groundDark: Color(0xFFB0B070),
      water: Color(0xFF5A9AB0),
      shore: Color(0xFFE8DCC0),
      vegetation: [Color(0xFF6A7A48), Color(0xFF4E6238), Color(0xFF8A8A58)],
    ),
    Biome.volcanic => const BiomePalette(
      ground: Color(0xFF5A585C),
      groundDark: Color(0xFF3E3C42),
      water: Color(0xFF3A5A68),
      shore: Color(0xFF8A8078),
      vegetation: [Color(0xFF4A4840), Color(0xFFE07838), Color(0xFF6A5040)],
    ),
  };
}

String biomeLabel(Biome biome) {
  return switch (biome) {
    Biome.temperate => 'Temperate green',
    Biome.jungle => 'Jungle',
    Biome.desert => 'Desert',
    Biome.badlands => 'Red plains',
    Biome.savanna => 'Savanna',
    Biome.mountains => 'Mountains',
    Biome.alpine => 'Alpine',
    Biome.boreal => 'Boreal',
    Biome.steppe => 'Steppe',
    Biome.tundra => 'Tundra',
    Biome.wetlands => 'Wetlands',
    Biome.tropicalCoast => 'Tropical coast',
    Biome.mediterranean => 'Mediterranean',
    Biome.volcanic => 'Volcanic',
  };
}

class TerrainField {
  TerrainField(this.seed)
    : coast = terrainCoast(seed),
      theme = worldThemeForSeed(seed);

  final int seed;
  final int coast;
  final WorldTheme theme;

  double elevation(double x, double y) {
    final ridge = fbm(seed + 11, x * 3.2, y * 3.2);
    final inland = _inland(x, y);
    return (0.2 + ridge * 0.55 * theme.relief + inland * 0.25 * theme.relief)
        .clamp(0.0, 1.0);
  }

  double moisture(double x, double y) {
    return (theme.baseMoisture +
            (fbm(seed + 29, x * 2.6 + 4, y * 2.6) - 0.5) * 0.42)
        .clamp(0.0, 1.0);
  }

  double temperature(double x, double y) {
    final lat = 1 - (y - 0.5).abs() * 1.4;
    final cool = elevation(x, y) * 0.45;
    final local = (fbm(seed + 47, x * 2.1, y * 2.1) - 0.5) * 0.16;
    return (theme.baseTemperature + (lat - 0.7) * 0.3 + local - cool * 0.18)
        .clamp(0.0, 1.0);
  }

  BiomeSample sample(double x, double y) {
    final elev = elevation(x, y);
    final moist = moisture(x, y);
    final temp = temperature(x, y);
    final nearCoast = _inland(x, y) < 0.22;
    final ranked = _rank(elev, moist, temp, nearCoast);
    return BiomeSample(
      primary: ranked.first,
      secondary: ranked[1],
      mix: 0.35,
      elevation: elev,
      moisture: moist,
      temperature: temp,
    );
  }

  List<Biome> _rank(double elev, double moist, double temp, bool nearCoast) {
    final allowed = [
      for (final id in theme.biomeIds)
        Biome.values.firstWhere((biome) => biome.name == id),
    ];
    final scores = <Biome, double>{for (final biome in allowed) biome: 0};
    void add(Biome biome, double score) {
      if (scores.containsKey(biome)) {
        scores[biome] = scores[biome]! + score;
      }
    }

    add(Biome.temperate, 0.35 + (1 - (moist - 0.55).abs()) * 0.4);
    add(Biome.jungle, moist * temp * 1.1);
    add(Biome.desert, (1 - moist) * temp);
    add(Biome.badlands, (1 - moist) * (1 - (temp - 0.55).abs()));
    add(Biome.savanna, (1 - (moist - 0.35).abs()) * temp);
    add(Biome.mountains, elev * 1.2);
    add(Biome.alpine, elev * (1 - temp) * 1.3);
    add(Biome.boreal, (1 - temp) * moist);
    add(Biome.steppe, (1 - moist) * (1 - (temp - 0.45).abs()));
    add(Biome.tundra, (1 - temp) * 1.15);
    add(Biome.wetlands, moist * (1 - elev) * 0.9);
    add(Biome.tropicalCoast, nearCoast && temp > 0.55 ? 1.1 : 0.1);
    add(
      Biome.mediterranean,
      nearCoast && temp > 0.45 && moist < 0.5 ? 0.9 : 0.15,
    );
    add(Biome.volcanic, elev > 0.72 && temp > 0.5 ? 0.85 : 0.05);

    final ordered = allowed..sort((a, b) => scores[b]!.compareTo(scores[a]!));
    return ordered;
  }

  double _inland(double x, double y) {
    return switch (coast) {
      1 => 1 - x,
      2 => y,
      3 => 1 - y,
      _ => x,
    }.clamp(0.0, 1.0);
  }
}

class RiverPath {
  const RiverPath(this.points);

  final List<Offset> points;
}

List<RiverPath> generateRivers(int seed, {int count = 3}) {
  final field = TerrainField(seed);
  final rng = Mulberry32(childSeed(seed, 'world', 'rivers'));
  final rivers = <RiverPath>[];
  for (var i = 0; i < count; i++) {
    var x = 0.08 + rng.nextDouble() * 0.84;
    var y = 0.08 + rng.nextDouble() * 0.84;
    var best = field.elevation(x, y);
    for (var attempt = 0; attempt < 28; attempt++) {
      final nx = 0.06 + rng.nextDouble() * 0.88;
      final ny = 0.06 + rng.nextDouble() * 0.88;
      final elev = field.elevation(nx, ny);
      if (elev > best) {
        best = elev;
        x = nx;
        y = ny;
      }
    }
    final stepSize = 0.018 + rng.nextDouble() * 0.028;
    final wander = 0.008 + rng.nextDouble() * 0.02;
    final points = <Offset>[Offset(x, y)];
    for (var step = 0; step < 36; step++) {
      var bestDrop = field.elevation(x, y);
      var nx = x;
      var ny = y;
      final dirs = <Offset>[
        Offset(stepSize, 0),
        Offset(-stepSize, 0),
        Offset(0, stepSize),
        Offset(0, -stepSize),
        Offset(stepSize * 0.7, stepSize * 0.7),
        Offset(-stepSize * 0.7, stepSize * 0.7),
        Offset(stepSize * 0.7, -stepSize * 0.7),
        Offset(-stepSize * 0.7, -stepSize * 0.7),
      ];
      for (var i = dirs.length - 1; i > 0; i--) {
        final j = rng.nextInt(i + 1);
        final swap = dirs[i];
        dirs[i] = dirs[j];
        dirs[j] = swap;
      }
      for (final dir in dirs) {
        final tx = (x + dir.dx + (rng.nextDouble() - 0.5) * wander).clamp(
          0.04,
          0.96,
        );
        final ty = (y + dir.dy + (rng.nextDouble() - 0.5) * wander).clamp(
          0.04,
          0.96,
        );
        final elev = field.elevation(tx, ty);
        if (elev < bestDrop) {
          bestDrop = elev;
          nx = tx;
          ny = ty;
        }
      }
      if ((nx - x).abs() < 0.001 && (ny - y).abs() < 0.001) break;
      x = nx;
      y = ny;
      points.add(Offset(x, y));
      if (field._inland(x, y) < 0.12) break;
    }
    if (points.length > 3) rivers.add(RiverPath(points));
  }
  return rivers;
}

List<Offset> generateLakes(int seed, {int count = 3}) {
  final field = TerrainField(seed);
  final rng = Mulberry32(childSeed(seed, 'world', 'lakes'));
  final lakes = <Offset>[];
  for (var attempt = 0; attempt < 40 && lakes.length < count; attempt++) {
    final x = 0.16 + rng.nextDouble() * 0.68;
    final y = 0.16 + rng.nextDouble() * 0.68;
    if (field._inland(x, y) < 0.2) continue;
    if (field.elevation(x, y) > 0.55) continue;
    if (field.moisture(x, y) < 0.45) continue;
    lakes.add(Offset(x, y));
  }
  return lakes;
}

double biomeDistance(Offset a, Offset b) {
  final dx = a.dx - b.dx;
  final dy = a.dy - b.dy;
  return math.sqrt(dx * dx + dy * dy);
}
