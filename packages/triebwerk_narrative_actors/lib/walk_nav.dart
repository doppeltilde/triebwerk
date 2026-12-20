import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'stage_palette.dart';

/// Grid pathfinder shared by the town map and building interiors.
///
/// Geometry callbacks run during [warmUp] or the synchronous bake fallback.
/// After the grid is ready, [findPath] searches typed arrays and only samples
/// [walkable] / [canStep] for start/goal snaps and final segment checks.
class WalkNav {
  WalkNav({
    required this.size,
    required this.walkable,
    this.canStep,
    this.cell = 16,
    this.arriveRadius = 6,
  }) : columns = math.max(1, (size.width / cell).ceil()),
       rows = math.max(1, (size.height / cell).ceil());

  final Size size;
  final bool Function(Offset point) walkable;
  final bool Function(Offset from, Offset to)? canStep;
  final double cell;
  final double arriveRadius;
  final int columns;
  final int rows;
  _WalkGrid? _grid;
  final _SearchBuffers _buffers = _SearchBuffers();
  Future<void>? _warming;
  int _generation = 0;

  /// Nodes popped from the open set during the latest search.
  int expandedNodes = 0;

  /// A* nodes that received a finite cost.
  int visitedNodes = 0;

  /// Jump point search was removed. Always false.
  @Deprecated('Jump point search was removed; this is always false.')
  bool usedJumpPointSearch = false;

  /// Yields performed by the latest [warmUp].
  @visibleForTesting
  int bakeYields = 0;

  /// Longest bake slice observed during the latest [warmUp], in milliseconds.
  @visibleForTesting
  int maxBakeSliceMs = 0;

  /// Maximum A* expansions before returning the closest reached cell.
  int get expansionCap => math.max(1, columns * rows ~/ 3);

  /// True when the baked grid matches the current generation.
  bool get isReady => _grid != null && _grid!.generation == _generation;

  /// Drops the baked grid so the next search reads walkable and canStep again.
  void invalidate() {
    _generation++;
    _grid = null;
  }

  /// Rebuilds cells overlapping [rect] and the links of their neighbors.
  ///
  /// Small regions rebake immediately. Larger regions drop the grid and start
  /// [warmUp] so the caller can await readiness.
  void invalidateRegion(Rect rect) {
    final grid = _grid;
    if (grid == null || !isReady || _warming != null) {
      invalidate();
      unawaited(warmUp());
      return;
    }
    final minX = ((rect.left / cell).floor() - 1).clamp(0, columns - 1);
    final maxX = ((rect.right / cell).ceil() + 1).clamp(0, columns - 1);
    final minY = ((rect.top / cell).floor() - 1).clamp(0, rows - 1);
    final maxY = ((rect.bottom / cell).ceil() + 1).clamp(0, rows - 1);
    final count = (maxX - minX + 1) * (maxY - minY + 1);
    if (count >= 64) {
      invalidate();
      unawaited(warmUp());
      return;
    }
    for (var y = minY; y <= maxY; y++) {
      for (var x = minX; x <= maxX; x++) {
        _writeSample(grid, x, y);
      }
    }
    final linkMinX = (minX - 1).clamp(0, columns - 1);
    final linkMaxX = (maxX + 1).clamp(0, columns - 1);
    final linkMinY = (minY - 1).clamp(0, rows - 1);
    final linkMaxY = (maxY + 1).clamp(0, rows - 1);
    for (var y = linkMinY; y <= linkMaxY; y++) {
      for (var x = linkMinX; x <= linkMaxX; x++) {
        _rebakeCellLinks(grid, x, y);
      }
    }
  }

  /// Builds the static grid in short slices so the UI isolate can yield.
  ///
  /// Call this after map load and after [invalidate]. Concurrent calls share
  /// the in-flight future. If [invalidate] runs during a bake, the stale grid
  /// is discarded and the bake restarts.
  Future<void> warmUp() {
    if (isReady) return Future<void>.value();
    return _warming ??= _warmUpBody().whenComplete(() {
      _warming = null;
    });
  }

