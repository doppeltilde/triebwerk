# Triebwerk

Triebwerk is a modular narrative game engine. A host can depend on the whole engine, or on one module.

The engine does not depend on the Gelesen app. Gelesen depends only on `triebwerk`.

## Packages

| Package | Role |
| --- | --- |
| [`triebwerk`](.) | Umbrella library. Re-exports every module. |
| [`triebwerk_narrative_session`](packages/triebwerk_narrative_session) | World graph, clock, inventory, quests, dialogue, save/restore |
| [`triebwerk_narrative_actors`](packages/triebwerk_narrative_actors) | Walk navigation, NPCs, pets, character and interior painting |
| [`triebwerk_world_map`](packages/triebwerk_world_map) | Seeded world generation, terrain charts, world-map painting |
| [`triebwerk_traffic_sim`](packages/triebwerk_traffic_sim) | Top-down traffic simulation with a renderer interface |

`triebwerk_narrative_session` and `triebwerk_traffic_sim` are plain Dart. `triebwerk_narrative_actors`, `triebwerk_world_map`, and the umbrella package use Flutter.

Each module README lists the algorithms that module runs.

The GitHub Pages site is built from [`docs/`](docs) and the module READMEs. After Pages is enabled for this repository, it is published at `https://doppeltilde.github.io/triebwerk/`.

## Import the whole engine

```yaml
dependencies:
  triebwerk: ^0.0.1
```

For local development, a path dependency still works:

```yaml
dependencies:
  triebwerk:
    path: ../triebwerk
```

```dart
import 'package:triebwerk/triebwerk.dart';
```

That single import exposes session, actors, world map, and traffic.

## Import one module

Depend on the module package and import it directly:

```yaml
dependencies:
  triebwerk_world_map: ^0.0.1
```

```dart
import 'package:triebwerk_world_map/triebwerk_world_map.dart';
```

The same pattern works for `triebwerk_narrative_session`, `triebwerk_narrative_actors`, and `triebwerk_traffic_sim`.

The umbrella package also offers thin module libraries if a host already depends on `triebwerk` but wants a narrower import:

```dart
import 'package:triebwerk/triebwerk_world_map.dart';
import 'package:triebwerk/triebwerk_narrative_session.dart';
import 'package:triebwerk/triebwerk_narrative_actors.dart';
import 'package:triebwerk/triebwerk_traffic_sim.dart';
```

## Example

[`example/`](example) is a Flutter playground. Open a module card to seed a world, run a session, walk a room, or watch traffic.

```bash
cd triebwerk/example
flutter run
```

## Develop

```bash
cd triebwerk
flutter pub get
dart analyze
```

Package tests:

```bash
(cd packages/triebwerk_narrative_session && dart test)
(cd packages/triebwerk_narrative_actors && flutter test)
(cd packages/triebwerk_world_map && flutter test)
(cd packages/triebwerk_traffic_sim && dart test)
(cd example && flutter test)
```

GitHub Actions runs each package as its own job on every push and pull request.

All packages share the version in [`VERSION`](VERSION). After the first pub.dev upload, push a `v{{version}}` tag to publish every package from GitHub Actions. Branch pushes and manual workflow runs do not publish.
