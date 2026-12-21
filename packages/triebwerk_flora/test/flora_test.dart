import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:triebwerk_flora/triebwerk_flora.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the same seed rewrites the same plant string', () {
    final species = floraSpecies(FloraKind.broadleaf);
    expect(
      rewriteLSystem(species.system, 11),
      rewriteLSystem(species.system, 11),
    );
    expect(
      rewriteLSystem(species.system, 11),
      isNot(rewriteLSystem(species.system, 12)),
    );
  });

  test('every flora kind grows drawable geometry', () {
    clearFloraCache();
    for (final kind in FloraKind.values) {
      final mesh = growFlora(
        kind: kind,
        seed: 7,
        root: const ui.Offset(20, 40),
        height: 24,
      );
      expect(mesh.isEmpty, isFalse, reason: kind.name);
      expect(mesh.segments, isNotEmpty, reason: kind.name);
    }
  });

  test('grown plants stay near the requested height', () {
    final mesh = growFlora(
      kind: FloraKind.pine,
      seed: 3,
      root: const ui.Offset(0, 0),
      height: 20,
    );
    var minY = 0.0;
    var maxY = 0.0;
    void include(double y) {
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }

    for (final segment in mesh.segments) {
      include(segment.start.dy);
      include(segment.end.dy);
    }
    for (final leaf in mesh.leaves) {
      include(leaf.at.dy - leaf.size);
      include(leaf.at.dy + leaf.size);
    }
    expect(maxY, closeTo(0, 0.6));
    expect(minY, closeTo(-20, 0.6));
  });

  test('paintFlora draws every kind', () async {
    for (final kind in FloraKind.values) {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      paintFlora(
        canvas,
        const ui.Offset(40, 70),
        kind: kind,
        seed: 4,
        height: 36,
        winter: kind == FloraKind.pine,
      );
      final picture = recorder.endRecording();
      final image = await picture.toImage(80, 80);
      picture.dispose();
      expect(image.width, 80);
      image.dispose();
    }
  });
}