  /// Shortest walkable route from [from] to [to], or an empty list.
  ///
  /// Prefer awaiting [warmUp] first. If the grid is not ready, this bakes
  /// synchronously so the returned path still matches the current geometry.
  List<Offset> findPath(Offset from, Offset to) {
    final startOpen = walkable(from);
    final goalOpen = walkable(to);
    if (startOpen && goalOpen) {
      if ((from - to).distance <= arriveRadius) {
        return _clearLine(from, to) ? [to] : const [];
      }
      if (_clearLine(from, to)) return [to];
    }

    final grid = _ensureGrid();
    final start = startOpen ? from : _nearestWalkable(grid, from);
    final goal = goalOpen ? to : _nearestWalkable(grid, to);
    if (start == null || goal == null) return const [];
    if ((start - goal).distance <= arriveRadius) {
      return _clearLine(start, goal) ? [goal] : const [];
    }
    if (_clearLine(start, goal)) return [goal];

    final startCell = _openCellNear(grid, start);
    final goalCell = _openCellNear(grid, goal);
    if (startCell == null || goalCell == null) return const [];
    final cells = _search(
      grid,
      startCell.$1,
      startCell.$2,
      goalCell.$1,
      goalCell.$2,
      goal,
    );
    if (cells.isEmpty) return const [];

    final raw = <Offset>[start];
    for (var i = 1; i < cells.length; i++) {
      raw.add(_sampleOf(grid, cells[i]));
    }
    final smoothed = _smooth(grid, raw);
    if (goalOpen &&
        (smoothed.last - goal).distance > 0.5 &&
        _clearLine(smoothed.last, goal)) {
      smoothed.add(goal);
    }
    return smoothed;
  }

  Offset? nearestWalkable(Offset point) =>
      _nearestWalkable(_ensureGrid(), point);

  Future<void> _warmUpBody() async {
    bakeYields = 0;
    maxBakeSliceMs = 0;
    while (!isReady) {
      final generation = _generation;
      final grid = _WalkGrid.allocate(columns, rows, generation);
      final slice = Stopwatch()..start();
      for (var y = 0; y < rows; y++) {
        for (var x = 0; x < columns; x++) {
          _writeSample(grid, x, y);
          if (slice.elapsedMilliseconds >= 4) {
            maxBakeSliceMs = math.max(
              maxBakeSliceMs,
              slice.elapsedMilliseconds,
            );
            bakeYields++;
            await Future<void>.delayed(Duration.zero);
            if (generation != _generation) break;
            slice.reset();
          }
        }
        if (generation != _generation) break;
      }
      if (generation != _generation) continue;
      for (var y = 0; y < rows; y++) {
        for (var x = 0; x < columns; x++) {
          _bakeForwardLinks(grid, x, y);
          if (slice.elapsedMilliseconds >= 4) {
            maxBakeSliceMs = math.max(
              maxBakeSliceMs,
              slice.elapsedMilliseconds,
            );
            bakeYields++;
            await Future<void>.delayed(Duration.zero);
            if (generation != _generation) break;
            slice.reset();
          }
        }
        if (generation != _generation) break;
      }
      maxBakeSliceMs = math.max(maxBakeSliceMs, slice.elapsedMilliseconds);
      if (generation != _generation) continue;
      _grid = grid;
    }
  }

