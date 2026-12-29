/// Painted textures for the 3D meadow, drawn at runtime with Canvas2D
/// the way the reference paints its own artwork: soft blade strokes for
/// the ground, tapered gradient blades for grass tufts, leaf clusters
/// for tree crowns, cumulus and cirrus for the sky, and striated stone
/// for cliffs and rocks.
///
/// Most textures are painted in near-neutral luminance so the per-vertex
/// colors (turf green, path sand, leaf tint, stone tone) supply the hue
/// when the engine multiplies texture × vertex color.
///
/// Painting decodes image bytes asynchronously, so call
/// [MeadowTextures.preload] once after the Flutter binding and the
/// flutter_scene GPU backend are initialized, before building the world.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_scene/scene.dart';
import 'package:triebwerk_meadow/triebwerk_meadow.dart';

/// The painted textures, each painted once by [preload].
abstract final class MeadowTextures {
  static Texture2D? _ground;
  static Texture2D? _tuft;
  static Texture2D? _leaf;
  static Texture2D? _sky;
  static Texture2D? _rock;

  /// Paints every texture once; safe to call again (no-op when done).
  static Future<void> preload() async {
    if (_ground != null) return;
    _ground = await _load('assets/textures/meadow/ground.png',
        () => _paint(512, 512, _paintGround, seed: 11));
    _tuft = await _load('assets/textures/meadow/tuft.png',
        () => _paint(256, 256, _paintTuft, seed: 22));
    _leaf = await _load('assets/textures/meadow/leaf.png',
        () => _paint(256, 256, _paintLeaf, seed: 33));
    _sky = await _load('assets/textures/meadow/sky.png',
        () => _paint(2048, 512, _paintSky, seed: 44));
    _rock = await _load('assets/textures/meadow/rock.png',
        () => _paint(512, 512, _paintRock, seed: 55));
  }

  /// Loads a painted texture from its PNG asset file, falling back to
  /// painting it at runtime when the file is not bundled.
  static Future<Texture2D> _load(
    String asset,
    Future<Texture2D> Function() paint,
  ) async {
    try {
      return await Texture2D.fromAsset(asset);
    } catch (_) {
      return paint();
    }
  }

  /// Paints every texture and returns PNG bytes keyed by file name, for
  /// the export tool (lib/meadow_3d_texture_export_main.dart) that writes
  /// them into assets/textures/meadow/ as actual image files.
  static Future<Map<String, Uint8List>> paintPngs() async {
    final out = <String, Uint8List>{};
    for (final e in [
      ('ground', 512, 512, _paintGround, 11),
      ('tuft', 256, 256, _paintTuft, 22),
      ('leaf', 256, 256, _paintLeaf, 33),
      ('sky', 2048, 512, _paintSky, 44),
      ('rock', 512, 512, _paintRock, 55),
    ]) {
      final image = await _paintImage(e.$2, e.$3, e.$4, e.$5);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      out['${e.$1}.png'] = data!.buffer.asUint8List();
      image.dispose();
    }
    return out;
  }

  /// Neutral grass-blade detail, tileable, multiplied by the terrain's
  /// vertex colors (turf green or path sand).
  static Texture2D groundDetail() => _ground!;

  /// A fan of painted grass blades with alpha, for instanced tuft cards.
  static Texture2D grassTuft() => _tuft!;

  /// A ragged ball of painted leaves with alpha, for crown cards. Painted
  /// near-neutral so the tree's vertex tint sets green or gold.
  static Texture2D leafCluster() => _leaf!;

  /// A wide transparent strip of cumulus, cirrus, and birds for the sky
  /// billboard.
  static Texture2D skyStrip() => _sky!;

  /// Neutral striated stone, tileable, for cliffs and rocks.
  static Texture2D rockFace() => _rock!;
}

/// Paints into a [width]×[height] image and uploads it as a color
/// texture with a mip chain and repeat addressing.
Future<ui.Image> _paintImage(
  int width,
  int height,
  void Function(ui.Canvas canvas, int width, int height, MeadowRng rng) paint,
  int seed,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  paint(canvas, width, height, MeadowRng(seed));
  return recorder.endRecording().toImageSync(width, height);
}

Future<Texture2D> _paint(
  int width,
  int height,
  void Function(ui.Canvas canvas, int width, int height, MeadowRng rng) paint, {
  required int seed,
}) async {
  final image = await _paintImage(width, height, paint, seed);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final bytes = byteData!.buffer.asUint8List();
  image.dispose();
  return Texture2D.fromPixels(bytes, width, height);
}

