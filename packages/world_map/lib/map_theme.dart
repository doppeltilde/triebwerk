import 'package:material_ui/material_ui.dart';

import 'biome.dart';

/// Toy-atlas tokens: biome ground, culture roofs, season and time overlays.
class MapTheme {
  const MapTheme({
    required this.land,
    required this.landDark,
    required this.landHill,
    required this.water,
    required this.waterGrid,
    required this.shore,
    required this.road,
    required this.roadCasing,
    required this.roadEdge,
    required this.shadow,
    required this.highway,
    required this.highwayGlow,
    required this.rail,
    required this.railTie,
    required this.ink,
    required this.muted,
    required this.labelFill,
    required this.treeA,
    required this.treeB,
    required this.treeC,
    required this.snow,
    required this.pad,
    required this.island,
    required this.plaza,
    required this.night,
    required this.winter,
    required this.buildings,
  });

  final Color land;
  final Color landDark;
  final Color landHill;
  final Color water;
  final Color waterGrid;
  final Color shore;
  final Color road;
  final Color roadCasing;
  final Color roadEdge;
  final Color shadow;
  final Color highway;
  final Color highwayGlow;
  final Color rail;
  final Color railTie;
  final Color ink;
  final Color muted;
  final Color labelFill;
  final Color treeA;
  final Color treeB;
  final Color treeC;
  final Color snow;
  final Color pad;
  final Color island;
  final Color plaza;
  final bool night;
  final bool winter;
  final List<Color> buildings;

  static const pastelBuildings = <Color>[
    Color(0xFFE8A090),
    Color(0xFFE8C080),
    Color(0xFFD8E0A0),
    Color(0xFFA8D0C0),
    Color(0xFFA0C4E0),
    Color(0xFFC8B0D8),
    Color(0xFFE8B8C8),
    Color(0xFFD0C8B8),
    Color(0xFFF0E6D4),
  ];

  static MapTheme resolve({
    int minute = 12 * 60,
    String season = 'Summer',
    String weather = 'Clear',
    Biome? biome,
  }) {
    final hour = minute / 60;
    final night = hour < 6 || hour >= 18;
    final base = night
        ? MapTheme.nightTheme
        : season == 'Winter'
        ? (weather == 'Cloud' || weather == 'Fog'
              ? MapTheme.winterCloud
              : MapTheme.winterDay)
        : season == 'Autumn'
        ? MapTheme.autumn
        : season == 'Spring'
        ? MapTheme.spring
        : MapTheme.summer;
    if (biome == null || night) return base;
    final palette = biomePalette(biome);
    return base.copyWith(
      land: Color.lerp(base.land, palette.ground, 0.72),
      landDark: Color.lerp(base.landDark, palette.groundDark, 0.72),
      water: Color.lerp(base.water, palette.water, 0.55),
      shore: Color.lerp(base.shore, palette.shore, 0.55),
      treeA: palette.vegetation[0],
      treeB: palette.vegetation[1],
      treeC: palette.vegetation[2],
    );
  }

  MapTheme copyWith({
    Color? land,
    Color? landDark,
    Color? water,
    Color? shore,
    Color? treeA,
    Color? treeB,
    Color? treeC,
  }) {
    return MapTheme(
      land: land ?? this.land,
      landDark: landDark ?? this.landDark,
      landHill: landHill,
      water: water ?? this.water,
      waterGrid: waterGrid,
      shore: shore ?? this.shore,
      road: road,
      roadCasing: roadCasing,
      roadEdge: roadEdge,
      shadow: shadow,
      highway: highway,
      highwayGlow: highwayGlow,
      rail: rail,
      railTie: railTie,
      ink: ink,
      muted: muted,
      labelFill: labelFill,
      treeA: treeA ?? this.treeA,
      treeB: treeB ?? this.treeB,
      treeC: treeC ?? this.treeC,
      snow: snow,
      pad: pad,
      island: island,
      plaza: plaza,
      night: night,
      winter: winter,
      buildings: buildings,
    );
  }

  static const summer = MapTheme(
    land: Color(0xFFC9DBA8),
    landDark: Color(0xFFB7CFA0),
    landHill: Color(0xFFA9C79A),
    water: Color(0xFF7EB8C9),
    waterGrid: Color(0x227EB8C9),
    shore: Color(0xFFE8D7B0),
    road: Color(0xFFE8DCC4),
    roadCasing: Color(0xFFD4C4A8),
    roadEdge: Color(0xFFE8A090),
    shadow: Color(0x222E3345),
    highway: Color(0xFFF0E4CC),
    highwayGlow: Color(0x22E8A090),
    rail: Color(0xFF8A8074),
    railTie: Color(0xFFB0A494),
    ink: Color(0xFF2E3345),
    muted: Color(0xFF5C6478),
    labelFill: Color(0xE6F4F1E8),
    treeA: Color(0xFF6F9A62),
    treeB: Color(0xFF547A4C),
    treeC: Color(0xFF3F6848),
    snow: Color(0xFFF7F4EE),
    pad: Color(0xFFEFE6D4),
    island: Color(0xFFD8E0C8),
    plaza: Color(0xFFD8D0C0),
    night: false,
    winter: false,
    buildings: pastelBuildings,
  );

