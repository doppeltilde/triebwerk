# triebwerk_traffic_sim

![triebwerk_traffic_sim](banner.png)

Part of [Triebwerk](../../README.md). A top-down traffic simulation in plain Dart. The `sim/` library does not import `dart:ui` or Flutter. Your engine implements `Renderer` and calls `update` and `render` each frame.

`render/canvas_renderer.dart` is a reference adapter for a `dart:ui` canvas. It is compiled by a Flutter host. The sim library does not import `dart:ui` or Flutter, and headless tests use `NullRenderer`.

## Hook it into a loop

```dart
import 'dart:convert';
import 'dart:io';
import 'package:triebwerk_traffic_sim/triebwerk_traffic_sim.dart';

final json = jsonDecode(File('assets/maps/sample.json').readAsStringSync());
final sim = Simulation(MapData.fromJson(json as Map<String, dynamic>));
final camera = Camera()
  ..boundsMax = sim.map.boundsMax;

void frame(double dt, Renderer myRenderer) {
  sim.update(dt);
  sim.render(myRenderer, camera);
}

// Input stays in the host:
// camera.pan(delta);
// camera.zoomBy(1.1);
// sim.toggleOneWay(edgeId);
// sim.cycleJunction(nodeId);
// sim.hitTest(camera.screenToWorld(pointer));
```

`update` accumulates time and steps at 1/60 s. Rendering interpolates car positions with the leftover fraction.

## Add a location

1. Export roads as Overpass JSON, or draw the graph by hand.
2. Convert a download with `dart run tool/osm_to_map.dart extract.json assets/maps/harbor.json`.
3. Add houses, destinations, water, parks, and labels to the JSON.
4. Load it with `MapData.fromJson`.

Node `type` is `normal`, `junction`, `roundabout`, or `endpoint`. An edge lists `points`, `speedLimit`, and optional `oneWay`, `bridge`, `highway`, and `number`.

The bundled sample is `assets/maps/sample.json`: 20 nodes, 3 roundabouts, a river, 2 bridges, 1 highway, 8 houses, and 5 destinations.

## Add a palette

Add a `Palette` constant in `lib/sim/palette.dart` and put it in `Palette.all`. Set `"palette"` in the map JSON to that name. Each theme uses land, a darker patch, water, road, curb, ink, and one accent, plus the building colors used by houses and destinations.

## Algorithms

### Fixed step and interpolation

`simulation.dart`

- `update(dt)` adds frame time to an accumulator and runs `_step` while the accumulator is at least `config.step` (default `1/60`).
- Leftover time becomes `alpha = accum / step`.
- `drawPosition` lerps the previous and current positions by `alpha`.
- `drawHeading` uses `lerpAngle` so the heading takes the short way around the circle.

### Road polyline sampling

`road.dart`

- Each edge caches cumulative arc lengths (`_measure`).
- **`pointAt`** binary-searches the cumulative array (`_segment`) and lerps inside the hit segment.
- **`tangentAt`** is the unit direction of that segment.
- **`curvatureAt`** is the absolute heading change between tangents 4 units before and after the sample, divided by 8.

Cars sit on a lane offset: the tangent’s left-hand normal, scaled by half the lane width, then applied to the right of travel.

### A* routing

`pathfind.dart` `findRoute`

- Graph: road edges. A two-way edge can be entered from either end. A one-way edge can be entered only from `from`.
- Cost of a hop: `edge.length / edge.speedLimit` (travel time at the posted limit).
- Heuristic: Euclidean distance to the goal divided by the maximum speed limit on the map. That heuristic is admissible because no edge is faster than `maxSpeed`.
- Open set: a linear scan for the lowest `f`. Maps are small, so there is no heap.
- The result is a list of edge ids and a forward/backward flag per hop.

Spawn, parking return trips, and tunnel continuation all call `findRoute`.

### Spatial hash

`spatial_hash.dart`

