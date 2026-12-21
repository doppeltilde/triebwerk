# Triebwerk

Triebwerk is a modular narrative game engine. A host can depend on the whole engine, or on one module.

The engine does not depend on a host app. Hosts import `triebwerk` or a single `triebwerk_*` package.

## Packages

![triebwerk_narrative_session](assets/packages/triebwerk_narrative_session.png)

![triebwerk_narrative_actors](assets/packages/triebwerk_narrative_actors.png)

![triebwerk_npc_sheet](assets/packages/triebwerk_npc_sheet.png)

![triebwerk_flora](assets/packages/triebwerk_flora.png)

![triebwerk_aquatic](assets/packages/triebwerk_aquatic.png)

![triebwerk_world_map](assets/packages/triebwerk_world_map.png)

![triebwerk_traffic_sim](assets/packages/triebwerk_traffic_sim.png)

| Package | Role |
| --- | --- |
| [`triebwerk`](getting-started.html) | Umbrella library. Re-exports every module. |
| [`triebwerk_narrative_session`](packages/triebwerk_narrative_session.html) | World graph, clock, inventory, quests, dialogue, save/restore |
| [`triebwerk_narrative_actors`](packages/triebwerk_narrative_actors.html) | Walk navigation, NPCs, pets, character and interior painting |
| [`triebwerk_npc_sheet`](packages/triebwerk_npc_sheet.html) | Clothed NPC character sheet for portraits, hair, and outfits |
| [`triebwerk_flora`](packages/triebwerk_flora.html) | L-system vegetation, foliage, and flora |
| [`triebwerk_aquatic`](packages/triebwerk_aquatic.html) | Procedural aquatic environment generation |
| [`triebwerk_world_map`](packages/triebwerk_world_map.html) | Seeded world generation, terrain charts, world-map painting |
| [`triebwerk_traffic_sim`](packages/triebwerk_traffic_sim.html) | Top-down traffic simulation with a renderer interface |

`triebwerk_narrative_session` and `triebwerk_traffic_sim` are plain Dart. `triebwerk_narrative_actors`, `triebwerk_npc_sheet`, `triebwerk_flora`, `triebwerk_aquatic`, `triebwerk_world_map`, and the umbrella package use Flutter.

Each module page lists the algorithms that module runs.

## Start here

- [Getting started](getting-started.html) — depend on the umbrella package or one module.
- [Example playground](example.html) — run the Flutter demo.
- [Develop](develop.html) — analyze, test, and publish this site.
- [API reference](api/index.html) — generated dartdoc for every package.

## License

Triebwerk is released under the BSD 3-Clause License.