  static const spring = MapTheme(
    land: Color(0xFFD0E0B0),
    landDark: Color(0xFFBDD4A4),
    landHill: Color(0xFFA8C890),
    water: Color(0xFF7EB8C9),
    waterGrid: Color(0x227EB8C9),
    shore: Color(0xFFE8D7B0),
    road: Color(0xFFE8DCC4),
    roadCasing: Color(0xFFD4C4A8),
    roadEdge: Color(0xFFE8A090),
    shadow: Color(0x222E3345),
    highway: Color(0xFFF0E4CC),
    highwayGlow: Color(0x22E8A090),
    rail: Color(0xFF8A8074),
    railTie: Color(0xFFB0A494),
    ink: Color(0xFF2E3345),
    muted: Color(0xFF5C6478),
    labelFill: Color(0xE6F4F1E8),
    treeA: Color(0xFF7AAA68),
    treeB: Color(0xFF5E8A54),
    treeC: Color(0xFF4A7450),
    snow: Color(0xFFF7F4EE),
    pad: Color(0xFFEFE6D4),
    island: Color(0xFFD8E0C8),
    plaza: Color(0xFFD8D0C0),
    night: false,
    winter: false,
    buildings: pastelBuildings,
  );

  static const autumn = MapTheme(
    land: Color(0xFFD8C890),
    landDark: Color(0xFFC8B478),
    landHill: Color(0xFFC4A468),
    water: Color(0xFF6A9AAA),
    waterGrid: Color(0x226A9AAA),
    shore: Color(0xFFE8D0A8),
    road: Color(0xFFE4D4B8),
    roadCasing: Color(0xFFD0C0A0),
    roadEdge: Color(0xFFD48868),
    shadow: Color(0x222E3345),
    highway: Color(0xFFEEDCC0),
    highwayGlow: Color(0x22D48868),
    rail: Color(0xFF8A8074),
    railTie: Color(0xFFB0A494),
    ink: Color(0xFF2E3345),
    muted: Color(0xFF5C6478),
    labelFill: Color(0xE6F4F1E8),
    treeA: Color(0xFFD48848),
    treeB: Color(0xFFC07038),
    treeC: Color(0xFFA05830),
    snow: Color(0xFFF7F4EE),
    pad: Color(0xFFEFE0C4),
    island: Color(0xFFD8C8A0),
    plaza: Color(0xFFD8C8B0),
    night: false,
    winter: false,
    buildings: pastelBuildings,
  );

  static const winterDay = MapTheme(
    land: Color(0xFFD8E0D4),
    landDark: Color(0xFFC8D4C8),
    landHill: Color(0xFFB8C4BC),
    water: Color(0xFF8AB0C0),
    waterGrid: Color(0x228AB0C0),
    shore: Color(0xFFE8E0D4),
    road: Color(0xFFE4DCD0),
    roadCasing: Color(0xFFD0C8BC),
    roadEdge: Color(0xFFC8A090),
    shadow: Color(0x222E3345),
    highway: Color(0xFFECE6DC),
    highwayGlow: Color(0x22C8A090),
    rail: Color(0xFF8A8074),
    railTie: Color(0xFFB0A494),
    ink: Color(0xFF2E3345),
    muted: Color(0xFF5C6478),
    labelFill: Color(0xE6F4F1E8),
    treeA: Color(0xFF6A8070),
    treeB: Color(0xFF547064),
    treeC: Color(0xFF3E5850),
    snow: Color(0xFFF7F4EE),
    pad: Color(0xFFE8E4DC),
    island: Color(0xFFD0D8D0),
    plaza: Color(0xFFD4D0C8),
    night: false,
    winter: true,
    buildings: pastelBuildings,
  );

  static const winterCloud = MapTheme(
    land: Color(0xFFD0D8D0),
    landDark: Color(0xFFC0CCC4),
    landHill: Color(0xFFB0BCB4),
    water: Color(0xFF7EA4B4),
    waterGrid: Color(0x227EA4B4),
    shore: Color(0xFFE0D8CC),
    road: Color(0xFFDCD4C8),
    roadCasing: Color(0xFFC8C0B4),
    roadEdge: Color(0xFFC09888),
    shadow: Color(0x222E3345),
    highway: Color(0xFFE6E0D6),
    highwayGlow: Color(0x22C09888),
    rail: Color(0xFF8A8074),
    railTie: Color(0xFFB0A494),
    ink: Color(0xFF2E3345),
    muted: Color(0xFF5C6478),
    labelFill: Color(0xE6F4F1E8),
    treeA: Color(0xFF62786C),
    treeB: Color(0xFF4E6860),
    treeC: Color(0xFF3A5450),
    snow: Color(0xFFF4F2EC),
    pad: Color(0xFFE4E0D8),
    island: Color(0xFFCCD4CC),
    plaza: Color(0xFFD0CCC4),
    night: false,
    winter: true,
    buildings: pastelBuildings,
  );

  static const nightTheme = MapTheme(
    land: Color(0xFF2A3144),
    landDark: Color(0xFF242A3A),
    landHill: Color(0xFF32384C),
    water: Color(0xFF243848),
    waterGrid: Color(0x22243848),
    shore: Color(0xFF3A3A40),
    road: Color(0xFF4A5060),
    roadCasing: Color(0xFF3A4050),
    roadEdge: Color(0xFFC48878),
    shadow: Color(0x3310141C),
    highway: Color(0xFF5A6070),
    highwayGlow: Color(0x22C48878),
    rail: Color(0xFF8A8490),
    railTie: Color(0xFF6A6470),
    ink: Color(0xFFE8E4DC),
    muted: Color(0xFFB0B4C0),
    labelFill: Color(0xCC2A3144),
    treeA: Color(0xFF2A3C38),
    treeB: Color(0xFF243430),
    treeC: Color(0xFF1E2C2A),
    snow: Color(0xFFD0D4DC),
    pad: Color(0xFF3A4050),
    island: Color(0xFF343C4C),
    plaza: Color(0xFF3E4454),
    night: true,
    winter: false,
    buildings: pastelBuildings,
  );

  Color buildingFor(int id) => buildings[id.abs() % buildings.length];

  Color buildingSide(Color top) {
    return Color.lerp(top, const Color(0xFF2E3345), night ? 0.28 : 0.18)!;
  }
}
