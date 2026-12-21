import 'dart:ui' as ui;

/// The only colors a sheet part is allowed to read.
class PartColors {
  const PartColors({
    this.skin = 0xE7B48A,
    this.hair = 0x8C4A32,
    this.iris = 0x3C7FBF,
    this.suit = 0x3E4C6A,
    this.accent = 0xC4363A,
    this.outline = 0x2A1710,
  });

  final int skin;
  final int hair;
  final int iris;
  final int suit;
  final int accent;
  final int outline;

  static const silhouette = 4.0;
  static const detail = 1.5;

  int get skinShadow => shade(skin, warm: true);
  int get hairShadow => shade(hair, cool: true);
  int get hairSheen => mix(hair, 0xFFFFFF, 0.18);

  ui.Color tone(int rgb, [int alpha = 255]) =>
      ui.Color((alpha.clamp(0, 255) << 24) | (rgb & 0xFFFFFF));

  /// About 22% darker. Skin moves warmer, hair moves cooler.
  static int shade(int color, {bool warm = false, bool cool = false}) {
    final dark = mix(color, 0x000000, 0.22);
    if (warm) return mix(dark, 0xA24A32, 0.28);
    if (cool) return mix(dark, 0x2A3848, 0.24);
    return dark;
  }

  static int mix(int a, int b, double amount) {
    int channel(int shift) {
      final x = (a >> shift) & 255;
      final y = (b >> shift) & 255;
      return (x + (y - x) * amount).round().clamp(0, 255);
    }

    return (channel(16) << 16) | (channel(8) << 8) | channel(0);
  }
}