  _WalkGrid _ensureGrid() {
    final cached = _grid;
    if (cached != null && cached.generation == _generation) return cached;
    final grid = _WalkGrid.allocate(columns, rows, _generation);
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < columns; x++) {
        _writeSample(grid, x, y);
      }
    }
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < columns; x++) {
        _bakeForwardLinks(grid, x, y);
      }
    }
    return _grid = grid;
  }

  void _writeSample(_WalkGrid grid, int x, int y) {
    final id = _index(x, y);
    final sample = _sampleCell(x, y);
    if (sample == null) {
      grid.open[id] = 0;
      return;
    }
    grid.open[id] = 1;
    grid.sampleX[id] = sample.dx;
    grid.sampleY[id] = sample.dy;
  }

  /// Bakes east, south, and both south-east/north-east edges once.
  /// The reverse bits are written on the neighbor in the same pass.
  void _bakeForwardLinks(_WalkGrid grid, int x, int y) {
    _bakeEdge(grid, x, y, 0);
    _bakeEdge(grid, x, y, 2);
    _bakeEdge(grid, x, y, 4);
    _bakeEdge(grid, x, y, 5);
  }

  void _bakeEdge(_WalkGrid grid, int x, int y, int dir) {
    final nx = x + _dx[dir];
    final ny = y + _dy[dir];
    if (nx < 0 || ny < 0 || nx >= columns || ny >= rows) return;
    final fromId = _index(x, y);
    final toId = _index(nx, ny);
    if (grid.open[fromId] == 0 || grid.open[toId] == 0) return;
    final dx = _dx[dir];
    final dy = _dy[dir];
    if (dx != 0 && dy != 0) {
      if (grid.open[_index(x + dx, y)] == 0 ||
          grid.open[_index(x, y + dy)] == 0) {
        return;
      }
    }
    final from = Offset(grid.sampleX[fromId], grid.sampleY[fromId]);
    final to = Offset(grid.sampleX[toId], grid.sampleY[toId]);
    if (!_clearLine(from, to)) return;
    grid.links[fromId] |= 1 << dir;
    grid.links[toId] |= 1 << _opposite[dir];
  }

  void _rebakeCellLinks(_WalkGrid grid, int x, int y) {
    final id = _index(x, y);
    for (var dir = 0; dir < 8; dir++) {
      grid.links[id] &= ~(1 << dir);
      final nx = x + _dx[dir];
      final ny = y + _dy[dir];
      if (nx < 0 || ny < 0 || nx >= columns || ny >= rows) continue;
      grid.links[_index(nx, ny)] &= ~(1 << _opposite[dir]);
      _bakeEdge(grid, x, y, dir);
    }
  }

  Offset? _nearestWalkable(_WalkGrid grid, Offset point) {
    final clamped = Offset(
      point.dx.clamp(0, size.width).toDouble(),
      point.dy.clamp(0, size.height).toDouble(),
    );
    if (walkable(clamped)) return clamped;
    final origin = _cellOf(clamped);
    final buffers = _buffers..begin(columns * rows);
    final queue = <int>[_index(origin.$1, origin.$2)];
    buffers.seen[queue.first] = buffers.stamp;
    var head = 0;
    var bestId = -1;
    var bestDist = double.infinity;
    var bestChebyshev = 1 << 30;
    while (head < queue.length) {
      final id = queue[head++];
      final x = id % columns;
      final y = id ~/ columns;
      final chebyshev = math.max((x - origin.$1).abs(), (y - origin.$2).abs());
      if (chebyshev > bestChebyshev) continue;
      if (grid.open[id] != 0) {
        final dx = grid.sampleX[id] - clamped.dx;
        final dy = grid.sampleY[id] - clamped.dy;
        final dist = dx * dx + dy * dy;
        if (dist < bestDist) {
          bestDist = dist;
          bestId = id;
          bestChebyshev = chebyshev;
        }
      }
      if (chebyshev >= bestChebyshev) continue;
      for (var dir = 0; dir < 8; dir++) {
        final nx = x + _dx[dir];
        final ny = y + _dy[dir];
        if (nx < 0 || ny < 0 || nx >= columns || ny >= rows) continue;
        final next = _index(nx, ny);
        if (buffers.seen[next] == buffers.stamp) continue;
        buffers.seen[next] = buffers.stamp;
        queue.add(next);
      }
    }
    if (bestId < 0) return null;
    return Offset(grid.sampleX[bestId], grid.sampleY[bestId]);
  }

  bool _clearLine(Offset from, Offset to) {
    final delta = to - from;
    final distance = delta.distance;
    if (distance <= 0.001) return walkable(to);
    final steps = math.max(1, (distance / (cell * 0.45)).ceil());
    var previous = from;
    for (var i = 1; i <= steps; i++) {
      final point = Offset.lerp(from, to, i / steps)!;
      if (!walkable(point)) return false;
      if (canStep != null && !canStep!(previous, point)) return false;
      previous = point;
    }
    return true;
  }

  /// Forward greedy smoothing on grid line of sight, then exact segment checks.
  ///
  /// A grid chord can still clip a wall corner between open cell samples. When
  /// the exact check fails, retreat along the raw span to the farthest point
  /// whose segment is clear.
  List<Offset> _smooth(_WalkGrid grid, List<Offset> path) {
    if (path.length < 2) return path;
    final smoothed = <Offset>[path.first];
    var index = 0;
    while (index < path.length - 1) {
      var next = index + 1;
      for (var candidate = index + 2; candidate < path.length; candidate++) {
        if (!_lineOfSight(grid, path[index], path[candidate])) break;
        next = candidate;
      }
      if (next > index + 1 && !_clearLine(path[index], path[next])) {
        var low = index + 1;
        var high = next - 1;
        var best = index + 1;
        while (low <= high) {
          final mid = (low + high) >> 1;
          if (_clearLine(path[index], path[mid])) {
            best = mid;
            low = mid + 1;
          } else {
            high = mid - 1;
          }
        }
        next = best;
      }
      smoothed.add(path[next]);
      index = next;
    }
    return smoothed;
  }

  /// Supercover walk along [from]→[to]. Every entered cell must be open and
  /// every step must be a baked link. Crossing a grid corner is a diagonal step.
  bool _lineOfSight(_WalkGrid grid, Offset from, Offset to) {
    var x = _cellOf(from).$1;
    var y = _cellOf(from).$2;
    final endX = _cellOf(to).$1;
    final endY = _cellOf(to).$2;
    if (!_openCell(grid, x, y)) return false;
    if (x == endX && y == endY) return true;

    final dx = to.dx - from.dx;
    final dy = to.dy - from.dy;
    final stepX = dx > 0
        ? 1
        : dx < 0
        ? -1
        : 0;
    final stepY = dy > 0
        ? 1
        : dy < 0
        ? -1
        : 0;
    final tDeltaX = stepX == 0 ? double.infinity : cell / dx.abs();
    final tDeltaY = stepY == 0 ? double.infinity : cell / dy.abs();
    var tMaxX = stepX == 0
        ? double.infinity
        : ((stepX > 0 ? (x + 1) * cell : x * cell) - from.dx) / dx;
    var tMaxY = stepY == 0
        ? double.infinity
        : ((stepY > 0 ? (y + 1) * cell : y * cell) - from.dy) / dy;

    final limit = columns + rows + 2;
    for (var step = 0; step < limit; step++) {
      var nextX = x;
      var nextY = y;
      if ((tMaxX - tMaxY).abs() <= 1e-9) {
        nextX += stepX;
        nextY += stepY;
        tMaxX += tDeltaX;
        tMaxY += tDeltaY;
      } else if (tMaxX < tMaxY) {
        nextX += stepX;
        tMaxX += tDeltaX;
      } else {
        nextY += stepY;
        tMaxY += tDeltaY;
      }
      if (nextX < 0 || nextY < 0 || nextX >= columns || nextY >= rows) {
        return false;
      }
      if (!_openCell(grid, nextX, nextY)) return false;
      final sx = nextX - x;
      final sy = nextY - y;
      if (sx != 0 && sy != 0) {
        if (!_openCell(grid, x + sx, y) || !_openCell(grid, x, y + sy)) {
          return false;
        }
      }
      if (!_linked(grid, x, y, sx, sy)) return false;
      x = nextX;
      y = nextY;
      if (x == endX && y == endY) return true;
    }
    return false;
  }

  bool _openCell(_WalkGrid grid, int x, int y) => grid.open[_index(x, y)] != 0;

  bool _linked(_WalkGrid grid, int x, int y, int dx, int dy) {
    final dir = _directionIndex(dx, dy);
    if (dir < 0) return false;
    return (grid.links[_index(x, y)] & (1 << dir)) != 0;
  }

  List<int> _search(
    _WalkGrid grid,
    int sx,
    int sy,
    int gx,
    int gy,
    Offset goal,
  ) {
    final buffers = _buffers..begin(columns * rows);
    final open = buffers.heap;
    final startId = _index(sx, sy);
    buffers.discover(startId);
    buffers.g[startId] = 0;
    buffers.parent[startId] = -1;
    open.pushOrDecrease(startId, _heuristic(sx, sy, gx, gy) * 1.001);
    expandedNodes = 0;
    visitedNodes = 1;
    var closest = startId;
    var closestDist = _goalDistance(grid, startId, goal);
    final goalId = _index(gx, gy);
    final cap = expansionCap;

    while (open.isNotEmpty && expandedNodes < cap) {
      final current = open.pop();
      if (buffers.closed[current] == buffers.stamp) continue;
      buffers.closed[current] = buffers.stamp;
      expandedNodes++;
      if (current == goalId) {
        closest = current;
        break;
      }
      final hereDist = _goalDistance(grid, current, goal);
      if (hereDist < closestDist) {
        closestDist = hereDist;
        closest = current;
      }
      final x = current % columns;
      final y = current ~/ columns;
      final mask = grid.links[current];
      for (var dir = 0; dir < 8; dir++) {
        if ((mask & (1 << dir)) == 0) continue;
        final nx = x + _dx[dir];
        final ny = y + _dy[dir];
        final next = _index(nx, ny);
        if (buffers.closed[next] == buffers.stamp) continue;
        final step = _dx[dir] == 0 || _dy[dir] == 0 ? 1.0 : math.sqrt2;
        _relax(
          buffers,
          open,
          next,
          buffers.g[current] + step,
          current,
          nx,
          ny,
          gx,
          gy,
        );
      }
    }

    final reached =
        buffers.seen[goalId] == buffers.stamp && buffers.g[goalId].isFinite;
    return _rebuild(buffers, reached ? goalId : closest, startId);
  }

  void _relax(
    _SearchBuffers buffers,
    _MinHeap open,
    int next,
    double cost,
    int parent,
    int nx,
    int ny,
    int gx,
    int gy,
  ) {
    final fresh = buffers.seen[next] != buffers.stamp;
    if (fresh) {
      buffers.discover(next);
      visitedNodes++;
    } else if (cost >= buffers.g[next]) {
      return;
    }
    buffers.g[next] = cost;
    buffers.parent[next] = parent;
    open.pushOrDecrease(next, cost + _heuristic(nx, ny, gx, gy) * 1.001);
  }

  List<int> _rebuild(_SearchBuffers buffers, int end, int startId) {
    if (buffers.seen[end] != buffers.stamp || buffers.g[end].isInfinite) {
      return const [];
    }
    final reversed = <int>[];
    var cursor = end;
    final guard = columns * rows + 1;
    var steps = 0;
    while (cursor != -1 && steps++ < guard) {
      reversed.add(cursor);
      if (cursor == startId) break;
      cursor = buffers.parent[cursor];
    }
    return reversed.reversed.toList(growable: false);
  }

  double _goalDistance(_WalkGrid grid, int id, Offset goal) {
    if (grid.open[id] == 0) return double.infinity;
    final dx = grid.sampleX[id] - goal.dx;
    final dy = grid.sampleY[id] - goal.dy;
    return dx * dx + dy * dy;
  }

  (int, int)? _openCellNear(_WalkGrid grid, Offset point) {
    final origin = _cellOf(point);
    if (grid.open[_index(origin.$1, origin.$2)] != 0) return origin;
    for (var radius = 1; radius <= 3; radius++) {
      for (var dy = -radius; dy <= radius; dy++) {
        for (var dx = -radius; dx <= radius; dx++) {
          if (dx.abs() != radius && dy.abs() != radius) continue;
          final x = origin.$1 + dx;
          final y = origin.$2 + dy;
          if (x < 0 || y < 0 || x >= columns || y >= rows) continue;
          if (grid.open[_index(x, y)] != 0) return (x, y);
        }
      }
    }
    return null;
  }

  Offset? _sampleCell(int x, int y) {
    if (x < 0 || y < 0 || x >= columns || y >= rows) return null;
    final cx = (x + 0.5) * cell;
    final cy = (y + 0.5) * cell;
    if (walkable(Offset(cx, cy))) return Offset(cx, cy);
    final inset = cell * 0.32;
    const ox = <double>[-1, 1, 0, 0, -1, 1, -1, 1];
    const oy = <double>[0, 0, -1, 1, -1, -1, 1, 1];
    for (var i = 0; i < 8; i++) {
      final sx = cx + ox[i] * inset;
      final sy = cy + oy[i] * inset;
      if (sx < 0 || sy < 0 || sx > size.width || sy > size.height) continue;
      if (walkable(Offset(sx, sy))) return Offset(sx, sy);
    }
    return null;
  }

  Offset _sampleOf(_WalkGrid grid, int id) =>
      Offset(grid.sampleX[id], grid.sampleY[id]);

  (int, int) _cellOf(Offset point) {
    final x = (point.dx / cell).floor().clamp(0, columns - 1);
    final y = (point.dy / cell).floor().clamp(0, rows - 1);
    return (x, y);
  }

  int _index(int x, int y) => y * columns + x;

  double _heuristic(int x, int y, int gx, int gy) {
    final dx = (x - gx).abs();
    final dy = (y - gy).abs();
    return math.max(dx, dy) + (math.sqrt2 - 1) * math.min(dx, dy);
  }
}

