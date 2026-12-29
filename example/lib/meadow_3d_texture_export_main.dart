/// One-off tool: paints the meadow's textures and writes them as PNG
/// files (to the sandbox temp directory), so they live in
/// assets/textures/meadow/ as actual image files that the app loads with
/// Texture2D.fromAsset — and that can be edited in any image editor.
///
/// Run: flutter run -d macos -t lib/meadow_3d_texture_export_main.dart
/// Then copy from the container temp into example/assets/textures/meadow/.
library;

import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_scene/scene.dart';

import 'meadow_3d_textures.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterScene.ensureInitialized();
  await Scene.preload();
  final pngs = await MeadowTextures.paintPngs();
  final out = Directory('${Directory.systemTemp.path}/meadow_textures')
    ..createSync(recursive: true);
  for (final e in pngs.entries) {
    File('${out.path}/${e.key}').writeAsBytesSync(e.value);
    // ignore: avoid_print
    print('exported ${e.key} (${e.value.length} bytes)');
  }
  // ignore: avoid_print
  print('textures written to ${out.path}');
  exit(0);
}
