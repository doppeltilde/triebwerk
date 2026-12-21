# Example playground

[`example/`](https://github.com/doppeltilde/triebwerk/tree/master/example) is a Flutter playground. Open a module card to seed a world, run a session, walk a room, or watch traffic.

## Run

```bash
cd triebwerk
flutter pub get
cd example
flutter run
```

Pick a desktop device if you want a large map:

```bash
flutter run -d macos
```

## What to try

- **World map.** Change the seed, rebuild, switch era, drag the clock, and tap a pin.
- **Narrative session.** Travel, wait, talk to Mara, buy the hall key, use the bed, then save and restore.
- **Walk and actors.** Tap the floor. The walker paths around the walls.
- **NPC sheet.** Open the lineup and inspect the clothed character sheet.
- **Flora.** Open the L-system plant lineup.
- **Aquatic.** Watch the generated ocean, lakes, rivers, foam, and currents.
- **Traffic.** Pause the sample map, toggle lights, and watch cars reserve junctions.

The example imports the umbrella library:

```dart
import 'package:triebwerk/triebwerk.dart';
```
