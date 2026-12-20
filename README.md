# Triebwerk

Triebwerk is a modular narrative game engine. A host can depend on the whole engine, or on one module.

The engine does not depend on the Gelesen app. Gelesen depends only on `triebwerk`.

## Packages

| Package | Role |
| --- | --- |
| [`triebwerk`](.) | Umbrella library. Re-exports every module. |
| [`narrative_session`](packages/narrative_session) | World graph, clock, inventory, quests, dialogue, save/restore |
| [`narrative_actors`](packages/narrative_actors) | Walk navigation, NPCs, pets, character and interior painting |
| [`world_map`](packages/world_map) | Seeded world generation, terrain charts, world-map painting |
| [`traffic_sim`](packages/traffic_sim) | Top-down traffic simulation with a renderer interface |

`narrative_session` and `traffic_sim` are plain Dart. `narrative_actors`, `world_map`, and the umbrella package use Flutter.

Each module README lists the algorithms that module runs.

## Import the whole engine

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
  world_map:
    path: ../triebwerk/packages/world_map
```

```dart
import 'package:world_map/world_map.dart';
```

The same pattern works for `narrative_session`, `narrative_actors`, and `traffic_sim`.

The umbrella package also offers thin module libraries if a host already depends on `triebwerk` but wants a narrower import:

```dart
import 'package:triebwerk/world_map.dart';
import 'package:triebwerk/narrative_session.dart';
import 'package:triebwerk/narrative_actors.dart';
import 'package:triebwerk/traffic_sim.dart';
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
(cd packages/narrative_session && dart test)
(cd packages/narrative_actors && flutter test)
(cd packages/world_map && flutter test)
(cd packages/traffic_sim && dart test)
(cd example && flutter test)
```

GitHub Actions runs each package as its own job on every push and pull request.
