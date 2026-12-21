import 'part_colors.dart';

enum SheetAge { child, teen, young, adult, older, senior }

enum SheetHair { long, bob, crop, sideSwept, buzz, balding }

enum SheetMood { neutral, happy, sad, angry, surprised, tired }

enum SheetBeard { none, stubble, mustache, goatee, short, full }

/// Clothes drawn over the body.
/// Dresses, gowns, and the ao dai are for women. The painter
/// swaps those for a tunic when the body is male.
enum SheetClothes {
  dress,
  gown,
  tunic,
  smock,
  shirt,
  jacket,
  uniform,
  robe,
  kimono,
  dashiki,
  aoDai,
  poncho,
}

/// Headwear, drawn after the hair so it sits on the head.
enum SheetHat {
  none,
  cap,
  hood,
  coif,
  turban,
  futou,
  kasa,
  conical,
  fedora,
  wrap,
  chullo,
}

/// One cast member. The body scales about the soles. The head keeps its own scale.
class SheetLook {
  const SheetLook({
    required this.name,
    required this.age,
    required this.hair,
    required this.colors,
    required this.bodyX,
    required this.bodyY,
    required this.headScale,
    this.male = false,
    this.mood = SheetMood.neutral,
    this.beard = SheetBeard.none,
    this.pinnedEye,
    this.showBangsShadow = true,
    this.showForeheadGloss = true,
    this.showAgeLines = true,
    this.hairClip = false,
    this.clothes = SheetClothes.tunic,
    this.hat = SheetHat.none,
  });

  final double? pinnedEye;

  final String name;
  final SheetAge age;
  final SheetHair hair;
  final PartColors colors;
  final double bodyX;
  final double bodyY;
  final double headScale;
  final bool male;
  final SheetMood mood;
  final SheetBeard beard;
  final bool showBangsShadow;
  final bool showForeheadGloss;
  final bool showAgeLines;
  final bool hairClip;
  final SheetClothes clothes;
  final SheetHat hat;

  /// 0 is a child. Age lines draw only above 0.6, so young and adult stay clear.
  double get ageValue => switch (age) {
    SheetAge.child => 0.1,
    SheetAge.teen => 0.3,
    SheetAge.young => 0.5,
    SheetAge.adult => 0.6,
    SheetAge.older => 0.8,
    SheetAge.senior => 1.0,
  };

  static const lineup = <SheetLook>[
    SheetLook(
      name: 'Long',
      age: SheetAge.young,
      hair: SheetHair.long,
      colors: PartColors(skin: 0xE7B48A, hair: 0x8C4A32, iris: 0x3C7FBF),
      bodyX: 1,
      bodyY: 1,
      headScale: 0.5,
      clothes: SheetClothes.tunic,
    ),
    SheetLook(
      name: 'Bob',
      age: SheetAge.young,
      hair: SheetHair.bob,
      colors: PartColors(skin: 0xF3C7A4, hair: 0x3B2416, iris: 0x6B8F71),
      bodyX: 1,
      bodyY: 1,
      headScale: 0.5,
      clothes: SheetClothes.tunic,
    ),
    SheetLook(
      name: 'Crop',
      age: SheetAge.young,
      hair: SheetHair.crop,
      colors: PartColors(skin: 0xC68658, hair: 0x1A1A1A, iris: 0x6B4226),
      bodyX: 1,
      bodyY: 1,
      headScale: 0.5,
      male: true,
      clothes: SheetClothes.tunic,
    ),
    SheetLook(
      name: 'Beard',
      age: SheetAge.adult,
      hair: SheetHair.crop,
      colors: PartColors(skin: 0x8D5524, hair: 0x3B2416, iris: 0x3C7FBF),
      bodyX: 1,
      bodyY: 1,
      headScale: 0.5,
      male: true,
      beard: SheetBeard.full,
      clothes: SheetClothes.tunic,
    ),
  ];

