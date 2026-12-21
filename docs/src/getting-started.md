# Getting started

## Import the whole engine

```yaml
dependencies:
  triebwerk: ^0.0.2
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

## Versions

Every Triebwerk package is currently `0.0.2`.