const _dx = <int>[1, -1, 0, 0, 1, 1, -1, -1];
const _dy = <int>[0, 0, 1, -1, 1, -1, 1, -1];
const _opposite = <int>[1, 0, 3, 2, 7, 6, 5, 4];

class _WalkGrid {
  _WalkGrid.allocate(this.columns, this.rows, this.generation)
    : open = Uint8List(columns * rows),
      sampleX = Float32List(columns * rows),
      sampleY = Float32List(columns * rows),
      links = Uint8List(columns * rows);

  final int columns;
  final int rows;
  final int generation;
  final Uint8List open;
  final Float32List sampleX;
  final Float32List sampleY;
  final Uint8List links;
}

int _directionIndex(int dx, int dy) {
  for (var dir = 0; dir < 8; dir++) {
    if (_dx[dir] == dx && _dy[dir] == dy) return dir;
  }
  return -1;
}

class _SearchBuffers {
  Float64List g = Float64List(0);
  Int32List parent = Int32List(0);
  Uint32List seen = Uint32List(0);
  Uint32List closed = Uint32List(0);
  final _MinHeap heap = _MinHeap();
  int stamp = 0;

  void begin(int count) {
    if (g.length != count) {
      g = Float64List(count);
      parent = Int32List(count);
      seen = Uint32List(count);
      closed = Uint32List(count);
      stamp = 0;
    }
    stamp++;
    if (stamp == 0) {
      seen.fillRange(0, seen.length, 0);
      closed.fillRange(0, closed.length, 0);
      stamp = 1;
    }
    heap.begin(count, stamp);
  }