  static const gallery = <SheetLook>[
    SheetLook(
      name: 'Child',
      age: SheetAge.child,
      hair: SheetHair.bob,
      colors: PartColors(skin: 0xF3C7A4, hair: 0xC4A574, iris: 0x6B8F71),
      bodyX: 0.84,
      bodyY: 0.58,
      headScale: 0.72,
    ),
    SheetLook(
      name: 'Teen',
      age: SheetAge.teen,
      hair: SheetHair.long,
      colors: PartColors(skin: 0xE7B48A, hair: 0x1A1A1A, iris: 0x3C7FBF),
      bodyX: 0.94,
      bodyY: 0.82,
      headScale: 0.60,
    ),
    SheetLook(
      name: 'Young',
      age: SheetAge.young,
      hair: SheetHair.long,
      colors: PartColors(skin: 0xE7B48A, hair: 0x8C4A32, iris: 0x3C7FBF),
      bodyX: 0.96,
      bodyY: 1,
      headScale: 0.53,
    ),
    SheetLook(
      name: 'Adult',
      age: SheetAge.adult,
      hair: SheetHair.long,
      colors: PartColors(skin: 0xC68658, hair: 0x6B3A28, iris: 0x8B7355),
      bodyX: 1,
      bodyY: 1,
      headScale: 0.53,
    ),
    SheetLook(
      name: 'Older',
      age: SheetAge.older,
      hair: SheetHair.long,
      colors: PartColors(skin: 0xC68658, hair: 0x8A847C, iris: 0x6B8F71),
      bodyX: 1.04,
      bodyY: 0.96,
      headScale: 0.54,
    ),
    SheetLook(
      name: 'Senior',
      age: SheetAge.senior,
      hair: SheetHair.bob,
      colors: PartColors(skin: 0xE7B48A, hair: 0xE4E0DA, iris: 0x8B7355),
      bodyX: 0.98,
      bodyY: 0.88,
      headScale: 0.55,
    ),
    SheetLook(
      name: 'Boy',
      age: SheetAge.child,
      hair: SheetHair.bob,
      colors: PartColors(skin: 0xC68658, hair: 0x3B2416, iris: 0x6B4226),
      bodyX: 0.90,
      bodyY: 0.60,
      headScale: 0.70,
      male: true,
    ),
    SheetLook(
      name: 'Teen man',
      age: SheetAge.teen,
      hair: SheetHair.bob,
      colors: PartColors(skin: 0x8D5524, hair: 0x3B2416, iris: 0x6B4226),
      bodyX: 1.02,
      bodyY: 0.86,
      headScale: 0.58,
      male: true,
    ),
    SheetLook(
      name: 'Young man',
      age: SheetAge.young,
      hair: SheetHair.bob,
      colors: PartColors(skin: 0x5C3317, hair: 0x1A1A1A, iris: 0x6B4226),
      bodyX: 1.08,
      bodyY: 1.02,
      headScale: 0.52,
      male: true,
      beard: SheetBeard.short,
    ),
    SheetLook(
      name: 'Man',
      age: SheetAge.adult,
      hair: SheetHair.bob,
      colors: PartColors(skin: 0x3B2416, hair: 0x1A1A1A, iris: 0x3C7FBF),
      bodyX: 1.12,
      bodyY: 1,
      headScale: 0.52,
      male: true,
      beard: SheetBeard.full,
    ),
    SheetLook(
      name: 'Older man',
      age: SheetAge.older,
      hair: SheetHair.balding,
      colors: PartColors(skin: 0x8D5524, hair: 0xB8B4AE, iris: 0x6B4226),
      bodyX: 1.10,
      bodyY: 0.96,
      headScale: 0.53,
      male: true,
      beard: SheetBeard.goatee,
    ),
    SheetLook(
      name: 'Senior man',
      age: SheetAge.senior,
      hair: SheetHair.balding,
      colors: PartColors(skin: 0x5C3317, hair: 0xE4E0DA, iris: 0x6B8F71),
      bodyX: 1.04,
      bodyY: 0.86,
      headScale: 0.54,
      male: true,
      beard: SheetBeard.full,
    ),
  ];

  bool get bearded => male && age != SheetAge.child && age != SheetAge.teen;

  /// 0 keeps the narrower shoulder. Boys use a half step. Men use the full step.
  double get shoulder => !male
      ? 0
      : (age == SheetAge.child || age == SheetAge.teen)
      ? 0.55
      : 1;

  /// Neck top stays glued to the chin when the body and the head change size.
  double get eyeY {
    final pinned = pinnedEye;
    if (pinned != null) return pinned;
    const sole = 1830.0;
    const neck = 340.0;
    final neckY = sole + bodyY * (neck - sole);
    return neckY + 33 - 260 * headScale;
  }

  SheetLook closeUp() => SheetLook(
    name: name,
    age: age,
    hair: hair,
    colors: colors,
    bodyX: bodyX,
    bodyY: bodyY,
    headScale: 1.05,
    male: male,
    mood: mood,
    beard: beard,
    pinnedEye: 430,
    showBangsShadow: showBangsShadow,
    showForeheadGloss: showForeheadGloss,
    showAgeLines: showAgeLines,
    hairClip: hairClip,
    clothes: clothes,
    hat: hat,
  );

  SheetLook withMood(SheetMood value) => SheetLook(
    name: name,
    age: age,
    hair: hair,
    colors: colors,
    bodyX: bodyX,
    bodyY: bodyY,
    headScale: headScale,
    male: male,
    mood: value,
    beard: beard,
    pinnedEye: pinnedEye,
    showBangsShadow: showBangsShadow,
    showForeheadGloss: showForeheadGloss,
    showAgeLines: showAgeLines,
    hairClip: hairClip,
    clothes: clothes,
    hat: hat,
  );

  SheetLook withBeard(SheetBeard value) => SheetLook(
    name: name,
    age: age,
    hair: SheetHair.crop,
    colors: colors,
    bodyX: bodyX,
    bodyY: bodyY,
    headScale: headScale,
    male: true,
    mood: mood,
    beard: value,
    pinnedEye: pinnedEye,
    showBangsShadow: showBangsShadow,
    showForeheadGloss: showForeheadGloss,
    showAgeLines: showAgeLines,
    hairClip: hairClip,
    clothes: clothes,
    hat: hat,
  );
}
