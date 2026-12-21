# triebwerk_aquatic

![triebwerk_aquatic](banner.png)

Part of [Triebwerk](../../README.md). Procedural aquatic environment generation for a 2D map. The same seed rebuilds the same ocean, lakes, rivers, and ponds.

Public entry points are exported from `lib/triebwerk_aquatic.dart`.

## What it does

The package is three systems:

1. **Water body generator** builds oceans, lakes, rivers, and ponds.
2. **Water surface generator** builds the shoreline, waves, foam, and ripples.
3. **Water simulation** steps flow, currents, and land collisions.

## Algorithms

### Water bodies

`water_body.dart`

- **Simplex noise and domain warping** move the coastline off a straight edge. One map side still holds the ocean (`seed.abs() % 4`).
- **Hydraulic erosion** drops water on land, walks downhill, and cuts channels where the slope can carry sediment.
- **Voronoi watersheds** assign every cell to the nearest basin site. Lakes sit in the lowest cell of a low basin.
- **Flow fields** point each land cell at its lowest neighbor. Rivers follow the cells that collect the most flow.
- **Cellular automata** flood neighboring cells that sit below a height threshold, so basins fill instead of staying as single dots.
- Ponds are small local minima that survive the flood.

### Water surface

`water_surface.dart`

The shoreline is the land/ocean edge of the mask. Domain warping nudges those points. Waves are a sine lift along that edge. Foam is the even samples of the same edge. Ripples are rings around lakes and ponds.

### Water simulation

`water_sim.dart`

A coarse grid stores depth and a horizontal velocity. Each step applies a shallow-water update: velocity follows the depth gradient, depth changes from neighboring flux, and land cells stay dry. `currentAt` reads the current at a map point.

## Usage

```dart
import 'package:triebwerk_aquatic/triebwerk_aquatic.dart';

final bodies = generateWaterBodies(seed);
paintAquatic(canvas, size, bodies, seconds: 1.2);
```