  void discover(int id) {
    seen[id] = stamp;
    g[id] = double.infinity;
    parent[id] = -1;
  }
}

class _MinHeap {
  final List<int> _ids = [];
  final List<double> _scores = [];
  Int32List _pos = Int32List(0);
  Uint32List _posStamp = Uint32List(0);
  int _stamp = 0;

  bool get isNotEmpty => _ids.isNotEmpty;

  void begin(int count, int stamp) {
    if (_pos.length != count) {
      _pos = Int32List(count);
      _posStamp = Uint32List(count);
    }
    _stamp = stamp;
    _ids.clear();
    _scores.clear();
  }

  bool _contains(int id) => _posStamp[id] == _stamp && _pos[id] >= 0;

  /// Inserts [id], or lowers its score when it is already queued.
  void pushOrDecrease(int id, double score) {
    if (_contains(id)) {
      final index = _pos[id];
      if (score >= _scores[index]) return;
      _scores[index] = score;
      _siftUp(index);
      return;
    }
    _ids.add(id);
    _scores.add(score);
    final index = _ids.length - 1;
    _pos[id] = index;
    _posStamp[id] = _stamp;
    _siftUp(index);
  }

  int pop() {
    final id = _ids.first;
    _pos[id] = -1;
    final lastId = _ids.removeLast();
    final lastScore = _scores.removeLast();
    if (_ids.isEmpty) return id;
    _ids[0] = lastId;
    _scores[0] = lastScore;
    _pos[lastId] = 0;
    _siftDown(0);
    return id;
  }