ui.Paint _fill(double r, double g, double b, [double a = 1]) =>
    ui.Paint()
      ..color = ui.Color.from(
        alpha: a.clamp(0, 1),
        red: r.clamp(0, 1),
        green: g.clamp(0, 1),
        blue: b.clamp(0, 1),
      );

ui.Color _gray(double lum, [double alpha = 1]) => ui.Color.from(
      alpha: alpha.clamp(0, 1),
      red: (lum * 0.96).clamp(0, 1),
      green: lum.clamp(0, 1),
      blue: (lum * 0.8).clamp(0, 1),
    );

/// Draws [draw] at all nine wrap offsets so the result tiles seamlessly.
void _wrapped(
  int width,
  int height,
  void Function(double dx, double dy) draw,
) {
  for (final dx in [-width, 0, width]) {
    for (final dy in [-height, 0, height]) {
      draw(dx.toDouble(), dy.toDouble());
    }
  }
}

/// The ground: a warm gray-green base with thousands of short blade
/// strokes in varied luminance and a few soft clump shadows.
void _paintGround(ui.Canvas canvas, int w, int h, MeadowRng rng) {
  canvas.drawRect(
    ui.Offset.zero & ui.Size(w.toDouble(), h.toDouble()),
    _fill(0.80, 0.85, 0.72),
  );
  // Soft clumps of shade and sun.
  for (var i = 0; i < 18; i++) {
    final x = range(rng, 0, w);
    final y = range(rng, 0, h);
    final r = range(rng, 30, 90);
    final dark = rng.nextDouble() < 0.5;
    final paint = _fill(
      dark ? 0.55 : 0.95,
      dark ? 0.60 : 0.97,
      dark ? 0.45 : 0.85,
      0.03,
    )..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 18);
    _wrapped(w, h, (dx, dy) {
      canvas.drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(x + dx, y + dy),
          width: r * 2,
          height: r * 1.3,
        ),
        paint,
      );
    });
  }
  // Blade strokes: short tapered lines, mostly upright with a lean.
  final stroke = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeCap = ui.StrokeCap.round;
  for (var i = 0; i < 7000; i++) {
    final x = range(rng, 0, w);
    final y = range(rng, 0, h);
    final len = range(rng, 5, 15);
    final lean = range(rng, -0.9, 0.9);
    final lum = range(rng, 0.5, 1.0);
    stroke
      ..strokeWidth = range(rng, 1.0, 2.2)
      ..color = _gray(lum);
    final path = ui.Path()
      ..moveTo(x, y)
      ..quadraticBezierTo(
        x + lean * len * 0.4,
        y - len * 0.6,
        x + lean * len,
        y - len,
      );
    _wrapped(w, h, (dx, dy) {
      canvas
        ..save()
        ..translate(dx, dy)
        ..drawPath(path, stroke)
        ..restore();
    });
  }
}

/// One painted blade: a tapered curved sliver from (x, y) leaning by
/// [lean] over [len], filled with a root-to-tip luminance gradient.
void _blade(
  ui.Canvas canvas,
  double x,
  double y,
  double len,
  double lean,
  double wide,
  double rootLum,
  double tipLum,
) {
  final tipX = x + lean * len;
  final tipY = y - len;
  final path = ui.Path()
    ..moveTo(x - wide / 2, y)
    ..quadraticBezierTo(
      x - wide / 2 + lean * len * 0.3,
      y - len * 0.55,
      tipX,
      tipY,
    )
    ..quadraticBezierTo(
      x + wide / 2 + lean * len * 0.3,
      y - len * 0.55,
      x + wide / 2,
      y,
    )
    ..close();
  final paint = ui.Paint()
    ..shader = ui.Gradient.linear(
      ui.Offset(x, y),
      ui.Offset(tipX, tipY),
      [_gray(rootLum), _gray(tipLum)],
    );
  canvas.drawPath(path, paint);
}

