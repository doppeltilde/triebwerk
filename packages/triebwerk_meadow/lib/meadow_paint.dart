/// Paints a whole meadow: sky, sun and clouds, the hazed hills behind,
/// the painted ground with its path, then rocks, trees, bushes,
/// flowers, and grass that bends in the wind. Everything comes from the
/// scene's seed; [time] in seconds animates the wind, the drifting
/// petals, and the butterflies.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'meadow_air.dart';
import 'meadow_grass.dart';
import 'meadow_land.dart';
import 'meadow_rng.dart';
import 'meadow_rocks.dart';
import 'meadow_scene.dart';
import 'meadow_sky.dart';
import 'meadow_trees.dart';


/// The depth of the ground cross-section the side view looks at. Must
/// match the scene generator.
const _groundZ = -18.0;

/// Paint [scene] into [size]. World `x` runs `0…scene.width` across the
/// picture and world `y` is up from the ground line, which sits at 76%
/// of the picture height.
void paintMeadow(
  Canvas canvas,
  Size size,
  MeadowScene scene, {
  double time = 0,
  MeadowAir air = MeadowAir.anime,
}) {
  final scale = size.width / scene.width;
  final horizonY = size.height * 0.76;
  final centerX = scene.width / 2;

  Offset project(double x, double y) => Offset(x * scale, horizonY - y * scale);

  // The sky, the sun, and the clouds.
  final skyRect = Rect.fromLTWH(0, 0, size.width, horizonY + 2);
  final (sunX, sunY) = air.sunDirection;
  final sunAt = project(
    scene.width * 0.5 + sunX * scene.width * 0.40,
    scene.height * 0.66,
  );
  meadowPaintSky(
    canvas,
    skyRect,
    air,
    scene.clouds,
    project,
    sunAt: sunAt,
    time: time,
    scale: scale,
  );

  // The hills behind the meadow, far ones first, each faded into haze.
  _paintHills(
    canvas,
    size,
    scene.farHills,
    project,
    air,
    distance: 210,
    base: const MeadowRgb(0.30, 0.44, 0.38),
    towardSun: 0.25,
  );
  _paintHills(
    canvas,
    size,
    scene.midHills,
    project,
    air,
    distance: 130,
    base: const MeadowRgb(0.36, 0.52, 0.34),
    towardSun: 0.35,
  );

  // The bright mist on the horizon, where land and sky meet.
  final mistRect = Rect.fromLTWH(
    0,
    horizonY - size.height * 0.05,
    size.width,
    size.height * 0.10,
  );
  canvas.drawRect(
    mistRect,
    Paint()
      ..shader = Gradient.linear(
        mistRect.topCenter,
        mistRect.bottomCenter,
        [
          air.mist.toColor(0),
          air.mist.toColor(0.85),
          air.mist.toColor(0),
        ],
        [0, 0.55, 1],
      ),
  );

  // The ground: a vertical gradient under a band of noise-painted turf
  // and sand that follows the ground line.
  final groundPath = Path();
  final first = project(scene.ground.first.$1, scene.ground.first.$2);
  groundPath.moveTo(first.dx, first.dy);
  for (final point in scene.ground.skip(1)) {
    final p = project(point.$1, point.$2);
    groundPath.lineTo(p.dx, p.dy);
  }
  groundPath.lineTo(size.width, size.height);
  groundPath.lineTo(0, size.height);
  groundPath.close();
  canvas.drawPath(
    groundPath,
    Paint()
      ..shader = Gradient.linear(
        Offset(0, horizonY),
        Offset(0, size.height),
        [
          air.sunlit(meadowTurfColor(0.55), 1.0).toColor(),
          air.sunlit(meadowTurfColor(0.30) * 0.72, 0.85).toColor(),
        ],
      ),
  );

  canvas.save();
  canvas.clipPath(groundPath);
  // The painted band: layers of noise choose between greens and sands,
  // sampled per screen column so the paint runs smoothly along the land.
  // Each column leans toward the mean turf so neighbours blend, and the
  // band feathers out at its foot.
  final bandHeight = 2.4 * scale;
  final meanTurf = meadowTurfColor(0.5);
  var px = 0.0;
  while (px < size.width) {
    final x = px / scale;
    final sampled = meadowGroundPaint(x - centerX, _groundZ, seed: scene.seed);
    final paint = sampled.mix(meanTurf, 0.30);
    final light = 0.55 + 0.45 * scene.shadeAt(x);
    final top = project(x, scene.groundAt(x));
    canvas.drawRect(
      Rect.fromLTWH(px, top.dy - 1, 2.5, bandHeight),
      Paint()..color = air.sunlit(paint, light).toColor(),
    );
    px += 2.0;
  }
  // Feather the foot of the band into the depth gradient.
  canvas.drawRect(
    Rect.fromLTWH(0, horizonY, size.width, size.height - horizonY),
    Paint()
      ..shader = Gradient.linear(
        Offset(0, horizonY + bandHeight * 0.45),
        Offset(0, horizonY + bandHeight * 1.15),
        [
          const Color(0x00000000),
          air.sunlit(meanTurf * 0.85, 0.9).toColor(0.9),
        ],
      ),
  );
  // The soil darkens with depth.
  canvas.drawRect(
    Rect.fromLTWH(0, horizonY, size.width, size.height - horizonY),
    Paint()
      ..shader = Gradient.linear(
        Offset(0, horizonY + bandHeight * 0.8),
        Offset(0, size.height),
        [
          const Color(0x00000000),
          air.sunlit(const MeadowRgb(0.20, 0.24, 0.16), 0.8).toColor(0.55),
        ],
      ),
  );
  // Pebbles in the sand and petals that have come down beside the turf.
  final rng = MeadowRng(scene.seed + 91);
  for (var i = 0; i < 90; i++) {
    final x = rng.range(0, scene.width);
    final soil = meadowSoilAt(x - centerX, _groundZ);
    final top = project(x, scene.groundAt(x));
    if (soil > 0.15) {
      final r = rng.range(0.02, 0.06) * scale;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(top.dx, top.dy + rng.range(0.05, 0.5) * scale),
          width: r * 2,
          height: r * 1.3,
        ),
        Paint()
          ..color = air
              .sunlit(meadowSand * rng.range(0.55, 0.8), scene.shadeAt(x))
              .toColor(0.8),
      );
    } else if (soil > -1.2 && rng.nextDouble() < 0.5) {
      final petal = meadowPetalColors[rng.nextInt(3)];
      final r = rng.range(0.03, 0.06) * scale;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(top.dx, top.dy + rng.range(0.02, 0.3) * scale),
          width: r * 2,
          height: r,
        ),
        Paint()..color = air.sunlit(petal, scene.shadeAt(x)).toColor(0.9),
      );
    }
  }
  // Tree crowns cool the turf beneath them toward teal.
  for (final tree in scene.trees) {
    final groundY = scene.groundAt(tree.x);
    final center = project(tree.x, groundY - 0.02);
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: tree.crownReach * 1.7 * scale,
        height: 0.55 * scale,
      ),
      Paint()..color = air.shade.toColor(0.16),
    );
  }
  canvas.restore();

  // Rocks, then trees, bushes, and flowers standing on the ground.
  for (final rock in scene.rocks) {
    meadowPaintRock(
      canvas,
      rock,
      air,
      project,
      light: scene.shadeAt(rock.x),
      scale: scale,
      seed: scene.seed,
    );
  }
  for (final tree in scene.trees) {
    // A tree stands in its own sun; its leaves shade themselves by
    // their sphere normals, not by the crown's shadow on the ground.
    meadowPaintTree(
      canvas,
      tree,
      air,
      project,
      light: 1.0,
      scale: scale,
    );
  }
  for (final bush in scene.bushes) {
    _paintBush(canvas, bush, air, project, scene.shadeAt(bush.x), scale);
  }

  // Grass over the whole field, flowers among it, and a nearer band in
  // front.
  for (final tuft in scene.tufts) {
    meadowPaintTuft(
      canvas,
      tuft,
      air,
      project,
      light: 0.6 + 0.4 * scene.shadeAt(tuft.x),
      time: time,
      scale: scale,
    );
  }
  for (final flower in scene.flowers) {
    _paintFlower(canvas, flower, air, project, scene.shadeAt(flower.x), scale);
  }
  for (final tuft in scene.foregroundTufts) {
    meadowPaintTuft(
      canvas,
      tuft,
      air,
      project,
      light: 0.55 + 0.4 * scene.shadeAt(tuft.x),
      time: time,
      scale: scale,
    );
  }

  // Petals drift on the wind; butterflies flutter near the flowers.
  for (final petal in scene.petals) {
    final x = (petal.x + petal.speed * time) % scene.width;
    final y = scene.groundAt(x) +
        petal.y +
        math.sin(time * 0.9 + petal.phase) * 0.6 -
        (time * 0.12 + petal.phase) % 3.0;
    final p = project(x, y);
    final r = petal.size * scale;
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(time * 1.5 + petal.phase);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 2, height: r),
      Paint()
        ..color = air.sunlit(meadowPetalColors[petal.color], 1.0).toColor(0.95),
    );
    canvas.restore();
  }
  for (final butterfly in scene.butterflies) {
    final x = butterfly.x + math.sin(time * 0.7 + butterfly.phase) * butterfly.range;
    final y = butterfly.y +
        math.sin(time * 1.3 + butterfly.phase * 2) * 0.35;
    final p = project(x, scene.groundAt(x) + y);
    final flap = (math.sin(time * butterfly.speed * 6 + butterfly.phase) * 0.5 + 0.5);
    final r = 0.13 * scale;
    final wing = Paint()
      ..color = air.sunlit(butterfly.color, 1.0).toColor(0.95);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(p.dx - r * (0.4 + flap * 0.6), p.dy - r * 0.3),
        width: r * (0.5 + flap),
        height: r * 1.2,
      ),
      wing,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(p.dx + r * (0.4 + flap * 0.6), p.dy - r * 0.3),
        width: r * (0.5 + flap),
        height: r * 1.2,
      ),
      wing,
    );
  }
}

