import 'package:flutter_scene/scene.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../meadow_3d_assets.dart';
import '../meadow_3d_textures.dart';
import '../meadow_3d_world.dart';

/// The meadow as a realtime 3D scene with flutter_scene (fscene.dev).
///
/// The same [generateMeadow] seed that paints the 2D side view builds
/// this world — see [meadow_3d_world.dart]. Drag to orbit, scroll to
/// dolly, and use the dice for a new seed.
class Meadow3DScreen extends StatefulWidget {
  const Meadow3DScreen({super.key});

  @override
  State<Meadow3DScreen> createState() => _Meadow3DScreenState();
}

class _Meadow3DScreenState extends State<Meadow3DScreen> {
  late final Scene _scene;
  late final Node _content;
  OrbitCameraController? _controller;
  var _seed = 7;
  var _ready = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _scene = Scene();
    _content = Node();
    _init();
  }

  Future<void> _init() async {
    try {
      // Geometry and materials touch the shader bundle, so build only
      // after the engine's static resources are up.
      await Scene.preload();
      if (!mounted) return;
      await MeadowTextures.preload();
      await MeadowAssets.preload();
    setupMeadowSkyAndSun(_scene);
      setupMeadowEffects(_scene);
      final cameraNode = buildMeadowCameraNode();
      final controller = OrbitCameraController(
        target: vm.Vector3(0, 3, -6),
        distance: 42,
        azimuth: 0.1,
        polar: 0.20,
        minDistance: 6,
        maxDistance: 150,
      );
      cameraNode.addComponent(controller);
      _scene.add(cameraNode);
      _controller = controller;
      _scene.add(_content);
      await buildMeadowWorld(_content, _seed);
      setState(() => _ready = true);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meadow 3D'),
        actions: [
          IconButton(
            tooltip: 'New seed',
            onPressed: _ready
                ? () async {
                    setState(() => _seed += 1);
                    await buildMeadowWorld(_content, _seed);
                  }
                : null,
            icon: const Icon(Icons.casino_outlined),
          ),
        ],
      ),
      body: error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Flutter Scene failed to start:\n$error'),
              ),
            )
          : !_ready
              ? const Center(child: CircularProgressIndicator())
              : CameraControls(
                  controller: _controller!,
                  child: SceneView(
                    _scene,
                    errorBuilder: (context, error, retry) => Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Render error:\n$error'),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: retry,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }
}
