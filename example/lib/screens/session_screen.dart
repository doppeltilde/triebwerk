import 'package:material_ui/material_ui.dart';
import 'package:triebwerk/triebwerk.dart';

import '../demo_catalog.dart';

class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key});

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  late GameSession _session;
  String? _save;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    _session = GameSession(catalog: buildDemoCatalog(), placeId: 'square');
  }

  void _refresh([String? error]) {
    setState(() {});
    if (error != null && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final place = _session.place;
    final people = _session.npcsHere();
    return Scaffold(
      appBar: AppBar(
        title: Text(place.name),
        actions: [
          IconButton(
            tooltip: 'Reset',
            onPressed: () {
              _reset();
              _refresh();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            _session.clock.label,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            '${_session.clock.season} · ${_session.clock.phase} · ${_session.weather()}',
          ),
          const SizedBox(height: 8),
          Text(place.description),
          const SizedBox(height: 16),
          Text('Go', style: Theme.of(context).textTheme.titleSmall),
          Wrap(
            spacing: 8,
            children: [
              for (final link in place.links)
                FilledButton.tonal(
                  onPressed: () => _refresh(_session.travel(link.to)),
                  child: Text('${link.label} · ${link.minutes} min'),
                ),
              OutlinedButton(
                onPressed: () => _refresh(_session.back()),
                child: const Text('Back'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Time', style: Theme.of(context).textTheme.titleSmall),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => _refresh(_session.waitFor(30)),
                child: const Text('Wait 30 min'),
              ),
              OutlinedButton(
                onPressed: () => _refresh(_session.waitFor(120)),
                child: const Text('Wait 2 hours'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Here', style: Theme.of(context).textTheme.titleSmall),
          for (final object in _session.objectsHere())
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(object.name),
              subtitle: Text(object.idle),
              trailing: FilledButton(
                onPressed: () {
                  _session.interact(object.id);
                  _refresh();
                },
                child: const Text('Use'),
              ),
            ),
          for (final npc in people)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(npc.name),
              subtitle: Text(npc.personality),
              trailing: FilledButton(
                onPressed: () {
                  _session.talkTo(npc.id);
                  _refresh();
                },
                child: const Text('Talk'),
              ),
            ),
          if (_session.talk != null) ...[
            const Divider(),
            Text(_session.talk!.text),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < _session.replies().length; i++)
                  FilledButton(
                    onPressed: () {
                      _session.choose(i);
                      _refresh();
                    },
                    child: Text(_session.replies()[i].text),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Text('Bag', style: Theme.of(context).textTheme.titleSmall),
          Text(
            _session.items.entries
                .map((entry) => '${entry.key} × ${entry.value}')
                .join(' · '),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: () {
                  _save = _session.encode();
                  _refresh();
                },
                child: const Text('Save'),
              ),
              OutlinedButton(
                onPressed: _save == null
                    ? null
                    : () => _refresh(_session.restore(_save!)),
                child: const Text('Restore'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Log', style: Theme.of(context).textTheme.titleSmall),
          for (final line in _session.log.reversed.take(8)) Text(line),
        ],
      ),
    );
  }
}
