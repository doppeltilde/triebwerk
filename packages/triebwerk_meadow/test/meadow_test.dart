import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:triebwerk_meadow/triebwerk_meadow.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the same seed rebuilds the same meadow', () {
    final a = generateMeadow(42);
    final b = generateMeadow(42);
    expect(a.trees.length, b.trees.length);
    expect(a.trees.first.x, b.trees.first.x);
    expect(a.trees.first.kind, b.trees.first.kind);
    expect(a.trees.first.masses.length, b.trees.first.masses.length);
    expect(a.rocks.length, b.rocks.length);
    expect(a.rocks.first.polygon.length, b.rocks.first.polygon.length);
    expect(a.tufts.length, b.tufts.length);
    expect(a.tufts.first.blades.length, b.tufts.first.blades.length);
    expect(a.clouds.length, b.clouds.length);
    expect(a.petals.first.x, b.petals.first.x);
    expect(a.ground, b.ground);
  });

  test('a different seed grows a different meadow', () {
    final a = generateMeadow(42);
    final b = generateMeadow(43);
    final sameX = a.trees.length == b.trees.length &&
        a.trees.first.x == b.trees.first.x;
    expect(sameX, isFalse);
  });

  test('the land is a flat clearing inside rolling hills', () {
    expect(meadowLandHeight(0, 0), 0);
    expect(meadowLandHeight(10, -18), 0);
    // The far ridge stands well above the clearing.
    expect(meadowLandHeight(130, 0), greaterThan(5));
    // The path meanders, but deterministically.
    expect(meadowPathX(0), closeTo(2.86, 0.01));
    expect(meadowPathX(0), meadowPathX(0));
  });

  test('soil gathers on the path and turf wins away from it', () {
    final path = meadowPathX(-18);
    expect(meadowSoilAt(path, -18), greaterThan(0));
    expect(meadowSoilAt(30, -18), lessThan(0));
  });

  test('shade is the paint cooled toward teal', () {
    const air = MeadowAir.anime;
    expect(air.shade.b, greaterThan(air.shade.r));
    final paint = MeadowRgb.hex('#569E40');
    final lit = air.sunlit(paint, 1.0);
    final shaded = air.sunlit(paint, 0.0);
    expect(lit.r, closeTo(paint.r * air.sunTint.r, 0.0001));
    expect(shaded.b, closeTo(paint.b * air.shade.b, 0.0001));
    // A face turned to the sun stands in full light.
    final (sx, sy) = air.sunDirection;
    expect(air.lightOn(sx, sy), closeTo(1.0, 0.0001));
    expect(air.lightOn(-sx, -sy), closeTo(0.0, 0.0001));
  });

  test('grass blades stand on the golden angle spiral', () {
    final rng = MeadowRng(7);
    final tuft = meadowGenerateTuft(rng, 3, 0);
    expect(tuft.blades.length, 7);
    expect(
      tuft.blades[1].angle - tuft.blades[0].angle,
      closeTo(meadowGoldenAngle, 0.0001),
    );
    // The spiral walks outward: each foot farther than the last.
    for (var i = 1; i < tuft.blades.length; i++) {
      expect(tuft.blades[i].radius, greaterThan(tuft.blades[i - 1].radius));
    }
    // The same seed grows the same tuft.
    final again = meadowGenerateTuft(MeadowRng(7), 3, 0);
    expect(again.turn, tuft.turn);
    expect(again.blades.first.height, tuft.blades.first.height);
  });

  test('the wind pushes blades and gusts stay in range', () {
    final (dx, dy) = meadowWindPush(4, 2.5, 0.3);
    expect(dx, isNot(0));
    expect(dy, isNot(0));
    for (var t = 0.0; t < 10; t += 0.5) {
      final gust = meadowGustAt(4, t);
      expect(gust, inInclusiveRange(0, 1));
    }
  });

  test('every tree kind grows a crown and a trunk', () {
    for (final kind in MeadowTreeKind.values) {
      final masses = meadowCrownMasses(kind);
      expect(masses, isNotEmpty, reason: kind.name);
      final tree = meadowGenerateTree(
        MeadowRng(11),
        kind: kind,
        x: 5,
        groundY: 0,
      );
      expect(tree.masses, isNotEmpty);
      expect(tree.leaves.length, tree.masses.length);
      expect(tree.trunk.length, greaterThan(3));
      expect(tree.crownTop, greaterThan(2));
      expect(tree.crownReach, greaterThan(0.5));
    }
    // The conifer grows its tiers; the birch stands slimmer than the oak.
    expect(
      meadowCrownMasses(MeadowTreeKind.conifer).length,
      greaterThan(20),
    );
    expect(meadowGirth[MeadowTreeKind.birch.index], lessThan(meadowGirth[0]));
  });

  test('the same seed grows the same tree', () {
    final a = meadowGenerateTree(
      MeadowRng(5),
      kind: MeadowTreeKind.broad,
      x: 1,
      groundY: 0,
      size: 1.1,
      turn: 0.7,
    );
    final b = meadowGenerateTree(
      MeadowRng(5),
      kind: MeadowTreeKind.broad,
      x: 1,
      groundY: 0,
      size: 1.1,
      turn: 0.7,
    );
    expect(a.masses.length, b.masses.length);
    expect(a.masses.first, b.masses.first);
    expect(a.leaves.first.length, b.leaves.first.length);
    expect(a.trunk.length, b.trunk.length);
    expect(a.tint, b.tint);
  });

  test('rocks are cut by planes and moss grows where stone faces up', () {
    final rock = meadowGenerateRock(
      MeadowRng(3),
      x: 2,
      groundY: 0,
      r: 1.5,
      h: 0.9,
    );
    expect(rock.polygon.length, greaterThanOrEqualTo(3));
    for (final p in rock.polygon) {
      expect(p.dx.abs(), lessThanOrEqualTo(1.5 * 1.26));
      expect(p.dy, lessThanOrEqualTo(0.9 * 1.26));
      expect(p.dy, greaterThanOrEqualTo(-0.51));
    }
    expect(rock.moss, isNotEmpty);
    expect(rock.strata, isNotEmpty);
    // The same seed cuts the same rock.
    final again = meadowGenerateRock(
      MeadowRng(3),
      x: 2,
      groundY: 0,
      r: 1.5,
      h: 0.9,
    );
    expect(again.polygon.length, rock.polygon.length);
    expect(again.polygon.first, rock.polygon.first);
  });

  test('the scene stands trees and rocks on the ground', () {
    final scene = generateMeadow(9);
    expect(scene.trees, isNotEmpty);
    expect(scene.rocks, isNotEmpty);
    expect(scene.bushes, isNotEmpty);
    expect(scene.flowers, isNotEmpty);
    expect(scene.tufts, isNotEmpty);
    expect(scene.foregroundTufts, isNotEmpty);
    expect(scene.clouds, isNotEmpty);
    // The middle of the view is the flat clearing.
    expect(scene.groundAt(scene.width / 2), closeTo(0, 0.001));
    for (final tree in scene.trees) {
      expect(tree.groundY, closeTo(scene.groundAt(tree.x) - 0.05, 0.001));
    }
    // A crown shades the grass beneath it.
    final tree = scene.trees.first;
    expect(scene.shadeAt(tree.x), lessThan(1.0));
    expect(scene.shadeAt(tree.x), greaterThan(0.0));
  });

  test('clouds drift and stay in the sky', () {
    final clouds = meadowGenerateClouds(
      MeadowRng(2),
      width: 100,
      height: 20,
    );
    expect(clouds, isNotEmpty);
    for (final cloud in clouds) {
      expect(cloud.puffs, isNotEmpty);
      expect(cloud.y, inInclusiveRange(0, 20));
    }
  });

  test('the painter covers the whole picture', () async {
    final scene = generateMeadow(7);
    final recorder = ui.PictureRecorder();
    paintMeadow(ui.Canvas(recorder), const ui.Size(1280, 720), scene, time: 1.5);
    final picture = recorder.endRecording();
    expect(picture, isNotNull);
    final image = await picture.toImage(1280, 720);
    expect(image.width, 1280);
    expect(image.height, 720);
    picture.dispose();
    image.dispose();
    // A still frame paints too.
    final still = ui.PictureRecorder();
    paintMeadow(
      ui.Canvas(still),
      const ui.Size(800, 450),
      generateMeadow(7),
    );
    final stillPicture = still.endRecording();
    expect(stillPicture, isNotNull);
    stillPicture.dispose();
  });
}
