/// The clear sky: deep blue overhead, cyan lower down, bright mist on
/// the horizon, all of it paler toward the sun, with painted clouds
/// whose feet sink into the mist. Ported from the reference `sky.ts`.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'meadow_air.dart';
import 'meadow_noise.dart';
import 'meadow_rng.dart';


/// One puff of a cloud: offset from the cloud's heart in metres, and
/// its radius.
class MeadowPuff {
  const MeadowPuff(this.dx, this.dy, this.radius, this.tone);

  final double dx;
  final double dy;
  final double radius;

  /// `0` shadowed belly, `1` sunlit crown.
  final double tone;
}

/// A painted cloud drifting in the sky at (`x`, `y`) in world metres.
class MeadowCloud {
  const MeadowCloud({
    required this.x,
    required this.y,
    required this.puffs,
    required this.drift,
  });

  final double x;
  final double y;
  final List<MeadowPuff> puffs;

  /// Metres per second sideways; clouds drift to and fro over many
  /// minutes, which keeps their light side toward the sun.
  final double drift;
}

/// Scatter clouds across a sky [width] metres wide, [height] metres
/// tall above the horizon. Each cloud is a heart puff that swells out
/// to its painted edge, with smaller puffs round it.
List<MeadowCloud> meadowGenerateClouds(
  MeadowRng rng, {
  required double width,
  required double height,
  int count = 6,
}) {
  final clouds = <MeadowCloud>[];
  for (var i = 0; i < count; i++) {
    final cx = rng.range(0.05, 0.95) * width;
    final cy = rng.range(0.45, 0.92) * height;
    final scale = rng.range(2.2, 5.5);
    final puffs = <MeadowPuff>[
      MeadowPuff(0, 0, scale * rng.range(0.9, 1.2), rng.range(0.75, 1.0)),
    ];
    final many = rng.nextInt(4) + 4;
    for (var k = 0; k < many; k++) {
      final a = rng.range(0, math.pi * 2);
      final far = scale * rng.range(0.5, 1.25);
      final dx = math.cos(a) * far * 1.6;
      final dy = math.sin(a) * far * 0.55;
      // Puffs toward the sun and the top are brighter; bellies dark.
      final tone = meadowClamp01(
        0.55 - dy / (scale * 2.2) + rng.range(-0.15, 0.25),
      );
      puffs.add(MeadowPuff(dx, dy, scale * rng.range(0.35, 0.75), tone));
    }
    clouds.add(
      MeadowCloud(
        x: cx,
        y: cy,
        puffs: List.unmodifiable(puffs),
        drift: rng.range(0.05, 0.16) * (rng.nextDouble() < 0.5 ? -1 : 1),
      ),
    );
  }
  return List.unmodifiable(clouds);
}

/// The sky colour at `up` (`0` horizon, `1` zenith), before clouds.
MeadowRgb meadowSkyColor(MeadowAir air, double up, double towardSun) {
  var c = const MeadowRgb(0.020, 0.225, 0.640).mix(
    const MeadowRgb(0.090, 0.470, 0.870),
    math.exp(-up * 2.8),
  );
  c = c.mix(air.mist, math.exp(-up * 5.2) * 0.95);
  c = c.mix(
    const MeadowRgb(1.02, 0.99, 0.88),
    math.pow(towardSun.clamp(0.0, 1.0), 7).toDouble() * 0.52 +
        math.pow(towardSun.clamp(0.0, 1.0), 60).toDouble() * 0.45,
  );
  return c;
}

/// Paint the sky over [rect]: a vertical gradient sampled from
/// [meadowSkyColor], the sun's glow and disc where [sunAt] points, and
/// the clouds, drifted by [time].
void meadowPaintSky(
  Canvas canvas,
  Rect rect,
  MeadowAir air,
  List<MeadowCloud> clouds,
  Offset Function(double x, double y) project, {
  required Offset sunAt,
  double time = 0,
  double scale = 1.0,
}) {
  // Sample the reference gradient at five heights.
  final (sx, sy) = air.sunDirection;
  final stops = <Color>[];
  final offsets = <double>[];
  for (var i = 0; i <= 4; i++) {
    final up = 1 - i / 4;
    // The view ray toward the top of the sky leans away from the sun.
    final toward = (sx * 0.35 * (1 - up) + sy * up).clamp(-1.0, 1.0);
    stops.add(meadowSkyColor(air, up, toward).toColor());
    offsets.add(i / 4);
  }
  canvas.drawRect(
    rect,
    Paint()
      ..shader = Gradient.linear(
        rect.topCenter,
        rect.bottomCenter,
        stops,
        offsets,
      ),
  );

  // The sun: a broad warm glow and a small hot disc.
  final glow = Paint()
    ..shader = Gradient.radial(
      sunAt,
      rect.width * 0.42,
      [
        const MeadowRgb(1.02, 0.99, 0.88).toColor(0.55),
        const MeadowRgb(1.02, 0.99, 0.88).toColor(0.12),
        const MeadowRgb(1.02, 0.99, 0.88).toColor(0),
      ],
      [0, 0.35, 1],
    );
  canvas.drawRect(rect, glow);
  canvas.drawCircle(
    sunAt,
    math.max(2, rect.width * 0.012).toDouble(),
    Paint()..color = const MeadowRgb(3.2, 2.9, 2.3).toColor(),
  );

  // The painted clouds. Their feet sink into the mist.
  for (final cloud in clouds) {
    final drift = cloud.drift * time;
    for (final puff in cloud.puffs) {
      final center = project(cloud.x + puff.dx + drift, cloud.y + puff.dy);
      final radius = puff.radius * scale;
      // Body ramp: shadowed blue, lit blue, white, warm white.
      var body = const MeadowRgb(0.360, 0.520, 0.790).mix(
        const MeadowRgb(0.640, 0.810, 0.950),
        meadowSmoothstep(0.0, 0.5, puff.tone),
      );
      body = body.mix(
        const MeadowRgb(1.08, 1.10, 1.10),
        meadowSmoothstep(0.50, 0.78, puff.tone),
      );
      body = body.mix(
        const MeadowRgb(1.38, 1.33, 1.22),
        meadowSmoothstep(0.74, 1.0, puff.tone),
      );
      // Feet sink into the mist on the horizon.
      final up = ((rect.bottom - center.dy) / rect.height).clamp(0.0, 1.0);
      body = body.mix(air.mist, math.exp(-up * 13.0) * 0.95);
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: radius * 2.4,
          height: radius * 1.5,
        ),
        Paint()..color = body.toColor(0.96),
      );
    }
  }
}
