# Triebwerk example

A Flutter playground for the engine. Each card opens one module so you can try world generation, the narrative session, walking, and traffic without the Gelesen app.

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
- **Traffic.** Pause the sample map, toggle lights, and watch cars reserve junctions.

The example imports the umbrella library:

```dart
import 'package:triebwerk/triebwerk.dart';
```
