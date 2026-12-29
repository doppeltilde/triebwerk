import 'package:material_ui/material_ui.dart';

import 'screens/aquatic_screen.dart';
import 'screens/flora_screen.dart';
import 'screens/meadow_3d_screen.dart';
import 'screens/meadow_screen.dart';
import 'screens/session_screen.dart';
import 'screens/sheet_screen.dart';
import 'screens/traffic_screen.dart';
import 'screens/walk_screen.dart';
import 'screens/world_screen.dart';

void main() {
  runApp(const TriebwerkExampleApp());
}

class TriebwerkExampleApp extends StatelessWidget {
  const TriebwerkExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Triebwerk Example',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2F6F4E)),
        useMaterial3: true,
      ),
      home: const PlaygroundHome(),
    );
  }
}

class PlaygroundHome extends StatelessWidget {
  const PlaygroundHome({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Triebwerk playground')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Test the full engine or one module at a time.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'This app imports package:triebwerk/triebwerk.dart. '
            'A host can instead depend on triebwerk_narrative_session, '
            'triebwerk_narrative_actors, triebwerk_npc_sheet, '
            'triebwerk_flora, triebwerk_aquatic, triebwerk_meadow, '
            'triebwerk_world_map, or '
            'triebwerk_traffic_sim and import only that module.',
          ),
          const SizedBox(height: 20),
          _ModuleCard(
            title: 'World map',
            module: 'triebwerk_world_map',
            detail:
                'Seed a continent, switch era, tap a location, and watch the clock.',
            onOpen: () => _open(context, const WorldScreen()),
          ),
          _ModuleCard(
            title: 'Narrative session',
            module: 'triebwerk_narrative_session',
            detail:
                'Travel, wait, talk, buy a key, and save or restore a session.',
            onOpen: () => _open(context, const SessionScreen()),
          ),
          _ModuleCard(
            title: 'Walk and actors',
            module: 'triebwerk_narrative_actors',
            detail: 'Tap a room with walls. The walker paths around obstacles.',
            onOpen: () => _open(context, const WalkScreen()),
          ),
          _ModuleCard(
            title: 'NPC sheet',
            module: 'triebwerk_npc_sheet',
            detail: 'Inspect the clothed character sheet lineup.',
            onOpen: () => _open(context, const SheetScreen()),
          ),
          _ModuleCard(
            title: 'Flora',
            module: 'triebwerk_flora',
            detail: 'Grow L-system trees, grass, flowers, and potted plants.',
            onOpen: () => _open(context, const FloraScreen()),
          ),
          _ModuleCard(
            title: 'Aquatic',
            module: 'triebwerk_aquatic',
            detail: 'See the generated ocean, lakes, and rivers.',
            onOpen: () => _open(context, const AquaticScreen()),
          ),
          _ModuleCard(
            title: 'Meadow',
            module: 'triebwerk_meadow',
            detail: 'Watch an anime meadow grow: grass, trees, rocks, and sky.',
            onOpen: () => _open(context, const MeadowScreen()),
          ),
          _ModuleCard(
            title: 'Meadow 3D',
            module: 'triebwerk_meadow + flutter_scene',
            detail:
                'The same seed as a realtime 3D world on fscene.dev. Drag to orbit.',
            onOpen: () => _open(context, const Meadow3DScreen()),
          ),
          _ModuleCard(
            title: 'Traffic',
            module: 'triebwerk_traffic_sim',
            detail:
                'Run the sample road graph, toggle lights, and pause the sim.',
            onOpen: () => _open(context, const TrafficScreen()),
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.title,
    required this.module,
    required this.detail,
    required this.onOpen,
  });

  final String title;
  final String module;
  final String detail;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        title: Text(title),
        subtitle: Text('$module\n$detail'),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: onOpen,
      ),
    );
  }
}
