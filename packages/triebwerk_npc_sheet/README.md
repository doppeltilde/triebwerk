# triebwerk_npc_sheet

![triebwerk_npc_sheet](banner.png)

Part of [Triebwerk](../../README.md). The standing character sheet used for NPC portraits. A host supplies a `SheetLook`, and `BodyStage` paints the head, hair, body, clothes, and hat.

Public entry points are exported from `lib/triebwerk_npc_sheet.dart`.

## What it does

- Describes one figure with `SheetLook`: age, hair, face, clothes, and hat.
- Scales the body in head units with `BodyFrame`.
- Paints the standing figure with `BodyStage`.
- Poses the same figure with `paintPosedFigure`.

Children wear a smock. Men do not keep a dress, gown, or ao dai. The package paints clothed figures.

## Algorithms

### Head-unit body frame

`body_frame.dart`

- The head is 537 pixels at scale 1. Body landmarks are multiples of that head.
- `gender` blends female and male landmark tables. `0` is female and `1` is male.
- Age shortens the body below the neck. The head scale stays independent.

### Paint order

`body_stage.dart`

1. Hair behind the head.
2. Torso, arms, hands, legs, and clothes.
3. Face, beard, and age lines.
4. Hair in front of the face.
5. Hat.

## Usage

```dart
import 'package:triebwerk_npc_sheet/triebwerk_npc_sheet.dart';

final look = SheetLook.lineup.first;
BodyStage(debugGuides: false, look: look);
```