/// Fill a hill silhouette down to the bottom of the picture, faded into
/// the haze of its distance.
void _paintHills(
  Canvas canvas,
  Size size,
  List<(double, double)> profile,
  Offset Function(double x, double y) project,
  MeadowAir air, {
  required double distance,
  required MeadowRgb base,
  required double towardSun,
}) {
  if (profile.isEmpty) return;
  final path = Path();
  final first = project(profile.first.$1, profile.first.$2);
  path.moveTo(first.dx, first.dy);
  for (final point in profile.skip(1)) {
    final p = project(point.$1, point.$2);
    path.lineTo(p.dx, p.dy);
  }
  path.lineTo(size.width, size.height);
  path.lineTo(0, size.height);
  path.close();
  var sum = 0.0;
  for (final point in profile) {
    sum += point.$2;
  }
  final average = sum / profile.length;
  final color = air.inHaze(base, distance, average, towardSun: towardSun);
  canvas.drawPath(path, Paint()..color = color.toColor());
}

/// A low bush: a dome of overlapping masses, lit from the sun side.
void _paintBush(
  Canvas canvas,
  MeadowBush bush,
  MeadowAir air,
  Offset Function(double x, double y) project,
  double light,
  double scale,
) {
  Offset at(double dx, double dy) => project(bush.x + dx, bush.groundY + dy);
  for (final m in bush.masses) {
    final center = at(m.$1, m.$2);
    // The sphere normal at the middle of the mass shades it.
    final light2 = air.lightOn(m.$1 == 0 ? 0 : m.$1 / m.$3, 0.6) * light;
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: m.$3 * 2 * scale,
        height: m.$4 * 2 * scale,
      ),
      Paint()..color = air.sunlit(bush.tint * 0.72, light2 * 0.8).toColor(),
    );
    // The sunlit crown of the mass.
    final (sx, sy) = air.sunDirection;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(
          center.dx + sx * m.$3 * 0.35 * scale,
          center.dy - sy * m.$4 * 0.30 * scale,
        ),
        width: m.$3 * 1.3 * scale,
        height: m.$4 * 1.1 * scale,
      ),
      Paint()..color = air.sunlit(bush.tint, light2).toColor(),
    );
  }
}

/// One flower: a stem, a ring of petals, and a gold heart.
void _paintFlower(
  Canvas canvas,
  MeadowFlower flower,
  MeadowAir air,
  Offset Function(double x, double y) project,
  double light,
  double scale,
) {
  final foot = project(flower.x, flower.groundY);
  final top = project(flower.x, flower.groundY + flower.height);
  canvas.drawLine(
    foot,
    top,
    Paint()
      ..color = air.sunlit(MeadowRgb.hex('#4D7A32'), light).toColor()
      ..strokeWidth = math.max(1, 0.02 * scale).toDouble(),
  );
  final petal = air.sunlit(meadowPetalColors[flower.color], light);
  final r = 0.09 * scale;
  for (var i = 0; i < flower.petals; i++) {
    final a = flower.turn + i / flower.petals * math.pi * 2;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(top.dx + math.cos(a) * r, top.dy + math.sin(a) * r * 0.7),
        width: r * 1.4,
        height: r,
      ),
      Paint()..color = petal.toColor(),
    );
  }
  canvas.drawCircle(
    top,
    math.max(1, r * 0.45).toDouble(),
    Paint()..color = air.sunlit(const MeadowRgb(0.95, 0.75, 0.20), light).toColor(),
  );
}