  void _siftUp(int index) {
    while (index > 0) {
      final parent = (index - 1) >> 1;
      if (_scores[parent] <= _scores[index]) break;
      _swap(index, parent);
      index = parent;
    }
  }

  void _siftDown(int index) {
    while (true) {
      final left = index * 2 + 1;
      final right = left + 1;
      var best = index;
      if (left < _ids.length && _scores[left] < _scores[best]) best = left;
      if (right < _ids.length && _scores[right] < _scores[best]) best = right;
      if (best == index) break;
      _swap(index, best);
      index = best;
    }
  }

  void _swap(int a, int b) {
    final id = _ids[a];
    _ids[a] = _ids[b];
    _ids[b] = id;
    _pos[_ids[a]] = a;
    _pos[_ids[b]] = b;
    final score = _scores[a];
    _scores[a] = _scores[b];
    _scores[b] = score;
  }
}

/// Follows a traced walk path at a constant speed.
class WalkTrip {
  Offset position = Offset.zero;
  double facing = 0;
  bool moving = false;
  final List<Offset> _waypoints = [];
  int _index = 0;

  bool get hasPath => _index < _waypoints.length;

  Offset? get destination => _waypoints.isEmpty ? null : _waypoints.last;

  List<Offset> get remaining {
    if (!hasPath) return const [];
    return [position, ..._waypoints.skip(_index)];
  }

