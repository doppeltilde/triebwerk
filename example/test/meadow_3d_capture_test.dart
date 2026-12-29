// Renders the 3D meadow world headlessly and writes a PNG, so the
// scene can be verified without launching the app. Needs a GPU context
// and shader bundles the test process can parse:
//   flutter test --enable-impeller --enable-flutter-gpu \
//     test/meadow_3d_capture_test.dart
// Skips cleanly when no Impeller context is available. Note: under
// `flutter test` this SDK refuses to parse app shader bundles ("must be
// compiled by a compatible impellerc"), so on such setups the test
// cannot render — run the app itself to see the scene
// (`flutter run -d macos`, Flutter GPU is enabled in the macOS plist).
@TestOn('vm')
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_scene/scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triebwerk_example/meadow_3d_world.dart';
import 'package:vector_math/vector_math.dart' as vm;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // A Flutter app installs the GPU backend at startup; a test must do
  // it by hand before any Scene is constructed.
  FlutterScene.ensureInitialized();

  // Probe outside the test so the static load it starts runs in real
  // time, like flutter_scene's own GPU tests do.
  var hasGpu = true;
  try {
    Scene().dispose();
  } catch (_) {
    hasGpu = false;
  }

  test('renders the meadow world to a PNG', () async {
    if (!hasGpu) {
      markTestSkipped('No Impeller GPU context');
      return;
    }
    await Scene.preload();
    final scene = Scene();
    addTearDown(scene.dispose);
    setupMeadowSkyAndSun(scene);
    final content = Node();
    scene.add(content);
    buildMeadowWorld(content, 7);

    const width = 1280.0;
    const height = 720.0;
    const out = '/tmp/meadow_3d_capture.png';
    for (var frame = 0; frame < 6; frame++) {
      // Let GPU work (the sky bake, shadow maps) settle between frames.
      await Future<void>.delayed(const Duration(milliseconds: 120));
      final recorder = ui.PictureRecorder();
      scene.render(
        PerspectiveCamera(
          position: vm.Vector3(8, 16, 44),
          target: vm.Vector3(0, 3, -6),
        ),
        ui.Canvas(recorder),
        viewport: const ui.Rect.fromLTWH(0, 0, width, height),
        pixelRatio: 1.0,
      );
      final picture = recorder.endRecording();
      if (frame == 5) {
        final image = await picture.toImage(width.toInt(), height.toInt());
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(out).writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
        // ignore: avoid_print
        print('wrote $out');
      }
      picture.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
