# triebwerk_world_map

![triebwerk_world_map](banner.png)

Part of [Triebwerk](../../README.md). Seeded world generation and the world-map canvas. The same integer seed always rebuilds the same continent, biomes, settlements, roads, rivers, and climate.

Public entry points are exported from `lib/triebwerk_world_map.dart`.

## What it does

- Builds a `MapWorld` from a seed (`generateTerrainWorld`).
- Builds a terrain chart: highways, railways, and land-use marks (`generateTerrainChart`).
- Paints the chart with `WorldMapPainter`, including era restyles (`WorldEra`).
- Routes roads and rails onto land (`buildMapNetwork`).
- Scores biome regions so the player can enter wilderness maps.

## Algorithms

### Deterministic hashing and random numbers

`stable_rng.dart`

- **xmur3** hashes a string into a 31-bit integer.
- **`childSeed`** mixes a parent seed with two labels so each generator (rivers, lakes, roads, biomes) gets its own stream.
- **Mulberry32** is a 32-bit PRNG. It is not a `dart:math` `Random`. Callers that need a shuffle use a manual Fisher–Yates loop.
- **`SeededRandom`** wraps Mulberry32 behind the `Random` interface.
- **`hash2`** hashes a lattice corner for noise.

### Value noise and fBm

`stable_rng.dart`

- **Value noise** interpolates hashed lattice corners with a smoothstep (`t * t * (3 - 2t)`).
- **fBm** (fractional Brownian motion) sums four octaves of value noise. Amplitude halves and frequency doubles each octave. The result is divided by the amplitude sum.

`TerrainField` uses fBm for elevation, moisture, and temperature.

### Climate field and biome scoring

`biome.dart`

`TerrainField` samples three channels:

- **Elevation**: fBm ridge plus inland bias and the theme’s relief.
- **Moisture**: theme base moisture plus fBm.
- **Temperature**: theme base, a latitude term from `y`, local fBm, and cooling from elevation.

`sample` ranks every biome allowed by the world theme. Each biome gets a score from elevation, moisture, temperature, and a near-coast flag (`_inland < 0.22`). The top two biomes become `primary` and `secondary`. Palette mix is a constant `0.35`.

Biomes: temperate, jungle, desert, badlands, savanna, mountains, alpine, boreal, steppe, tundra, wetlands, tropical coast, mediterranean, volcanic.

### Coast mask

`coast_mask.dart`

- `terrainCoast(seed)` is `seed.abs() % 4` and picks which edge holds the sea.
- The sea is a fixed polygon, mirrored or swapped for the other three sides.
- **`inWater`** is an even-odd ray cast against that polygon.
- **`coastPath`** draws the same polygon with quadratic mid-point curves.

`TerrainField._inland` is a separate 0…1 distance from the sea edge, used by climate and rivers.

### Voronoi biome cells

`voronoi.dart`, `biome_cells.dart`

Biome wash on the world map is a Voronoi diagram. Climate still comes from `TerrainField`; Voronoi only partitions the land so neighboring biomes share a border.

1. Place jittered sites on an 8×6 grid and keep the land sites. If fewer than 12 remain, fall back to a denser land grid.
2. **Lloyd relaxation**, two passes: replace each site with the centroid of its cell. A centroid that lands in water keeps the old site.
3. **Half-plane clipping**: start from the unit rectangle and clip against the perpendicular bisector of every other site (`clipCloserTo`). The bisector hit solves for the point equally distant from both sites.
4. Sample climate at the site and assign the cell’s biome.
5. Hit-testing uses even-odd **`polygonContains`**.

`polygonCentroid` is the area-weighted centroid. Degenerate polygons fall back to the vertex average. Results are cached per seed.

### Settlement kinds and layout

`seeded_terrain.dart`

- **`_pickKinds`**: always include city, town, village, forest, and beach, then add the theme’s regional kinds, then shuffle.
- **Rejection sampling** (`_layout`): up to 80 attempts per kind. Keep a point if it is on land and at least `0.14` from every placed point.
- **Kind bias** (`_biasedPoint`): beaches sit near the coast edge; mountains sit inland.
- **Fallback grid search**: if rejection fails, score a 31×31 land grid by nearest-neighbor spacing minus distance to a preferred slot.

Names come from `generateCultureName`: pick a start and an end from the culture’s name bank.

`validateTerrainWorld` checks bounds, land, and that the theme matches the seed.

