# Triebwerk

Triebwerk: A procedural 2D game generation engine.

## Packages

![triebwerk_narrative_session screenshot](packages/triebwerk_narrative_session/banner.png)

![triebwerk_narrative_actors screenshot](packages/triebwerk_narrative_actors/banner.png)

![triebwerk_npc_sheet screenshot](packages/triebwerk_npc_sheet/banner.png)

![triebwerk_flora screenshot](packages/triebwerk_flora/banner.png)

![triebwerk_aquatic screenshot](packages/triebwerk_aquatic/banner.png)

![triebwerk_meadow screenshot](packages/triebwerk_meadow/banner.png)

![triebwerk_world_map screenshot](packages/triebwerk_world_map/banner.png)

![triebwerk_traffic_sim screenshot](packages/triebwerk_traffic_sim/banner.png)

| Package | Role |
| --- | --- |
| [`triebwerk`](.) | Umbrella library. Re-exports every module. |
| [`triebwerk_narrative_session`](packages/triebwerk_narrative_session) | World graph, clock, inventory, quests, dialogue, save/restore |
| [`triebwerk_narrative_actors`](packages/triebwerk_narrative_actors) | Walk navigation, NPCs, pets, character and interior painting |
| [`triebwerk_npc_sheet`](packages/triebwerk_npc_sheet) | Clothed NPC character sheet for portraits, hair, and outfits |
| [`triebwerk_flora`](packages/triebwerk_flora) | L-system vegetation, foliage, and flora |
| [`triebwerk_aquatic`](packages/triebwerk_aquatic) | Procedural aquatic environment generation |
| [`triebwerk_meadow`](packages/triebwerk_meadow) | Anime-style meadow landscapes: grass, trees, rocks, sky, and painted light |
| [`triebwerk_world_map`](packages/triebwerk_world_map) | Seeded world generation, terrain charts, world-map painting |
| [`triebwerk_traffic_sim`](packages/triebwerk_traffic_sim) | Top-down traffic simulation with a renderer interface |

`triebwerk_narrative_session` and `triebwerk_traffic_sim` are plain Dart. `triebwerk_narrative_actors`, `triebwerk_npc_sheet`, `triebwerk_flora`, `triebwerk_aquatic`, `triebwerk_meadow`, `triebwerk_world_map`, and the umbrella package use Flutter.

Each module README lists the algorithms that module runs.

## Import the whole engine

```yaml
dependencies:
  triebwerk: ^0.0.2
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

That single import exposes session, actors, the NPC sheet, flora, aquatic environments, world map, and traffic.

## Import one module

Depend on the module package and import it directly:

```yaml
dependencies:
  triebwerk_world_map: ^0.0.2
```

```dart
import 'package:triebwerk_world_map/triebwerk_world_map.dart';
```

The same pattern works for `triebwerk_narrative_session`, `triebwerk_narrative_actors`, `triebwerk_npc_sheet`, `triebwerk_flora`, `triebwerk_aquatic`, and `triebwerk_traffic_sim`.

The umbrella package also offers thin module libraries if a host already depends on `triebwerk` but wants a narrower import:

```dart
import 'package:triebwerk/triebwerk_world_map.dart';
import 'package:triebwerk/triebwerk_narrative_session.dart';
import 'package:triebwerk/triebwerk_narrative_actors.dart';
import 'package:triebwerk/triebwerk_npc_sheet.dart';
import 'package:triebwerk/triebwerk_flora.dart';
import 'package:triebwerk/triebwerk_aquatic.dart';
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
(cd packages/triebwerk_npc_sheet && flutter test)
(cd packages/triebwerk_flora && flutter test)
(cd packages/triebwerk_aquatic && flutter test)
(cd packages/triebwerk_world_map && flutter test)
(cd packages/triebwerk_traffic_sim && dart test)
(cd example && flutter test)
```

---

_Notice:_ _This package was initally created to be used in-house, as such the
development is first and foremost aligned with the internal requirements._