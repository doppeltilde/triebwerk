/// Grass that bends in the wind, ported from the reference `grass.ts`.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'meadow_air.dart';
import 'meadow_noise.dart';
import 'meadow_rng.dart';


/// The golden angle: each blade of a tuft stands `2.399` radians from
/// the last, so the blades spiral instead of lining up.
const meadowGoldenAngle = 2.399;

/// One blade of a tuft, in the tuft's local space (metres, y up).
class MeadowBlade {
  const MeadowBlade({
    required this.angle,
    required this.radius,
    required this.seed,
    required this.height,
    required this.width,
  });

  /// Turn of the blade around the tuft, radians.
  final double angle;

  /// How far the foot stands from the middle of the tuft.
  final double radius;

  /// Per-blade random phase, `0…1`.
  final double seed;

  /// Length of the blade.
  final double height;

  /// Half the thickness at the foot.
  final double width;
}

/// A tuft of blades standing at (`x`, `y`) in world metres.
class MeadowTuft {
  const MeadowTuft({
    required this.x,
    required this.y,
    required this.turn,
    required this.blades,
    required this.tone,
  });

  final double x;
  final double y;

  /// Turn of the whole tuft, radians.
  final double turn;

  final List<MeadowBlade> blades;

  /// Tone of the turf it grows on, `0…1`: taller and greener on rich
  /// turf, sparse on soil.
  final double tone;
}

/// Build a tuft of [blades] blades. Each blade stands on a spiral of the
/// golden angle, `wide * sqrt((b + 0.35) / blades)` from the middle, and
/// carries its own seed, exactly as the reference builds its tuft
/// geometry.
MeadowTuft meadowGenerateTuft(
  MeadowRng rng,
  double x,
  double y, {
  int blades = 7,
  double wide = 0.17,
  double tall = 0.62,
  double thick = 0.045,
  double tone = 0.7,
}) {
  final turn = rng.range(0, math.pi * 2);
  final list = <MeadowBlade>[];
  for (var b = 0; b < blades; b++) {
    final seed = (b * 0.618 + 0.13) % 1;
    list.add(
      MeadowBlade(
        angle: b * meadowGoldenAngle + 0.4,
        radius: wide * math.sqrt((b + 0.35) / blades),
        seed: seed,
        height: tall * (0.30 + 0.62 * tone) * (0.72 + 0.56 * seed),
        width: thick * (0.75 + 0.5 * ((seed * 3.3) % 1)),
      ),
    );
  }
  return MeadowTuft(x: x, y: y, turn: turn, blades: list, tone: tone);
}

/// Long slow gusts roll across the field; each blade also trembles on
/// its own. Returns the push `(dx, dy)` on a blade at world `x`, in
/// metres, for the time [time] in seconds. Ported from the reference
/// vertex shader.
(double, double) meadowWindPush(double x, double time, double seed) {
  final roll = meadowNoise01(11, x * 0.085 - time * 0.62, time * 0.24);
  final gust = meadowSmoothstep(0.42, 0.86, roll);
  final dx = 0.86 * (0.10 + gust * 0.62) +
      math.sin(time * 2.3 + x * 1.3 + seed * 6.0) * (0.05 + 0.07 * gust);
  final dy = 0.34 * (0.10 + gust * 0.62) +
      math.cos(time * 2.0 + x * 1.5 + seed * 5.0) * (0.05 + 0.07 * gust);
  return (dx, dy);
}

/// How strong the gust is at world `x` and [time], `0…1`. Bent blades
/// show their pale side, which is what makes a gust visible.
double meadowGustAt(double x, double time) {
  final roll = meadowNoise01(11, x * 0.085 - time * 0.62, time * 0.24);
  return meadowSmoothstep(0.42, 0.86, roll);
}

/// Paint one tuft. [project] maps world metres to screen pixels,
/// [scale] is the pixels per metre of that projection, [light] is the
/// sunlight at the tuft's foot (`0…1`), and [time] animates the wind.
/// The blade narrows to a point, takes the shadow at its foot, and
/// pales where it bends.
void meadowPaintTuft(
  Canvas canvas,
  MeadowTuft tuft,
  MeadowAir air,
  Offset Function(double x, double y) project, {
  double light = 1.0,
  double time = 0,
  double scale = 1.0,
}) {
  final gust = meadowGustAt(tuft.x, time);
  final root = meadowTurfRoot(tuft.tone);
  for (final blade in tuft.blades) {
    final (wx, wy) = meadowWindPush(tuft.x, time, blade.seed);
    // The blade also leans out of the tuft's middle.
    final turn = blade.angle + tuft.turn;
    final frontX = -math.sin(turn);
    final frontY = math.cos(turn) * 0.35;
    var px = wx + frontX * (0.16 + 0.34 * ((blade.seed * 5.7) % 1));
    var py = wy + frontY * (0.16 + 0.34 * ((blade.seed * 5.7) % 1));
    var bent = meadowHypot(px, py);
    final cap = bent > 1.25 ? 1.25 / bent : 1.0;
    px *= cap;
    py *= cap;
    if (bent > 1.25) bent = 1.25;

    final footX = tuft.x + math.cos(blade.angle) * blade.radius;
    final footY = tuft.y + math.sin(blade.angle) * blade.radius * 0.35;
    final sideX = math.cos(turn);
    final sideY = math.sin(turn) * 0.35;

    // Rows of the strip, narrowing to a point like the reference geometry.
    const rows = 3;
    final left = <Offset>[];
    final right = <Offset>[];
    for (var i = 0; i <= rows; i++) {
      final t = i / rows;
      // Metres, with a floor so a blade never thins below a pixel.
      final half = math.max(
        blade.width * (1 - math.pow(t, 1.6).toDouble()),
        0.6 / scale,
      ).toDouble();
      final cx = footX + px * t * t * blade.height;
      final cy = footY +
          py * t * t * blade.height * 0.35 +
          t * blade.height * (1 - 0.36 * bent * bent * t);
      left.add(project(cx - sideX * half, cy - sideY * half));
      right.add(project(cx + sideX * half, cy + sideY * half));
    }
    final path = Path()
      ..moveTo(left.first.dx, left.first.dy);
    for (final p in left.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    for (final p in right.reversed) {
      path.lineTo(p.dx, p.dy);
    }
    path.close();

    // Root dark, tip light; bent blades show their pale side.
    var tip = MeadowRgb.hex('#95CE4D').mix(
      MeadowRgb.hex('#C5EF65'),
      meadowClamp01(tuft.tone * 0.7 + (blade.seed - 0.5) * 0.7 + 0.12),
    );
    tip = tip.mix(
      const MeadowRgb(0.780, 0.980, 0.330),
      meadowClamp01(gust * 0.50 + bent * 0.10) * (0.6 + 0.4 * blade.seed) * 0.7,
    );
    final foot = project(footX, footY);
    final tipPoint = project(
      footX + px * blade.height,
      footY + blade.height * (1 - 0.36 * bent * bent),
    );
    final paint = Paint()
      ..shader = Gradient.linear(
        foot,
        tipPoint,
        [
          air.sunlit(root * 0.90, light).toColor(),
          air.sunlit(tip, light).toColor(),
        ],
      );
    canvas.drawPath(path, paint);
  }
}

/// The colour at the foot of the grass, shared with the ground so the
/// two melt together.
MeadowRgb meadowTurfRoot(double tone) =>
    MeadowRgb.hex('#6CAD42').mix(MeadowRgb.hex('#AAD152'), tone.clamp(0.0, 1.0));
