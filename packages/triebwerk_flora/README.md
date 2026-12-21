# triebwerk_flora

![triebwerk_flora](banner.png)

Part of [Triebwerk](../../README.md). Vegetation, foliage, and flora grown from L-systems and painted on a Flutter canvas.

Public entry points are exported from `lib/triebwerk_flora.dart`.

## What it does

- Rewrites a plant string with a stochastic L-system (`rewriteLSystem`).
- Walks that string with a turtle and builds stems, leaves, and blooms (`interpretTurtle`).
- Fits the grown mesh to a root and height (`growFlora`).
- Paints trees, palms, cacti, ferns, grass, flowers, reeds, and potted plants (`paintFlora`).

The same seed always grows the same plant.

## Algorithms

### L-system rewrite

`lsystem.dart`

An L-system is an axiom plus productions. Each generation replaces every symbol in parallel. A symbol with no production stays as it is.

Some species use weighted stochastic productions. A seeded generator picks one rewrite, so two trees of the same kind can branch differently and still stay stable.

Rewrite stops if the string reaches 6000 symbols.

### Turtle interpretation

`turtle.dart`

The turtle starts at the origin, heading up:

| Symbol | Action |
| --- | --- |
| `F`, `G` | Draw a segment and step forward |
| `f` | Step forward without drawing |
| `+` | Turn left by the species angle |
| `-` | Turn right by the species angle |
| `[` | Push pose, increase depth, thin the stroke |
| `]` | Pop pose |
| `L` | Place a leaf |
| `B` | Place a bloom |

`fitFloraMesh` then scales the mesh so its height matches the caller and sits the lowest point on the root.

### Species grammars

`species.dart`

Each `FloraKind` has its own axiom, productions, angle, and stroke:

- Broadleaf: `X → F-[[X]+X]+F[+FX]-X`, with two lighter variants.
- Pine: a straight leader with paired needle branches.
- Palm: a trunk that opens into curved fronds.
- Cactus: a thick column with short arms.
- Savanna: a tall trunk and a flat crown.
- Fern: the classic `F+[[X]-L]-F[-FX]+L` frond.
- Bush, grass, flower, reed, and potted plants use shorter versions of the same turtle.

If a rewritten word never emits `L`, `ensureLeafTips` adds a leaf on every pop so the canopy still reads at map scale.

## Usage

```dart
import 'package:triebwerk_flora/triebwerk_flora.dart';

paintFlora(
  canvas,
  const Offset(40, 80),
  kind: FloraKind.broadleaf,
  seed: 7,
  height: 28,
);
```
