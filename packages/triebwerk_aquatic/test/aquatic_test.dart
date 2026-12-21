import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:triebwerk_aquatic/triebwerk_aquatic.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the same seed rebuilds the same ocean and rivers', () {
    clearAquaticCache();
    final a = generateWaterBodies(42);
    final b = generateWaterBodies(42);
    expect(a.ocean, b.ocean);
    expect(a.rivers.length, b.rivers.length);
    expect(a.oceanSide, 42 % 4);
  });

  test('an ocean edge exists and the inland center stays dry', () {
    final bodies = generateWaterBodies(7);
    expect(bodies.ocean.contains(true), isTrue);
    expect(bodies.inOcean(0.5, 0.5), isFalse);
  });

  test('rivers follow the flow field and lakes stay off the ocean', () {
    final bodies = generateWaterBodies(19);
    expect(bodies.rivers, isNotEmpty);
    for (final river in bodies.rivers) {
      expect(river.points.length, greaterThan(4));
    }
    for (final lake in bodies.lakes) {
      expect(bodies.inOcean(lake.center.dx, lake.center.dy), isFalse);
    }
  });

  test('shallow water keeps land dry and moves water', () {
    final bodies = generateWaterBodies(11);
    final sim = createWaterSimulation(bodies);
    final before = List<double>.from(sim.depth);
    sim.step(0.08);
    for (var i = 0; i < sim.land.length; i++) {
      if (sim.land[i]) expect(sim.depth[i], 0);
    }
    expect(sim.depth, isNot(before));
  });

  test('surface and paint cover the map', () async {
    final bodies = generateWaterBodies(3);
    final surface = generateWaterSurface(bodies, seconds: 1.2);
    expect(surface.shoreline, isNotEmpty);
    expect(surface.waves, isNotEmpty);
    final recorder = ui.PictureRecorder();
    paintAquatic(
      ui.Canvas(recorder),
      const ui.Size(320, 200),
      bodies,
      seconds: 1.2,
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(320, 200);
    picture.dispose();
    expect(image.width, 320);
    image.dispose();
  });
}
