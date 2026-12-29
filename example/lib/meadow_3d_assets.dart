/// Actual asset files for the 3D meadow: the reference's sculpted GLB
/// rocks (`assets/models/rocks.glb`, `scree.glb` — MIT, see
/// assets/ATTRIBUTION.md; converted to `.fsceneb` by the build hook and
/// loaded by source path) and its painted `life.png` sprite sheet, plus
/// the meadow's own painted textures as PNG files under
/// `assets/textures/meadow/` (see [MeadowTextures]).
library;

import 'package:flutter_scene/scene.dart';

/// The GLB rock library and sprite textures. Call [preload] after the
/// engine is initialized, before building the world; placements then
/// clone prototypes with [instanceRock] / [instancePebble].
abstract final class MeadowAssets {
  static bool _ready = false;
  static Texture2D? _life;
  static final Map<String, Node> _rocks = {};
  static final Map<String, Node> _pebbles = {};

  /// The reference's painted life.png sheet (butterflies, leaves,
  /// feathers) — null when the asset is unavailable.
  static Texture2D? get life => _life;

  static Future<void> preload() async {
    if (_ready) return;
    _ready = true;
    try {
      _life = await Texture2D.fromAsset('assets/textures/life.png');
    } catch (_) {
      _life = null; // sprites are optional; the meadow renders without them
    }
    await _loadLibrary('assets/models/rocks.glb', _rocks, const [
      'Near0', 'Near1', 'Near2', 'Near3', 'Near4', 'Near5',
      'Great0', 'Great1', 'Great2', 'Great3', 'Great4', 'Great5',
      'Stone0', 'Stone1', 'Stone2', 'Stone3', 'Stone4', 'Stone5',
    ]);
    await _loadLibrary('assets/models/scree.glb', _pebbles, const [
      'Pebble0', 'Pebble1', 'Pebble2', 'Pebble3', 'Pebble4', 'Pebble5',
    ]);
  }

  static Future<void> _loadLibrary(
    String sourcePath,
    Map<String, Node> into,
    List<String> names,
  ) async {
    try {
      final root = await loadScene(sourcePath);
      for (final name in names) {
        final node = root.getChildByName(name);
        if (node != null) {
          node.detach();
          into[name] = node;
        }
      }
    } catch (_) {
      // Assets unavailable; the procedural fallbacks take over.
    }
  }

  /// One placed instance of a named GLB rock, reskinned with [material].
  /// The GLB's COLOR_0 attribute is channel data for the original custom
  /// shaders, not paint — use a material with `vertexColorWeight = 0`.
  /// Returns null when the library did not load (procedural fallback).
  static Node? instanceRock(String name, Material material) =>
      _instance(_rocks, name, material);

  /// One placed instance of a named GLB pebble from scree.glb.
  static Node? instancePebble(String name, Material material) =>
      _instance(_pebbles, name, material);

  static Node? _instance(
    Map<String, Node> library,
    String name,
    Material material,
  ) {
    final prototype = library[name];
    if (prototype == null) return null;
    final node = prototype.clone();
    for (final meshNode in node.meshNodes) {
      final mesh = meshNode.mesh;
      if (mesh != null) {
        for (final primitive in mesh.primitives) {
          primitive.material = material;
        }
      }
    }
    return node;
  }
}