/// The grass tuft: a fan of painted blades on transparent, roots dark,
/// tips bright.
void _paintTuft(ui.Canvas canvas, int w, int h, MeadowRng rng) {
  final baseX = w / 2;
  final baseY = h.toDouble() - 4;
  const blades = 16;
  for (var i = 0; i < blades; i++) {
    final t = i / (blades - 1);
    final lean = (t - 0.5) * 1.7 + range(rng, -0.15, 0.15);
    final len = h * range(rng, 0.45, 0.75) * (1 - (t - 0.5).abs() * 0.5);
    _blade(
      canvas,
      baseX + range(rng, -14, 14),
      baseY,
      len,
      lean,
      range(rng, 3, 6),
      range(rng, 0.85, 0.95),
      range(rng, 0.95, 1.0),
    );
  }
}

/// One painted leaf: a pointed ellipse at (x, y), rotated by [angle].
void _leafShape(
  ui.Canvas canvas,
  double x,
  double y,
  double len,
  double wide,
  double angle,
  ui.Paint paint,
) {
  canvas
    ..save()
    ..translate(x, y)
    ..rotate(angle);
  final path = ui.Path()
    ..moveTo(0, -len / 2)
    ..quadraticBezierTo(wide / 2, -len / 6, wide / 2, len / 6)
    ..quadraticBezierTo(wide / 2, len / 2, 0, len / 2)
    ..quadraticBezierTo(-wide / 2, len / 2, -wide / 2, len / 6)
    ..quadraticBezierTo(-wide / 2, -len / 6, 0, -len / 2)
    ..close();
  canvas
    ..drawPath(path, paint)
    ..restore();
}

/// The leaf cluster: a ragged ball of leaves, dark in the middle and
/// bright at the rim, painted near-neutral for vertex tinting.
void _paintLeaf(ui.Canvas canvas, int w, int h, MeadowRng rng) {
  final cx = w / 2;
  final cy = h / 2 + 6;
  final radius = w * 0.46;
  for (var i = 0; i < 110; i++) {
    final a = range(rng, 0, math.pi * 2);
    final r = radius * math.sqrt(rng.nextDouble());
    final x = cx + math.cos(a) * r;
    final y = cy + math.sin(a) * r * 0.92;
    // The rim catches the light; the heart stays in shade.
    final rim = r / radius;
    final lum = 0.42 + 0.55 * rim * rim + range(rng, -0.08, 0.08);
    final paint = _fill(lum * 0.94, lum, lum * 0.72)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 0.6);
    _leafShape(
      canvas,
      x,
      y,
      range(rng, 12, 22) * (1.15 - rim * 0.3),
      range(rng, 6, 10),
      range(rng, 0, math.pi * 2),
      paint,
    );
  }
}

/// A soft cumulus puff cluster centered at (x, y) with [scale].
void _cumulus(
  ui.Canvas canvas,
  double x,
  double y,
  double scale,
  MeadowRng rng,
) {
  final puffs = 5 + rng.nextInt(4);
  // The shaded belly first, then the sunlit tops over it.
  for (final pass in [0, 1]) {
    for (var i = 0; i < puffs; i++) {
      final px = x + range(rng, -1.6, 1.6) * scale;
      final py = y +
          range(rng, -0.5, 0.35) * scale -
          (pass == 1 ? scale * 0.25 : 0);
      final r = range(rng, 0.45, 0.95) * scale;
      final paint = pass == 0
          ? (_fill(0.62, 0.70, 0.82, 0.9)
            ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 6))
          : (_fill(1.0, 1.0, 1.0, 0.95)
            ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 4));
      canvas.drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(px, py),
          width: r * 2.2,
          height: r * 1.5,
        ),
        paint,
      );
    }
  }
}

