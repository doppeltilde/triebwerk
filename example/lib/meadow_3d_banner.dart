import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'meadow_3d_assets.dart';
import 'meadow_3d_textures.dart';
import 'meadow_3d_world.dart';

/// Renders candidate 3D meadow banners offscreen and writes PNGs to
/// [outDir], then exits the process.
///
/// This runs inside the app (via `flutter run -t
/// lib/meadow_3d_banner_main.dart`) because the `flutter test` harness
/// cannot parse app shader bundles in this SDK — only a real app run
/// gets a GPU context that loads them. The window shows a status line
/// while rendering and closes itself when done.
Future<void> renderMeadow3DBanners() async {
  // A status window, so the run is not a mysterious black square.
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: Text(
          'Rendering 3D meadow banners…\nthis window closes itself when done',
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );

  try {
    WidgetsFlutterBinding.ensureInitialized();
    FlutterScene.ensureInitialized();
    // ignore: avoid_print
    print('banner: initializing engine resources…');
    await Scene.preload();
    // ignore: avoid_print
    print('banner: engine ready');

    // The macOS app sandbox forbids writing to arbitrary paths like
    // /tmp (even into directories that already exist); the container's
    // own temp directory is always writable.
    final out = Directory('${Directory.systemTemp.path}/meadow3d_banners')
      ..createSync(recursive: true);
    // ignore: avoid_print
    print('banner: writing to ${out.path}');

    const width = 1280.0;
    const height = 720.0;
    final cameras = <String, (vm.Vector3, vm.Vector3)>{
      'wide': (vm.Vector3(8, 16, 44), vm.Vector3(0, 3, -6)),
      'low': (vm.Vector3(16, 9, 36), vm.Vector3(0, 4, -10)),
    };

    for (final seed in [7, 19, 42]) {
      final scene = Scene();
      await MeadowTextures.preload();
      await MeadowAssets.preload();
      setupMeadowSkyAndSun(scene);
      setupMeadowEffects(scene);
      final content = Node();
      scene.add(content);
      await buildMeadowWorld(content, seed);
      // ignore: avoid_print
      print('banner: seed $seed world built');

      for (final entry in cameras.entries) {
        final (position, target) = entry.value;
        // One persistent camera per shot: shadow maps and AO/SSR history
        // key off the camera, so a fresh camera every frame never lets
        // them converge.
        final camera = PerspectiveCamera(position: position, target: target);
        for (var frame = 0; frame < 10; frame++) {
          // Let GPU work (sky bake, shadow maps, AO/SSR history) settle.
          await Future<void>.delayed(const Duration(milliseconds: 180));
          final recorder = ui.PictureRecorder();
          scene.render(
            camera,
            ui.Canvas(recorder),
            viewport: const ui.Rect.fromLTWH(0, 0, width, height),
            pixelRatio: 1.0,
          );
          final picture = recorder.endRecording();
          if (frame == 9) {
            final image = await picture.toImage(width.toInt(), height.toInt());
            final bytes =
                await image.toByteData(format: ui.ImageByteFormat.png);
            final file = File('${out.path}/seed${seed}_${entry.key}.png');
            file.writeAsBytesSync(bytes!.buffer.asUint8List());
            // ignore: avoid_print
            print('banner: wrote ${file.path} (${bytes.lengthInBytes} bytes)');
            image.dispose();
          }
          picture.dispose();
        }
      }
      scene.dispose();
    }
    // ignore: avoid_print
    print('banner: all banners written to ${out.path}');
    exit(0);
  } catch (error, stack) {
    // ignore: avoid_print
    print('banner: FAILED: $error');
    // ignore: avoid_print
    print(stack.toString().split('\n').take(12).join('\n'));
    exit(1);
  }
}