- Uniform grid. Default cell size is `config.hashCell` (48).
- Bucket key: `(x * 73856093) ^ (y * 19349663)` after flooring by cell size.
- `query` visits every cell that overlaps the axis-aligned square of the given radius, then the caller filters by edge and direction.
- Buckets are cleared and reused each frame.

### Spawn

`simulation.dart` `_spawn`

Each house counts down a timer. When it hits zero, the next interval is

`spawnInterval * (0.45 + U(0,1) * 1.1) + U(0,1) * spawnJitter`.

The destination is a random destination with the same `colorId`, or the first destination if none match. A car is taken from a pool when one is free.

### Car following and speed

`simulation.dart` `_targetSpeed`, `_gapAhead`, `_drive`

Target speed is the minimum of:

- `config.maxSpeed` and the edge speed limit
- `highwaySpeed` as a floor on highways
- `roundaboutSpeed` when the exit node is a roundabout
- a curve limit `max(12, 18 / curvature)` when curvature exceeds `0.02`
- a follow limit when the gap to the car ahead on the same edge and direction is below `carLength + 22`

Follow gap is `carLength + 6`. Desired follow speed is `max(0, (gap - followGap) * 2.4)`. If the gap is below `followGap`, the car stops.

Speed then approaches the target with `accel` or `brake`. Heading approaches the lane tangent with exponential smoothing `1 - exp(-4.2 * dt)`.

Gap queries use the spatial hash with radius `carLength + 28`.

### Junction reservation

`simulation.dart`

- A car that reaches a junction or roundabout exit tries `_claim`. The node is held by one car id.
- `_mustStop` holds a car at the stop line (`carLength + 6` from the exit) when another car holds the node.
- A car already inside the box (`left <= 8`) is allowed to clear it.
- The hold is released once the car has traveled `carLength + laneWidth + 8` onto the next edge, or when the car despawns. Holding across the whole next block would let two cars on a two-way street lock each other’s exits.

### Traffic lights

`_green`, used only when `config.lights` is true and the node is a junction.

- Period is `config.lightPeriod` (default 6 s). The cycle is two periods.
- East-west is green for `period - 0.9` seconds. North-south is green for the same window in the second half. The 0.9 s remainder is yellow/all-red.
- Direction comes from the tangent: east-west when `|tx| >= |ty|`.
- A car already in the box ignores a red light so it can clear.

### Roundabout ring lock

`_ringBusy`

A car waiting to enter a roundabout stops if any other car currently holds that node. Combined with `_claim`, only one car occupies the ring entry at a time.

### Parking and tunnels

- Default arrival: park for `parkSeconds` plus up to 0.6 s, fade with `parkLeft / parkSeconds`, then route home.
- `despawnAtEndpoints`: skip parking. On the outbound arrival, route from that node to the farthest other endpoint and continue. Arrival at an endpoint despawns the car.

### Camera

`camera.dart`

- `worldToScreen`: `(world - position) * zoom`
- `screenToWorld`: `position + screen / zoom`
- Zoom-to-focus keeps the world point under the pointer fixed: convert to world, change zoom, convert again, and pan by the difference.
- `fit` sets zoom to the smaller of width/world and height/world, then clamps.

### Hit test

`hitTest` returns the nearest node, house, or destination within 18 world units.

### OSM import

`tool/osm_to_map.dart`

- Project lon/lat into a 1000×760 box (latitude flipped so north is up).
- Snap projected points to a coarse grid (`round(value / grid) * grid`, default grid 18).
- **Ramer–Douglas–Peucker**: recursively drop points whose perpendicular distance to the chord is at most `epsilon` (default 12).
- Node type from degree: 0–1 endpoint, 2 normal, 3+ junction.
- Highway tags raise the speed limit to 80; other roads use 40.

## Tests

```bash
dart test
```

Tests cover arc-length sampling, A*, car following, junction reservation, and a 300-car step.
