# triebwerk_meadow

![triebwerk_meadow](banner.png)

Part of [Triebwerk](../../README.md). Procedural anime-style meadow landscapes for a 2D scene: grass, trees, rocks, sky, and painted light, all rebuilt from one seed. The algorithms follow the reference scene [anime-meadow](https://github.com/andrewtdiz/anime-meadow) — "an anime-style landscape built entirely from code" — reimplemented for a Flutter canvas as a side-view painting.

Public entry points are exported from `lib/triebwerk_meadow.dart`.

## What it does

The package is five systems that share one seed:

1. **Land** builds the lie of the land: a flat clearing, rolling hills, and a path through a shallow valley, plus the painted ground of turf and sand.
2. **Grass** grows tufts whose blades stand on the golden angle and bend in rolling wind gusts.
3. **Trees** grow six shapes, their leaf sprays scattered over overlapping crown spheres and shaded like the spheres.
4. **Rocks** are cut out of blocks by planes, broken up by strata, and mossed where the stone faces up.
5. **Sky and light** paint the gradient, the sun, drifting clouds, and the anime light model: sunlit paint is the paint itself, shade is the same paint cooled toward teal, and distance fades into pale blue haze.

`generateMeadow(seed)` builds the whole scene; `paintMeadow(canvas, size, scene, time: …)` paints it. `time` in seconds animates the wind, the drifting petals, and the butterflies; leave it at 0 for a still frame. The reference scene's wind and birdsong audio has no equivalent here — this package generates the picture only.

## Algorithms

### Light and air

`meadow_air.dart`

- **One direction and two colours**: `sunlit(paint, light)` multiplies the paint by a mix of the shade colour `(0.15, 0.27, 0.38)` and the sun tint `(1.06, 1.00, 0.90)`. In full sun the paint is itself; in shade the same paint cools toward teal.
- **Distance haze**: `inHaze` fades a colour toward `(0.34, 0.60, 0.72)` with `1 - exp(-pow(d / 150, 1.35))`, lying low so far hills stand clear at the top and melt at the foot, and melts the last of the land into the horizon mist `(0.62, 0.85, 0.95)`.
- Colours are linear-light doubles (`MeadowRgb`), so tints above 1.0 survive until the final conversion.

### Land and ground

`meadow_land.dart`

- **The lie of the land**: flat inside radius 25, then `smoothstep` rises into rolling hills; a sine path `pathX(z)` runs through a shallow valley, and a far ridge rises with the angle around the clearing.
- **Bare soil**: a trail follows the path, a clearing wears the middle, and value noise drifts the edge (`meadowSoilAt`, positive on soil, negative on turf).
- **Painted ground**: layers of noise choose between greens `#6CAD42…#AAD152` and sand `(0.900, 0.785, 0.480)`; clover darkens and cools the turf, worn patches and two faint ruts mark the sand, pebbles gather in drifts, and fallen petals lie beside the turf.

### Grass

`meadow_grass.dart`

- **Golden-angle spiral**: blade `b` of a tuft stands at angle `b * 2.399 + 0.4` and radius `wide * sqrt((b + 0.35) / blades)` from the middle, with its own seed `(b * 0.618 + 0.13) % 1`.
- **Wind**: long slow gusts roll across the field (`noise` advected by time, `smoothstep(0.42, 0.86)`), each blade trembles on its own, and the push bends the blade over `t²`; bent blades show their pale side `(0.780, 0.980, 0.330)`, which is what makes a gust visible.
- Blades narrow to a point (`1 - pow(t, 1.6)`), take the shadow at their foot, and grade from dark root to light tip `#95CE4D…#C5EF65`.

### Trees

`meadow_trees.dart`

- **Six shapes** from the reference `CROWNS` lists: broad and round, two-storey, leaning, egg-upright, conifer (seven tiers of boughs round a straight stem), and birch (small tufts up a slim leader). Size 1 is about 7.5 m tall.
- **Crowns are lists of spheres**: `x, y, z, half width, half height`. Every mass carries three smaller ones on its shoulders.
- **Leaf sprays** are scattered over the spheres and shaded like them: each spray stores the sphere normal where it sits, and `lightOn(normal)` wraps the sunlight around the lit side while the shade side cools toward teal.
- **Trunk and limbs**: the trunk leans and straightens to its fork (`FORKS`), then runs into the heart of the crown; one cubic limb leaves for every mass. Girth per kind runs `0.40…0.17` (birch slimmest); bark follows the reference kinds, including white birch with dark dashes.
- Tints come from the reference palettes: greens, golds, limes, and pines.

### Rocks

`meadow_rocks.dart`

- **Planes cut the block**: a sloping top, steep sides (some leaning far back), and chips near the top are half-planes; the silhouette is their intersection, clipped Sutherland–Hodgman style, then every corner is chamfered back by a tenth of the smaller side ("worn" edges).
- **Strata**: horizontal layers wobbled by noise stand back a little, each boundary drawn as a dark line over a paler band.
- **Flat shading**: a fan from the middle of the stone shades each face by its outward normal, and **moss grows where the stone faces up** (edges whose normal rises above `0.35`).

### Sky

`meadow_sky.dart`

- **The gradient** samples the reference formula: deep blue `(0.020, 0.225, 0.640)` overhead, cyan `(0.090, 0.470, 0.870)` lower down, mist on the horizon, all paler toward the sun, with a warm glow and a hot disc.
- **Clouds** are hearts that swell out to their painted edge: puffs ramp from shadowed blue `(0.360, 0.520, 0.790)` through lit blue and white to warm white `(1.38, 1.33, 1.22)`, and their feet sink into the mist. They drift to and fro over many minutes.

### Scene and painter

`meadow_scene.dart`, `meadow_paint.dart`

- One seed places the trees round the clearing (keeping the path open), the boulders, bushes at their feet and round the rim, flowers on the turf, and grass on a jittered scatter — sparse on soil, thick on turf — plus a nearer foreground band.
- `shadeAt(x)` cools the grass and turf beneath tree crowns toward teal.
- The painter draws back to front: sky, sun, clouds, hazed far and mid hills, horizon mist, the painted ground band, rocks, trees, bushes, grass, flowers, foreground grass, then drifting petals and fluttering butterflies.

## Usage

```dart
import 'package:triebwerk_meadow/triebwerk_meadow.dart';

final scene = generateMeadow(42);
paintMeadow(canvas, size, scene, time: 1.5);
```

A still frame needs no clock:

```dart
paintMeadow(canvas, size, generateMeadow(7));
```

To paint one piece on its own:

```dart
final tuft = meadowGenerateTuft(MeadowRng(7), x, groundY);
meadowPaintTuft(canvas, tuft, MeadowAir.anime, project, time: 2.0, scale: scale);

final tree = meadowGenerateTree(MeadowRng(5), kind: MeadowTreeKind.broad, x: x, groundY: y);
meadowPaintTree(canvas, tree, MeadowAir.anime, project, scale: scale);

final rock = meadowGenerateRock(MeadowRng(3), x: x, groundY: y, r: 1.5, h: 0.9);
meadowPaintRock(canvas, rock, MeadowAir.anime, project, scale: scale);
```

`project` maps world metres to screen pixels and `scale` is its pixels per metre.
