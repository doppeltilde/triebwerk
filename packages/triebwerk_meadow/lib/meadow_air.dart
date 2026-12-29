import 'dart:math' as math;
import 'dart:ui';

import 'meadow_noise.dart';

/// A paint colour as linear-light doubles, so tints above 1.0 (sunlight,
/// glow) survive until the final conversion to a [Color].
class MeadowRgb {
  const MeadowRgb(this.r, this.g, this.b);

  final double r;
  final double g;
  final double b;

  /// `#RRGGBB` as painters write it.
  factory MeadowRgb.hex(String web) {
    var value = web.replaceFirst('#', '');
    if (value.length == 3) {
      value = value.split('').map((c) => '$c$c').join();
    }
    final intValue = int.parse(value, radix: 16);
    return MeadowRgb(
      ((intValue >> 16) & 0xff) / 255,
      ((intValue >> 8) & 0xff) / 255,
      (intValue & 0xff) / 255,
    );
  }

  MeadowRgb operator +(MeadowRgb other) =>
      MeadowRgb(r + other.r, g + other.g, b + other.b);

  MeadowRgb operator *(double k) => MeadowRgb(r * k, g * k, b * k);

  /// Component-wise scale, for tints like `(0.62, 0.80, 1.05)`.
  MeadowRgb scale(MeadowRgb k) => MeadowRgb(r * k.r, g * k.g, b * k.b);

  MeadowRgb mix(MeadowRgb other, double t) => MeadowRgb(
        meadowLerp(r, other.r, t),
        meadowLerp(g, other.g, t),
        meadowLerp(b, other.b, t),
      );

  /// The longest channel, for tone decisions.
  double get maxChannel => r > g ? (r > b ? r : b) : (g > b ? g : b);

  /// Clamp to `0…1` and convert to an opaque [Color].
  Color toColor([double alpha = 1.0]) => Color.from(
        alpha: alpha.clamp(0.0, 1.0),
        red: r.clamp(0.0, 1.0),
        green: g.clamp(0.0, 1.0),
        blue: b.clamp(0.0, 1.0),
      );

  @override
  bool operator ==(Object other) =>
      other is MeadowRgb && other.r == r && other.g == g && other.b == b;

  @override
  int get hashCode => Object.hash(r, g, b);

  @override
  String toString() =>
      'MeadowRgb(${r.toStringAsFixed(3)}, ${g.toStringAsFixed(3)}, ${b.toStringAsFixed(3)})';
}

/// Light and air for everything in the meadow, in the manner of a painted
/// anime landscape: sunlit colour is the paint itself, shade is the same
/// paint cooled toward teal, and distance fades into pale blue haze.
///
/// The constants are the ones the reference scene paints with.
class MeadowAir {
  const MeadowAir({
    this.sunX = -0.60,
    this.sunY = 0.70,
    this.sunTint = const MeadowRgb(1.06, 1.00, 0.90),
    this.shade = const MeadowRgb(0.15, 0.27, 0.38),
    this.haze = const MeadowRgb(0.34, 0.60, 0.72),
    this.mist = const MeadowRgb(0.62, 0.85, 0.95),
  });

  /// The sun's horizontal direction, before normalising.
  final double sunX;

  /// The sun's height, before normalising.
  final double sunY;

  /// What full sunlight multiplies a paint by.
  final MeadowRgb sunTint;

  /// What is left of a colour in full shade: the paint cooled toward
  /// teal.
  final MeadowRgb shade;

  /// The pale blue distance fades into.
  final MeadowRgb haze;

  /// The bright mist on the horizon, where land and sky meet.
  final MeadowRgb mist;

  /// The painted anime light of the reference meadow.
  static const anime = MeadowAir();

  /// Toward the sun, normalised, y up.
  (double, double) get sunDirection {
    final length = meadowHypot(sunX, sunY);
    return (sunX / length, sunY / length);
  }

  /// How much a face pointing along (`nx`, `ny`) stands in the sun,
  /// `0` full shade, `1` full sun.
  double lightOn(double nx, double ny) {
    final (sx, sy) = sunDirection;
    return meadowClamp01(0.5 + 0.5 * (nx * sx + ny * sy));
  }

  /// `sunlit` paints a surface: the paint itself in full sun, the same
  /// paint cooled toward teal in shade. [light] is `0…1`.
  MeadowRgb sunlit(MeadowRgb paint, double light) =>
      paint.scale(shade.mix(sunTint, meadowClamp01(light)));

  /// `inHaze` fades a colour with distance. Haze lies low, so far hills
  /// stand clear at the top and melt at the foot. [distance] is the
  /// distance from the eye, [height] the world height of the point, and
  /// [towardSun] the dot of the view ray with the sun direction (`-1…1`),
  /// which warms the haze around the sun.
  MeadowRgb inHaze(
    MeadowRgb color,
    double distance,
    double height, {
    double towardSun = 0,
  }) {
    final low = meadowLerp(0.55, 1.25, math.exp(-math.max(0, height) / 26));
    final thick = 1 - math.exp(-math.pow(distance / 150, 1.35).toDouble() * low);
    final glow = math.pow(towardSun.clamp(0.0, 1.0), 6).toDouble();
    final warm = MeadowRgb(0.30, 0.22, 0.10) * glow;
    final c = color.mix(haze + warm, thick.clamp(0.0, 1.0));
    // The last of the land melts into the mist on the horizon.
    final horizon = meadowSmoothstep(165, 228, distance) * 0.9;
    return c.mix(mist + warm, horizon);
  }
}