/// The sky strip: cumulus along the lower half, cirrus streaks above,
/// and a few birds — all on transparent for the billboard quad.
void _paintSky(ui.Canvas canvas, int w, int h, MeadowRng rng) {
  // Cirrus: long soft diagonal streaks.
  for (var i = 0; i < 22; i++) {
    final x = range(rng, 0, w);
    final y = range(rng, 0, h * 0.55);
    final len = range(rng, 200, 600);
    final paint = _fill(1, 1, 1, range(rng, 0.2, 0.5))
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 5)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = range(rng, 3, 9)
      ..strokeCap = ui.StrokeCap.round;
    final path = ui.Path()
      ..moveTo(x, y)
      ..quadraticBezierTo(x + len * 0.5, y - 14, x + len, y - 30);
    canvas.drawPath(path, paint);
  }
  // Cumulus: a few big clusters low, smaller ones higher.
  for (var i = 0; i < 10; i++) {
    _cumulus(
      canvas,
      range(rng, 100, w - 100),
      range(rng, h * 0.55, h * 0.8),
      range(rng, 26, 52),
      rng,
    );
  }
  for (var i = 0; i < 7; i++) {
    _cumulus(
      canvas,
      range(rng, 100, w - 100),
      range(rng, h * 0.3, h * 0.45),
      range(rng, 12, 22),
      rng,
    );
  }
  // Birds: small dark gull silhouettes.
  final bird = ui.Paint()
    ..color = const ui.Color.from(
      alpha: 1,
      red: 40 / 255,
      green: 46 / 255,
      blue: 60 / 255,
    )
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 2.4
    ..strokeCap = ui.StrokeCap.round;
  for (var i = 0; i < 7; i++) {
    final x = range(rng, 80, w - 80);
    final y = range(rng, 30, h * 0.5);
    final s = range(rng, 7, 13);
    final path = ui.Path()
      ..moveTo(x - s, y)
      ..quadraticBezierTo(x - s * 0.4, y - s * 0.7, x, y - s * 0.15)
      ..quadraticBezierTo(x + s * 0.4, y - s * 0.7, x + s, y);
    canvas.drawPath(path, bird);
  }
}

/// The stone: a neutral gray base with vertical striations, cracks,
/// and facet patches — tileable both ways.
void _paintRock(ui.Canvas canvas, int w, int h, MeadowRng rng) {
  canvas.drawRect(
    ui.Offset.zero & ui.Size(w.toDouble(), h.toDouble()),
    _fill(0.88, 0.87, 0.84),
  );
  // Facet patches: broad translucent polygons of varied luminance.
  for (var i = 0; i < 46; i++) {
    final x = range(rng, 0, w);
    final y = range(rng, 0, h);
    final r = range(rng, 24, 70);
    final lum = range(rng, 0.6, 1.0);
    final paint = _fill(lum, lum, lum, 0.16)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 6);
    final path = ui.Path();
    final sides = 5 + rng.nextInt(3);
    for (var k = 0; k < sides; k++) {
      final a = k / sides * math.pi * 2;
      final rr = r * range(rng, 0.6, 1.2);
      final px = x + math.cos(a) * rr;
      final py = y + math.sin(a) * rr * 0.8;
      if (k == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();
    _wrapped(w, h, (dx, dy) {
      canvas
        ..save()
        ..translate(dx, dy)
        ..drawPath(path, paint)
        ..restore();
    });
  }
  // Vertical striations: wavy full-height lines.
  final line = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeCap = ui.StrokeCap.round;
  for (var i = 0; i < 70; i++) {
    final x = range(rng, 0, w);
    final dark = rng.nextDouble() < 0.6;
    final lum = dark ? range(rng, 0.45, 0.65) : range(rng, 0.9, 1.0);
    line
      ..strokeWidth = range(rng, 1.5, 5)
      ..color = ui.Color.from(
        alpha: range(rng, 0.18, 0.40),
        red: lum,
        green: lum,
        blue: lum,
      );
    final path = ui.Path()..moveTo(x, -10);
    var px = x;
    for (var y = 0; y <= h + 10; y += 42) {
      px += range(rng, -7, 7);
      path.lineTo(px, y.toDouble());
    }
    _wrapped(w, h, (dx, dy) {
      canvas
        ..save()
        ..translate(dx, dy)
        ..drawPath(path, line)
        ..restore();
    });
  }
  // Cracks: darker random walks, mostly downward.
  for (var i = 0; i < 22; i++) {
    final x = range(rng, 0, w);
    final y = range(rng, 0, h);
    line
      ..strokeWidth = range(rng, 1.0, 2.2)
      ..color = const ui.Color.from(
        alpha: 140 / 255,
        red: 72 / 255,
        green: 68 / 255,
        blue: 62 / 255,
      );
    final path = ui.Path()..moveTo(x, y);
    var px = x;
    var py = y;
    for (var k = 0; k < 6; k++) {
      px += range(rng, -16, 16);
      py += range(rng, 6, 26);
      path.lineTo(px, py);
    }
    _wrapped(w, h, (dx, dy) {
      canvas
        ..save()
        ..translate(dx, dy)
        ..drawPath(path, line)
        ..restore();
    });
  }
}

/// [MeadowRng.range] accepting nums, so int literals work at call sites.
double range(MeadowRng rng, num min, num max) =>
    rng.range(min.toDouble(), max.toDouble());