  void reset(Offset start, {double facing = 0}) {
    position = start;
    this.facing = facing;
    moving = false;
    _waypoints.clear();
    _index = 0;
  }

  void follow(List<Offset> path) {
    _waypoints
      ..clear()
      ..addAll(path);
    _index = 0;
    moving = path.isNotEmpty;
    if (path.isEmpty) return;
    if ((path.first - position).distance <= 0.5) _index = 1;
    if (_index >= _waypoints.length) {
      position = path.last;
      moving = false;
    }
  }

  void stop() {
    _waypoints.clear();
    _index = 0;
    moving = false;
  }

  void scale(double sx, double sy) {
    position = Offset(position.dx * sx, position.dy * sy);
    for (var i = 0; i < _waypoints.length; i++) {
      final point = _waypoints[i];
      _waypoints[i] = Offset(point.dx * sx, point.dy * sy);
    }
  }

  void tick(
    double dt,
    double speed, {
    bool Function(Offset from, Offset to)? canStep,
    double arriveRadius = 6,
  }) {
    if (!hasPath) {
      moving = false;
      return;
    }
    var remainingDistance = speed * dt;
    moving = true;
    while (remainingDistance > 0 && hasPath) {
      final target = _waypoints[_index];
      final delta = target - position;
      final distance = delta.distance;
      if (distance <= arriveRadius || distance <= remainingDistance) {
        if (!_allowed(position, target, canStep)) {
          if (!_slide(target, canStep)) {
            stop();
            return;
          }
        } else {
          if (distance > 0.001) {
            facing = math.atan2(delta.dy, delta.dx);
          }
          position = target;
        }
        remainingDistance -= distance;
        _index++;
        continue;
      }
      final direction = delta / distance;
      final next = position + direction * remainingDistance;
      if (!_allowed(position, next, canStep)) {
        if (!_slide(next, canStep)) {
          stop();
          return;
        }
      } else {
        position = next;
        facing = math.atan2(direction.dy, direction.dx);
      }
      remainingDistance = 0;
    }
    if (!hasPath) moving = false;
  }

