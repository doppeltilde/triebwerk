# triebwerk_narrative_session

![triebwerk_narrative_session](banner.png)

Part of [Triebwerk](../../README.md). World graph, clock, inventory, quests, dialogue, and save/restore. UI stays in the host app; this package owns the rules.

Public entry points are exported from `lib/triebwerk_narrative_session.dart`. The package is plain Dart.

## What it does

- Stores places as a tree (`parentId`) plus travel links (`links`).
- Moves the player with `travel`, `enter`, `back`, and `journeyTo`.
- Advances time with `waitFor`, `letTimePass`, action costs, and sleep.
- Places NPCs from shifts, and opens or closes places from hours.
- Runs dialogue replies and quest stages.
- Serializes a `GameSession` with `encode` / `restore`.

## Algorithms

### Place tree: `regionOf` and `inside`

`defs.dart` `WorldCatalog`

- Each `PlaceDef` has an optional `parentId`.
- **`regionOf`** walks parents until the parent is missing or `'world'`. The last id is the region used by maps and journeys. A cycle stops the walk and returns the original id.
- **`inside(fromId, rootId)`** walks parents from `fromId` and returns true if `rootId` appears. A cycle returns false.

Travel follows `links`. `enter` can step into a child without a drawn link, still subject to gates.

### Catalog integrity

`defs.dart` `WorldCatalog.problems`

The catalog reports:

- A parent id that does not exist.
- A child that has no link back to its parent.
- A link target that does not exist.
- An object id on a place that is missing or belongs to another place.
- An NPC shift whose place is missing.
- A dialogue reply whose `next` line is missing.

The host is expected to call `problems()` before play.

### Clock, seasons, and light

`session.dart` `GameClock`

- Time is `day` plus `minute` in `0…1439`.
- Weekday is `day % 7 + 1` (Monday = 1).
- A month is 28 days: `month = (day ~/ 28) % 12`.
- **Season**: December–February winter, March–May spring, June–August summer, otherwise autumn.
- **Phase**: night before 06:00 and from 18:00, morning until 08:00, day until 17:00, then dusk.
- **Light** (map tint): night, dawn, morning, noon, afternoon, golden hour, with the same 06:00 / 18:00 night bounds.
- `advance` adds minutes and rolls the day. `sleepToMorning` jumps to 07:00, or to the next day if it is already 07:00 or later.

### Weather

`session.dart` `weather`

A five-entry table (`Clear`, `Cloud`, `Rain`, `Wind`, `Fog`) is indexed by `(day + salt) % 5`. Salt depends on place kind: beach 0, swamp 2, desert 4, otherwise 1.

### Opening hours and shifts

`defs.dart`

- **`Hours.isOpen`**: weekend gate, then a half-open interval `[open, close)`. If `close <= open`, the interval wraps past midnight (`minute >= open || minute < close`).
- **`Shift.covers`**: same wrap rule, plus an optional weekday set.

`GameSession.where` walks an NPC’s shifts in order and takes the first covering shift. If none cover, the NPC is at `away`.

### Travel gates

`session.dart` `_blocked`

A destination is closed when:

1. It needs an item or an NPC, the player is not already inside it, and neither the item nor the NPC is present.
2. Walking parents from the destination, the first place that has `hours` is closed, the player is not already inside that place, and the player lacks `bypassItem`.

`travel` also requires a link from the current place. `enter` skips the link check and always costs 5 minutes. `back` pops history and calls `travel`.

### Journeys

`session.dart` `journeyTo`

World-map travel sets `placeId` to the region (or to that region’s station when `how == 'train'`), advances the clock by the minutes the caller computed, and fires time-crossing events. Path length is supplied by the host; this package does not search the road graph.

### Time-crossing events

`session.dart` `_crossed`

When the clock moves from `before` to `after`, every event with `atMinute` is tested on each day in that span. The event fires if `dayStart + atMinute` is in `(before, after]`. Daily and once events record a fired key so they do not repeat.

Place-entry events fire from `_entered`.

### Inventory, objects, and quests

`session.dart`

- `_gain` adds to a count and removes the item at zero or below.
- Using an object can give an item (only if the player does not already hold it), set a quest stage, mark a once-only object done, or sleep.
- `needStage` must match the current quest stage exactly.
- Dialogue replies are filtered by item, missing item, money, clock window, and quest stage.
- Reply effects can change items, stages, relations, flags, or time.

### Dialogue opening

`_opening` picks a line id from the NPC role and the `dog` quest stage. Other roles use a fixed greeting.

### Save and restore

`session.dart`

- **`encode`**: JSON with version `1`, place, map positions, clock, items, flags, stages, relations, done/fired/seen, history, car flag, and the last 20 log lines.
- **`restore`**: reject unreadable JSON, a version other than 1, or a place the catalog does not have. History ids that no longer exist are dropped. Map positions are clamped to `0…1`.
- **Legacy home rooms**: old ids of the form `….home.living` (and kitchen, bath, bedroom) are rewritten to the current floor-room ids when those places exist.

## Usage

```dart
import 'package:triebwerk_narrative_session/triebwerk_narrative_session.dart';

final session = GameSession(catalog: catalog, placeId: startId);
session.travel('town-square');
session.waitFor(30);
final raw = session.encode();
session.restore(raw);
```
