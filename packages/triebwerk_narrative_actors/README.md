# triebwerk_narrative_actors

![triebwerk_narrative_actors](banner.png)

Part of [Triebwerk](../../README.md). Walk navigation, NPC and pet actors, and the painted figures used on town and interior maps.

Public entry points are exported from `lib/triebwerk_narrative_actors.dart`.

## What it does

- Bakes a walk grid from `walkable` / `canStep` callbacks (`WalkNav`).
- Paths the player and NPCs around buildings and props.
- Follows a path at constant speed (`WalkTrip`).
- Holds runtime NPC and pet state (`NpcActorData`, `PetActorData`).
- Paints characters, pets, and interior props.
- Asks `triebwerk_flora` to paint indoor plants and flowers.

## Algorithms

### Walk grid bake

`walk_nav.dart`

- Cell size defaults to 16. Columns and rows are `ceil(size / cell)`.
- **`_sampleCell`**: try the cell center. If that point is blocked, try eight inset samples at `cell * 0.32`. The first walkable sample opens the cell.
- Links are 8-connected bit masks. A diagonal link is kept only when both adjacent orthogonal cells are open and `_clearLine` succeeds between the samples.
- **`warmUp`** bakes in slices of about 4 ms and yields with `Future.delayed(Duration.zero)` so the UI isolate can run. If `invalidate` runs during a bake, the stale grid is discarded and the bake restarts.
- If `findPath` runs before the grid is ready, the bake runs synchronously.
- **`invalidateRegion`**: fewer than 64 overlapping cells are rewritten in place, including neighbor links. Larger regions drop the grid and start `warmUp`.

### Nearest walkable snap

`walk_nav.dart` `_nearestWalkable`

If the start or goal is blocked, a breadth-first search on the 8-connected grid finds the open cell with the smallest squared distance. The search stops expanding past the Chebyshev ring of the best hit so far.

### Straight-line shortcut

Before A*, `findPath` returns a one-point path when start and goal are within `arriveRadius`, or when `_clearLine` is true.

**`_clearLine`** samples the segment every `cell * 0.45` and requires `walkable` at each sample, plus `canStep` between consecutive samples.

### A* pathfinding

`walk_nav.dart` `_search`

- Graph: baked 8-connected links.
- Step cost: `1` orthogonal, `√2` diagonal.
- **Octile heuristic**: `max(dx, dy) + (√2 - 1) * min(dx, dy)`, multiplied by `1.001` so ties break toward the goal.
- Open set: binary min-heap with decrease-key (`pushOrDecrease`).
- Buffers use a stamp so a new search does not clear the arrays.
- Expansion cap: `max(1, columns * rows ~/ 3)`. If the cap is hit, the search rebuilds the path to the closest reached cell.

### Supercover line of sight

`walk_nav.dart` `_lineOfSight`

Smoothing uses a grid walk, not only the sampled `_clearLine`:

- Step through every cell the segment enters (Amanatides-style `tMax` / `tDelta`).
- A corner crossing is a diagonal step and also requires both orthogonal neighbors to be open.
- Every step must be a baked link.
- The walk is capped at `columns + rows + 2` steps.

### String-pull smoothing

`walk_nav.dart` `_smooth`

- Greedy: from the current point, take the farthest later waypoint that still has grid line of sight.
- If that chord fails `_clearLine` (a grid chord can clip a wall corner), a binary search retreats to the farthest raw waypoint whose exact segment is clear.
- If the goal is open and the last smoothed point can see it, the goal is appended.

### Path following

`walk_nav.dart` `WalkTrip`

- Waypoints are consumed in order at `speed * dt`.
- Facing is `atan2` of the remaining delta.
- Arrival uses `arriveRadius` (default 6).
- If `canStep` rejects the next point, **axis slide** tries the horizontal component, then the vertical. If both fail, the trip stops.
- `scale` remaps position and remaining waypoints when the map size changes.

### NPC and pet motion

`npc_actor.dart`, `pet_actor.dart`

- Each actor stores a route of offsets, a route index, and a wait timer.
- Ambient NPC lines are picked by `id.hashCode.abs() % lines.length`.

These are waypoint state on top of the host’s movement loop. Planning stays in `WalkNav`.

### Character, pet, and prop paint

`player.dart`, `pet_actor.dart`, `interior_props.dart`

Paint routines draw figures, clothing, pets, and furniture. Walk bob is `sin(elapsed * rate).abs()`. Furniture layout is keyed by room slug and era style. There is no simulation algorithm in the painters.

## Usage

```dart
import 'package:triebwerk_narrative_actors/triebwerk_narrative_actors.dart';

final nav = WalkNav(
  size: mapSize,
  walkable: (point) => !blocked(point),
);
await nav.warmUp();
final path = nav.findPath(from, to);
```

For large maps, await `warmUp` after load and after `invalidate`.
