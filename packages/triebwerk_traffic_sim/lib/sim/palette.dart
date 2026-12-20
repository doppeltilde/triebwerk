/// Flat colors for one scene. Each theme stays within seven colors.
class Palette {
  const Palette({
    required this.name,
    required this.land,
    required this.patch,
    required this.water,
    required this.road,
    required this.curb,
    required this.ink,
    required this.accent,
    required this.buildings,
  });

  final String name;
  final int land;
  final int patch;
  final int water;
  final int road;
  final int curb;
  final int ink;
  final int accent;
  final List<int> buildings;

  int building(int colorId) => buildings[colorId % buildings.length];

  static const mustard = Palette(
    name: 'mustard',
    land: 0xFFE2B84A,
    patch: 0xFFD0A43A,
    water: 0xFF2F8F8A,
    road: 0xFF3A3D4D,
    curb: 0xFF55586A,
    ink: 0xFF2A2C36,
    accent: 0xFFF2D27A,
    buildings: [0xFFE07A6A, 0xFFF0C35A, 0xFF3E8F8A],
  );

  static const aqua = Palette(
    name: 'aqua',
    land: 0xFF7EC8C3,
    patch: 0xFF6BB5B0,
    water: 0xFF4AA8C8,
    road: 0xFFF7F7F4,
    curb: 0xFFE4E4DE,
    ink: 0xFF243038,
    accent: 0xFFE25B4C,
    buildings: [0xFFE25B4C, 0xFFF0C84A, 0xFF3CB8C8],
  );

  static const cream = Palette(
    name: 'cream',
    land: 0xFFF3E6D0,
    patch: 0xFFE7D3B4,
    water: 0xFFB9D7EA,
    road: 0xFFD9D3C7,
    curb: 0xFFC8C0B2,
    ink: 0xFF3A342C,
    accent: 0xFFE2B84A,
    buildings: [0xFFE2B84A, 0xFFD98B6A, 0xFF7AA0B8],
  );

  static const coral = Palette(
    name: 'coral',
    land: 0xFFE98978,
    patch: 0xFFD97868,
    water: 0xFFB7D7EA,
    road: 0xFF3A3D4D,
    curb: 0xFF55586A,
    ink: 0xFF2C2430,
    accent: 0xFFF2C6B8,
    buildings: [0xFFF2C6B8, 0xFFF0C84A, 0xFF6AA8C8],
  );

  static const sage = Palette(
    name: 'sage',
    land: 0xFFC5D7B0,
    patch: 0xFFB3C89C,
    water: 0xFF3CB8B0,
    road: 0xFFF4F0E6,
    curb: 0xFFE4DDD0,
    ink: 0xFF2C342C,
    accent: 0xFFE07A6A,
    buildings: [0xFFE07A6A, 0xFFF0C84A, 0xFF4AA0B8],
  );

  static const night = Palette(
    name: 'night',
    land: 0xFF1C2433,
    patch: 0xFF243044,
    water: 0xFF1A3348,
    road: 0xFF3A4254,
    curb: 0xFF4C566C,
    ink: 0xFFD5D8E0,
    accent: 0xFFE0A060,
    buildings: [0xFFC46A78, 0xFFD0A060, 0xFF4A88A0],
  );

  static const all = [mustard, aqua, cream, coral, sage, night];

  static Palette named(String name) {
    for (final palette in all) {
      if (palette.name == name) return palette;
    }
    return sage;
  }
}
