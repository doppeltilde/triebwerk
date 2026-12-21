import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'flora_mesh.dart';
import 'lsystem.dart';
import 'species.dart';
import 'turtle.dart';

/// Colors used when painting a grown plant.
class FloraColors {
  const FloraColors({
    required this.bark,
    required this.leaf,
    required this.leafDark,
    required this.bloom,
    this.snow = const Color(0xFFF4F7F8),
    this.pot = const Color(0xFF8A5A32),
    this.shadow = const Color(0x331A232C),
  });

  final Color bark;
  final Color leaf;
  final Color leafDark;
  final Color bloom;
  final Color snow;
  final Color pot;
  final Color shadow;

  static const woodland = FloraColors(
    bark: Color(0xFF6A4A30),
    leaf: Color(0xFF5F8245),
    leafDark: Color(0xFF3E5A38),
    bloom: Color(0xFFD48848),
  );
}

final _meshCache = <String, FloraMesh>{};

/// Grow [kind] from [seed] in local space, then fit it to [height] at [root].
FloraMesh growFlora({
  required FloraKind kind,
  required int seed,
  required Offset root,
  required double height,
}) {
  final key = '${kind.name}:$seed';
  final local = _meshCache.putIfAbsent(key, () => _growLocal(kind, seed));
  return fitFloraMesh(local, root: root, height: height);
}

FloraMesh _growLocal(FloraKind kind, int seed) {
  final species = floraSpecies(kind);
  final word = ensureLeafTips(
    rewriteLSystem(species.system, seed),
    leafy: species.leafy,
  );
  return interpretTurtle(
    word,
    angleDegrees: species.angle,
    step: species.step,
    width: species.width,
    leafSize: species.leafSize,
    bloomSize: species.bloomSize,
  );
}

/// Paint one L-system plant with its root at [at].
void paintFlora(
  Canvas canvas,
  Offset at, {
  required FloraKind kind,
  required int seed,
  required double height,
  FloraColors colors = FloraColors.woodland,
  bool winter = false,
  bool shadow = true,
}) {
  if (kind == FloraKind.potted) {
    _paintPot(canvas, at, height, colors);
    at = at + Offset(0, -height * 0.18);
    height *= 0.82;
  }

  final mesh = growFlora(kind: kind, seed: seed, root: at, height: height);
  if (mesh.isEmpty) return;

  if (shadow) {
    canvas.drawOval(
      Rect.fromCenter(
        center: at + Offset(height * 0.08, height * 0.04),
        width: height * 0.7,
        height: height * 0.22,
      ),
      Paint()..color = colors.shadow,
    );
  }

  final species = floraSpecies(kind);
  final bark = kind == FloraKind.cactus || kind == FloraKind.grass
      ? colors.leafDark
      : colors.bark;
  final maxStroke = math.max(
    1.1,
    height * (kind == FloraKind.cactus ? 0.16 : 0.09),
  );
  for (final segment in mesh.segments) {
    canvas.drawLine(
      segment.start,
      segment.end,
      Paint()
        ..color = Color.lerp(bark, colors.leafDark, segment.depth * 0.12)!
        ..strokeWidth = segment.width.clamp(0.7, maxStroke)
        ..strokeCap = StrokeCap.round,
    );
  }

  final leaf = winter
      ? Color.lerp(colors.leaf, colors.snow, 0.45)!
      : colors.leaf;
  final leafDark = winter
      ? Color.lerp(colors.leafDark, colors.snow, 0.35)!
      : colors.leafDark;
  final maxLeaf = math.max(2.4, height * 0.2);
  for (var i = 0; i < mesh.leaves.length; i++) {
    final item = mesh.leaves[i];
    final size = item.size.clamp(1.8, maxLeaf);
    canvas.save();
    canvas.translate(item.at.dx, item.at.dy);
    canvas.rotate(item.heading + math.pi / 2);
    if (species.needleLeaves) {
      canvas.drawPath(
        Path()
          ..moveTo(0, -size)
          ..lineTo(-size * 0.42, size * 0.38)
          ..lineTo(size * 0.42, size * 0.38)
          ..close(),
        Paint()..color = i.isEven ? leaf : leafDark,
      );
    } else {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: size * 1.2,
          height: size * 1.65,
        ),
        Paint()..color = i.isEven ? leaf : leafDark,
      );
    }
    canvas.restore();
  }

  if (winter) {
    for (final item in mesh.leaves.take(6)) {
      canvas.drawCircle(
        item.at + const Offset(0, -1),
        math.max(1.0, item.size * 0.28),
        Paint()..color = colors.snow,
      );
    }
  }

  final maxBloom = math.max(2.0, height * 0.14);
  for (final bloom in mesh.blooms) {
    final size = bloom.size.clamp(1.2, maxBloom);
    canvas.drawCircle(bloom.at, size, Paint()..color = colors.bloom);
    canvas.drawCircle(
      bloom.at,
      size * 0.38,
      Paint()..color = const Color(0xFFF4EFE4),
    );
  }
}

void _paintPot(Canvas canvas, Offset at, double height, FloraColors colors) {
  final pot = Rect.fromCenter(
    center: at + Offset(0, -height * 0.08),
    width: height * 0.34,
    height: height * 0.22,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(pot, const Radius.circular(2)),
    Paint()..color = colors.pot,
  );
}

/// Clear grown-plant cache. Tests use this to isolate cases.
void clearFloraCache() => _meshCache.clear();
