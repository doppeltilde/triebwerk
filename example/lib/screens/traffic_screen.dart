import 'dart:convert';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:triebwerk/triebwerk.dart';

class TrafficScreen extends StatefulWidget {
  const TrafficScreen({super.key});

  @override
  State<TrafficScreen> createState() => _TrafficScreenState();
}

class _TrafficScreenState extends State<TrafficScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Simulation? _sim;
  Camera? _camera;
  bool _paused = false;
  bool _lights = true;
  Duration _last = Duration.zero;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
    _load();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final raw = await rootBundle.loadString('assets/maps/sample.json');
      final map = MapData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      final sim = Simulation(
        map,
        seed: 3,
        config: const SimConfig(lights: true, lightPeriod: 5),
      );
      final camera = Camera()
        ..boundsMin = map.boundsMin
        ..boundsMax = map.boundsMax;
      if (!mounted) return;
      setState(() {
        _sim = sim;
        _camera = camera;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = '$error');
    }
  }

  void _tick(Duration elapsed) {
    final sim = _sim;
    if (sim == null || _paused) {
      _last = elapsed;
      return;
    }
    final dt = _last == Duration.zero
        ? 0.016
        : (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    sim.update(dt.clamp(0, 0.05));
    if (mounted) setState(() {});
  }

  void _toggleLights() {
    final sim = _sim;
    if (sim == null) return;
    setState(() {
      _lights = !_lights;
      // SimConfig is immutable, so rebuild the simulation with the new flag.
      _sim = Simulation(
        sim.map,
        seed: 3,
        config: SimConfig(lights: _lights, lightPeriod: 5),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final sim = _sim;
    final camera = _camera;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Traffic'),
        actions: [
          IconButton(
            tooltip: _paused ? 'Play' : 'Pause',
            onPressed: () => setState(() => _paused = !_paused),
            icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
          ),
          IconButton(
            tooltip: _lights ? 'Lights on' : 'Lights off',
            onPressed: _toggleLights,
            icon: Icon(_lights ? Icons.traffic : Icons.traffic_outlined),
          ),
        ],
      ),
      body: _error != null
          ? Center(child: Text(_error!))
          : sim == null || camera == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      camera.fit(constraints.maxWidth, constraints.maxHeight);
                      return CustomPaint(
                        size: Size(constraints.maxWidth, constraints.maxHeight),
                        painter: _TrafficPainter(sim: sim, camera: camera),
                      );
                    },
                  ),
                ),
                ListTile(
                  title: Text(
                    '${sim.cars.where((car) => car.active).length} cars',
                  ),
                  subtitle: Text(
                    _lights
                        ? 'Junctions use the light cycle. Pause or toggle lights.'
                        : 'Lights are off. Cars still reserve junctions.',
                  ),
                ),
              ],
            ),
    );
  }
}

class _TrafficPainter extends CustomPainter {
  const _TrafficPainter({required this.sim, required this.camera});

  final Simulation sim;
  final Camera camera;

  @override
  void paint(Canvas canvas, Size size) {
    sim.render(CanvasRenderer(canvas), camera);
  }

  @override
  bool shouldRepaint(covariant _TrafficPainter oldDelegate) => true;
}