### Culture regions

`culture.dart`

- A seed selects a world theme (`worldThemeForSeed`).
- Up to four culture-region centers are rejection-sampled on land.
- `cultureAt` returns the nearest culture region (Euclidean distance).
- `assignSettlementCultures` currently stamps every settlement with the theme culture.

### Settlement links

`seeded_terrain.dart`

- **Prim MST** (`_links`): start from the first settlement and always add the unused settlement closest to the tree.
- **Biome links** (`_biomeLinks`): each biome location connects to the nearest settlement.
- **Locked trail**: the ruins or mountain farthest from the start city can be locked behind `trail_known`.

### Terrain chart

`terrain_chart.dart`

- One highway polyline runs west–city–east, with a small vertical offset.
- **Farthest-point sampling** (`_spread`) picks up to three rail stops: each new stop maximizes distance to the already chosen stops.
- Land-use marks are shuffled, then placed near an anchor settlement (polar offset) or by rejection sampling on open land.

### Road and rail routing

`road_router.dart`

- **Primary road subset** (`_primaryRoadLinks`): keep about half the links. Prefer city links, then town/village links, then shorter links.
- **`routeOrtho45`**: connect two points with an axis-aligned run and a 45° finish.
- **`_routeOther`**: the opposite elbow (vertical first, or horizontal first).
- **`routePreferLand`**: sample both candidates and keep the one with fewer wet samples.
- **`_organicRoad`**: on spans of 70 or more, offset the midpoint along the segment normal. Bend size is limited by the culture road style (`grid` stays straight). A wet bend is flipped to the other side.
- **`_inland` / `_keepOnLand`**: nudge points out of water.
- **`roundedPolyline`**: cut each corner and replace it with a quadratic Bézier.
- **`segmentHit`**: parametric line-segment intersection. Hits near either endpoint are ignored.
- **Water crossings**: walk each span in 12 steps and record land/water changes.
- Crossings closer than 18 units of the same kind are dropped.
- A roundabout is placed at any settlement with road degree 3 or more, and at the city.

### Rivers and lakes

`biome.dart`

**`generateRivers`**

- Propose 28 random points and keep the highest elevation as the source.
- Walk up to 36 steps on the 8-neighborhood (axis steps and 0.7 diagonals).
- Shuffle directions with Fisher–Yates, add a small wander, and take the neighbor with the lowest elevation.
- Stop when the walk cannot descend or inland distance falls below `0.12`.
- Keep the path only if it has more than three points.

**`generateLakes`**: up to 40 rejection samples. Keep inland, low-elevation, wet points.

### Biome-region placement

`terrain_regions.dart`

- Sample 80 inland candidates (or a land grid if none land).
- For each theme region kind, score every candidate with `_regionSuitability` (weights on moisture, temperature, and elevation).
- Subtract a penalty when the candidate is closer than `0.28` to an already chosen region, or closer than `0.24` to a settlement.
- The highest score becomes the region center. Width, height, and angle get a small seeded jitter.
- **`_regionOutline`**: a 40-step polar loop whose radius is `0.82…0.98` of the ellipse.

### Culture plot layouts

`town_layout.dart` `culturePlots`

Normalized plot positions for a town interior, chosen by `StreetPattern`:

| Pattern | Layout |
| --- | --- |
| grid, suburban | Rows and columns, optional axis flip |
| radial | Points on rings around the center, random spin |
| axial | Alternating left/right along a spine |
| riverLinear | Points along a sine-wobbled line |
| circularCamp | Even points on one ellipse |
| terraced | Three-column rows with small jitter |
| medina, organic | Rejection sampling with a minimum gap of `0.12` |

### Atlas index

`atlas_model.dart`

`buildAtlasIndex` samples climate at each location and records biome, culture, and a child seed. `signature` concatenates those fields so a host can detect a changed world.

### Era and theme restyle

`world_era.dart`, `map_theme.dart`, `world_theme.dart`

These are lookup tables and paint palettes. They change colors, vehicles, and labels. Generation algorithms stay the same.

## Usage

```dart
import 'package:triebwerk_world_map/triebwerk_world_map.dart';

final world = generateTerrainWorld(seed);
final chart = generateTerrainChart(world);
final biomes = generateBiomeCells(seed);
final network = buildMapNetwork(world, size);
```

Pass the same seed to keep the map stable across sessions.
