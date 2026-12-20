import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:triebwerk/triebwerk.dart';

class WorldScreen extends StatefulWidget {
  const WorldScreen({super.key});

  @override
  State<WorldScreen> createState() => _WorldScreenState();
}

class _WorldScreenState extends State<WorldScreen>
    with SingleTickerProviderStateMixin {
  final _seedField = TextEditingController(text: '7');
  late final Ticker _ticker;
  int _seed = 7;
  int _minute = 8 * 60;
  WorldEra _era = WorldEra.modern;
  MapLocation? _selected;
  double _seconds = 0;

  MapWorld get _world => generateTerrainWorld(_seed);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      setState(() => _seconds = elapsed.inMilliseconds / 1000);
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seedField.dispose();
    super.dispose();
  }

  void _applySeed(String raw) {
    final parsed = int.tryParse(raw.trim());
    if (parsed == null) return;
    setState(() {
      _seed = parsed;
      _selected = null;
    });
  }

  void _tapMap(Offset local, Size size) {
    final world = _world;
    MapLocation? best;
    var bestDist = 28.0;
    for (final location in world.locations) {
      final at = Offset(location.dx * size.width, location.dy * size.height);
      final dist = (at - local).distance;
      if (dist < bestDist) {
        bestDist = dist;
        best = location;
      }
    }
    setState(() => _selected = best);
  }

  @override
  Widget build(BuildContext context) {
    final world = _world;
    return Scaffold(
      appBar: AppBar(title: Text(world.title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 120,
                  child: TextField(
                    controller: _seedField,
                    decoration: const InputDecoration(
                      labelText: 'Seed',
                      isDense: true,
                    ),
                    keyboardType: TextInputType.number,
                    onSubmitted: _applySeed,
                  ),
                ),
                FilledButton(
                  onPressed: () => _applySeed(_seedField.text),
                  child: const Text('Rebuild'),
                ),
                DropdownButton<WorldEra>(
                  value: _era,
                  onChanged: (era) {
                    if (era != null) setState(() => _era = era);
                  },
                  items: [
                    for (final era in WorldEra.values)
                      DropdownMenuItem(value: era, child: Text(era.label)),
                  ],
                ),
                Text(_clockLabel(_minute)),
                SizedBox(
                  width: 220,
                  child: Slider(
                    value: _minute.toDouble(),
                    min: 0,
                    max: 1439,
                    onChanged: (value) =>
                        setState(() => _minute = value.round()),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = Size(constraints.maxWidth, constraints.maxHeight);
                return GestureDetector(
                  onTapDown: (details) => _tapMap(details.localPosition, size),
                  child: CustomPaint(
                    size: size,
                    painter: WorldMapPainter(
                      world: world,
                      seconds: _seconds,
                      minute: _minute,
                      era: _era,
                      hereId: _selected?.id ?? world.startLocationId,
                    ),
                  ),
                );
              },
            ),
          ),
          Material(
            elevation: 2,
            child: ListTile(
              title: Text(_selected?.displayName ?? world.shortName),
              subtitle: Text(
                _selected?.description ??
                    '${world.blurb} Tap a pin to inspect a location.',
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _clockLabel(int minute) {
    final h = (minute ~/ 60).toString().padLeft(2, '0');
    final m = (minute % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }
}