  bool _allowed(
    Offset from,
    Offset to,
    bool Function(Offset from, Offset to)? canStep,
  ) {
    if (canStep == null) return true;
    final distance = (to - from).distance;
    final steps = math.max(1, (distance / 4).ceil());
    var previous = from;
    for (var i = 1; i <= steps; i++) {
      final point = Offset.lerp(from, to, i / steps)!;
      if (!canStep(previous, point)) return false;
      previous = point;
    }
    return true;
  }

  bool _slide(Offset target, bool Function(Offset from, Offset to)? canStep) {
    final horizontal = Offset(target.dx, position.dy);
    final vertical = Offset(position.dx, target.dy);
    if ((horizontal - position).distance > 0.4 &&
        _allowed(position, horizontal, canStep)) {
      facing = target.dx >= position.dx ? 0 : math.pi;
      position = horizontal;
      return true;
    }
    if ((vertical - position).distance > 0.4 &&
        _allowed(position, vertical, canStep)) {
      facing = target.dy >= position.dy ? math.pi / 2 : -math.pi / 2;
      position = vertical;
      return true;
    }
    return false;
  }
}

/// Dashed route and destination marker for a traced walk.
class WalkPathPainter extends CustomPainter {
  const WalkPathPainter({
    required this.points,
    this.elapsed = 0,
    this.scale = 1,
    this.color = StagePalette.darkInk,
    this.markerColor = StagePalette.coral,
  });

  final List<Offset> points;
  final double elapsed;
  final double scale;
  final Color color;
  final Color markerColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final line = Paint()
      ..color = color.withValues(alpha: 0.72)
      ..strokeWidth = 2 * scale
      ..strokeCap = StrokeCap.round;
    final dashLength = 10 * scale;
    final step = 17 * scale;
    for (var i = 1; i < points.length; i++) {
      final from = points[i - 1];
      final to = points[i];
      final delta = to - from;
      final distance = delta.distance;
      if (distance < 1) continue;
      final direction = delta / distance;
      for (var offset = 0.0; offset < distance; offset += step) {
        canvas.drawLine(
          from + direction * offset,
          from + direction * math.min(offset + dashLength, distance),
          line,
        );
      }
    }
    final end = points.last;
    canvas.drawCircle(
      end,
      (7 + math.sin(elapsed * 8) * 1.6) * scale,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2 * scale
        ..color = markerColor,
    );
    canvas.drawCircle(end, 2.5 * scale, Paint()..color = markerColor);
  }

  @override
  bool shouldRepaint(WalkPathPainter oldDelegate) =>
      oldDelegate.elapsed != elapsed ||
      oldDelegate.scale != scale ||
      oldDelegate.color != color ||
      oldDelegate.markerColor != markerColor ||
      oldDelegate.points.length != points.length ||
      !_samePoints(oldDelegate.points, points);

  static bool _samePoints(List<Offset> a, List<Offset> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
