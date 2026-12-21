import 'dart:math' as math;
import 'dart:ui';

import 'aquatic_rng.dart';
import 'noise.dart';

const aquaticGrid = 48;

enum WaterKind { ocean, lake, pond, river }

class WaterBody {
  const WaterBody({
    required this.kind,
    required this.center,
    required this.radius,
    required this.points,
  });

  final WaterKind kind;
  final Offset center;
  final double radius;
  final List<Offset> points;
}

class RiverChannel {
  const RiverChannel({required this.points, required this.width});

  final List<Offset> points;
  final double width;
}

/// Generated oceans, lakes, ponds, rivers, and the height/flow fields behind them.
class WaterBodies {
  WaterBodies({
    required this.seed,
    required this.oceanSide,
    required this.height,
    required this.ocean,
    required this.water,
    required this.watershed,
    required this.flowX,
    required this.flowY,
    required this.accumulation,
    required this.lakes,
    required this.ponds,
    required this.rivers,
  });

  final int seed;
  final int oceanSide;
  final List<double> height;
  final List<bool> ocean;
  final List<bool> water;
  final List<int> watershed;
  final List<double> flowX;
  final List<double> flowY;
  final List<double> accumulation;
  final List<WaterBody> lakes;
  final List<WaterBody> ponds;
  final List<RiverChannel> rivers;

  int index(int x, int y) => y * aquaticGrid + x;

  bool inOcean(double x, double y) {
    if (x < 0 || y < 0 || x > 1 || y > 1) {
      return _edgeOcean(x, y);
    }
    final gx = (x * (aquaticGrid - 1)).round().clamp(0, aquaticGrid - 1);
    final gy = (y * (aquaticGrid - 1)).round().clamp(0, aquaticGrid - 1);
    return ocean[index(gx, gy)];
  }

  bool inWater(double x, double y) {
    final gx = (x * (aquaticGrid - 1)).round().clamp(0, aquaticGrid - 1);
    final gy = (y * (aquaticGrid - 1)).round().clamp(0, aquaticGrid - 1);
    return water[index(gx, gy)];
  }

  bool _edgeOcean(double x, double y) {
    return switch (oceanSide) {
      1 => x > 0.82,
      2 => y < 0.18,
      3 => y > 0.82,
      _ => x < 0.18,
    };
  }
}

final _bodyCache = <int, WaterBodies>{};

/// Build or reuse the water bodies for [seed].
WaterBodies generateWaterBodies(int seed) {
  return _bodyCache.putIfAbsent(seed, () => _buildBodies(seed));
}

WaterBodies _buildBodies(int seed) {
  final oceanSide = seed.abs() % 4;
  final height = List<double>.filled(aquaticGrid * aquaticGrid, 0);
  final ocean = List<bool>.filled(aquaticGrid * aquaticGrid, false);

  for (var y = 0; y < aquaticGrid; y++) {
    for (var x = 0; x < aquaticGrid; x++) {
      final nx = x / (aquaticGrid - 1);
      final ny = y / (aquaticGrid - 1);
      final warped = domainWarp(
        seed + 11,
        nx,
        ny,
        amount: 0.12,
        frequency: 2.1,
      );
      final inland = _inland(warped.$1, warped.$2, oceanSide);
      final ridge =
          (fbmSimplex(seed + 21, warped.$1 * 3.1, warped.$2 * 3.1) + 1) / 2;
      height[y * aquaticGrid + x] = clamp01(0.18 + inland * 0.42 + ridge * 0.4);
      final shore =
          0.20 + 0.05 * fbmSimplex(seed + 33, warped.$1 * 3.4, warped.$2 * 3.4);
      ocean[y * aquaticGrid + x] =
          inland < shore || _onOceanEdge(nx, ny, oceanSide);
    }
  }

  _erode(height, ocean, seed);
  final watershed = _watersheds(seed);
  final flow = _flowField(height, ocean);
  final accumulation = _accumulate(flow.$1, flow.$2, ocean);
  final water = List<bool>.from(ocean);
  final lakes = _placeLakes(height, ocean, watershed, water, seed);
  final ponds = _placePonds(height, ocean, water, seed);
  _floodBasins(height, water, ocean);
  final rivers = _traceRivers(
    height,
    ocean,
    flow.$1,
    flow.$2,
    accumulation,
    water,
  );

  return WaterBodies(
    seed: seed,
    oceanSide: oceanSide,
    height: height,
    ocean: ocean,
    water: water,
    watershed: watershed,
    flowX: flow.$1,
    flowY: flow.$2,
    accumulation: accumulation,
    lakes: lakes,
    ponds: ponds,
    rivers: rivers,
  );
}

double _inland(double x, double y, int side) {
  return switch (side) {
    1 => 1 - x,
    2 => y,
    3 => 1 - y,
    _ => x,
  }.clamp(0.0, 1.0);
}

bool _onOceanEdge(double x, double y, int side) {
  return switch (side) {
    1 => x > 0.97,
    2 => y < 0.03,
    3 => y > 0.97,
    _ => x < 0.03,
  };
}

void _erode(List<double> height, List<bool> ocean, int seed) {
  final rng = AquaticRng(seed ^ 0x51f2);
  for (var drop = 0; drop < 220; drop++) {
    var x = 1 + rng.nextInt(aquaticGrid - 2);
    var y = 1 + rng.nextInt(aquaticGrid - 2);
    if (ocean[y * aquaticGrid + x]) continue;
    var sediment = 0.0;
    var speed = 1.0;
    for (var step = 0; step < 22; step++) {
      final i = y * aquaticGrid + x;
      var best = height[i];
      var nx = x;
      var ny = y;
      for (final dir in _dirs) {
        final tx = x + dir.$1;
        final ty = y + dir.$2;
        if (tx < 0 || ty < 0 || tx >= aquaticGrid || ty >= aquaticGrid) {
          continue;
        }
        final h = height[ty * aquaticGrid + tx];
        if (h < best) {
          best = h;
          nx = tx;
          ny = ty;
        }
      }
      if (nx == x && ny == y) {
        height[i] = clamp01(height[i] + sediment * 0.35);
        break;
      }
      final slope = height[i] - best;
      speed = math.sqrt(speed * speed + slope * 8);
      final capacity = math.max(0.01, slope * speed * 0.18);
      if (sediment > capacity) {
        final deposit = (sediment - capacity) * 0.3;
        height[i] = clamp01(height[i] + deposit);
        sediment -= deposit;
      } else {
        final erode = math.min(0.018, (capacity - sediment) * 0.25);
        height[i] = clamp01(height[i] - erode);
        sediment += erode;
      }
      x = nx;
      y = ny;
      if (ocean[y * aquaticGrid + x]) break;
    }
  }
}

List<int> _watersheds(int seed) {
  final rng = AquaticRng(seed ^ 0x77aa);
  final sites = <(int, int)>[
    for (var i = 0; i < 14; i++)
      (2 + rng.nextInt(aquaticGrid - 4), 2 + rng.nextInt(aquaticGrid - 4)),
  ];
  final ids = List<int>.filled(aquaticGrid * aquaticGrid, 0);
  for (var y = 0; y < aquaticGrid; y++) {
    for (var x = 0; x < aquaticGrid; x++) {
      var best = 0;
      var bestD = 1 << 30;
      for (var s = 0; s < sites.length; s++) {
        final dx = x - sites[s].$1;
        final dy = y - sites[s].$2;
        final d = dx * dx + dy * dy;
        if (d < bestD) {
          bestD = d;
          best = s;
        }
      }
      ids[y * aquaticGrid + x] = best;
    }
  }
  return ids;
}

(List<double>, List<double>) _flowField(List<double> height, List<bool> ocean) {
  final fx = List<double>.filled(aquaticGrid * aquaticGrid, 0);
  final fy = List<double>.filled(aquaticGrid * aquaticGrid, 0);
  for (var y = 0; y < aquaticGrid; y++) {
    for (var x = 0; x < aquaticGrid; x++) {
      final i = y * aquaticGrid + x;
      if (ocean[i]) continue;
      var best = height[i];
      var dx = 0.0;
      var dy = 0.0;
      for (final dir in _dirs) {
        final tx = x + dir.$1;
        final ty = y + dir.$2;
        if (tx < 0 || ty < 0 || tx >= aquaticGrid || ty >= aquaticGrid) {
          continue;
        }
        final h = height[ty * aquaticGrid + tx];
        if (h < best) {
          best = h;
          dx = dir.$1.toDouble();
          dy = dir.$2.toDouble();
        }
      }
      final len = hypot(dx, dy);
      if (len > 0) {
        fx[i] = dx / len;
        fy[i] = dy / len;
      }
    }
  }
  return (fx, fy);
}

List<double> _accumulate(
  List<double> flowX,
  List<double> flowY,
  List<bool> ocean,
) {
  final acc = List<double>.filled(aquaticGrid * aquaticGrid, 1);
  // Walk every land cell downhill and add its load to the next cell.
  for (var y = 0; y < aquaticGrid; y++) {
    for (var x = 0; x < aquaticGrid; x++) {
      var cx = x;
      var cy = y;
      final seen = <int>{};
      for (var step = 0; step < aquaticGrid; step++) {
        final i = cy * aquaticGrid + cx;
        if (!seen.add(i) || ocean[i]) break;
        final nx = (cx + flowX[i].round()).clamp(0, aquaticGrid - 1);
        final ny = (cy + flowY[i].round()).clamp(0, aquaticGrid - 1);
        if (nx == cx && ny == cy) break;
        acc[ny * aquaticGrid + nx] += 1;
        cx = nx;
        cy = ny;
      }
    }
  }
  return acc;
}

List<WaterBody> _placeLakes(
  List<double> height,
  List<bool> ocean,
  List<int> watershed,
  List<bool> water,
  int seed,
) {
  final basins = <int, (int, double)>{};
  for (var y = 2; y < aquaticGrid - 2; y++) {
    for (var x = 2; x < aquaticGrid - 2; x++) {
      final i = y * aquaticGrid + x;
      if (ocean[i]) continue;
      final id = watershed[i];
      final current = basins[id];
      if (current == null || height[i] < current.$2) {
        basins[id] = (i, height[i]);
      }
    }
  }
  final ranked = basins.values.toList()..sort((a, b) => a.$2.compareTo(b.$2));
  final lakes = <WaterBody>[];
  for (final basin in ranked) {
    if (lakes.length >= 3) break;
    if (basin.$2 > 0.52) continue;
    final x = basin.$1 % aquaticGrid;
    final y = basin.$1 ~/ aquaticGrid;
    if (_nearOcean(ocean, x, y, 4)) continue;
    final center = Offset(x / (aquaticGrid - 1), y / (aquaticGrid - 1));
    if (lakes.any((lake) => (lake.center - center).distance < 0.16)) continue;
    lakes.add(
      WaterBody(
        kind: WaterKind.lake,
        center: center,
        radius: 0.045 + (seed.abs() % 5) * 0.004,
        points: _blob(center, 0.05, seed + basin.$1),
      ),
    );
    _stampBlob(water, center, 0.05);
  }
  return lakes;
}

List<WaterBody> _placePonds(
  List<double> height,
  List<bool> ocean,
  List<bool> water,
  int seed,
) {
  final rng = AquaticRng(seed ^ 0x2c91);
  final ponds = <WaterBody>[];
  for (var attempt = 0; attempt < 40 && ponds.length < 4; attempt++) {
    final x = 3 + rng.nextInt(aquaticGrid - 6);
    final y = 3 + rng.nextInt(aquaticGrid - 6);
    final i = y * aquaticGrid + x;
    if (ocean[i] || water[i] || height[i] > 0.48) continue;
    if (!_localMinimum(height, x, y)) continue;
    final center = Offset(x / (aquaticGrid - 1), y / (aquaticGrid - 1));
    ponds.add(
      WaterBody(
        kind: WaterKind.pond,
        center: center,
        radius: 0.022,
        points: _blob(center, 0.024, seed + i),
      ),
    );
    _stampBlob(water, center, 0.024);
  }
  return ponds;
}

void _floodBasins(List<double> height, List<bool> water, List<bool> ocean) {
  for (var pass = 0; pass < 4; pass++) {
    final next = List<bool>.from(water);
    for (var y = 1; y < aquaticGrid - 1; y++) {
      for (var x = 1; x < aquaticGrid - 1; x++) {
        final i = y * aquaticGrid + x;
        if (water[i] || ocean[i]) continue;
        var wet = 0;
        for (final dir in _dirs) {
          if (water[(y + dir.$2) * aquaticGrid + (x + dir.$1)]) wet++;
        }
        if (wet >= 3 && height[i] < 0.5) next[i] = true;
      }
    }
    for (var i = 0; i < water.length; i++) {
      water[i] = next[i];
    }
  }
}

List<RiverChannel> _traceRivers(
  List<double> height,
  List<bool> ocean,
  List<double> flowX,
  List<double> flowY,
  List<double> accumulation,
  List<bool> water,
) {
  final sources = <int>[];
  for (var y = 2; y < aquaticGrid - 2; y++) {
    for (var x = 2; x < aquaticGrid - 2; x++) {
      final i = y * aquaticGrid + x;
      if (ocean[i] || water[i]) continue;
      if (accumulation[i] >= 18 && height[i] > 0.42) sources.add(i);
    }
  }
  sources.sort((a, b) => accumulation[b].compareTo(accumulation[a]));
  final rivers = <RiverChannel>[];
  final used = <int>{};
  for (final source in sources) {
    if (rivers.length >= 4) break;
    if (used.contains(source)) continue;
    final points = <Offset>[];
    var x = source % aquaticGrid;
    var y = source ~/ aquaticGrid;
    for (var step = 0; step < aquaticGrid * 2; step++) {
      final i = y * aquaticGrid + x;
      used.add(i);
      points.add(Offset(x / (aquaticGrid - 1), y / (aquaticGrid - 1)));
      water[i] = true;
      if (ocean[i] && points.length > 3) break;
      final nx = (x + flowX[i].round()).clamp(0, aquaticGrid - 1);
      final ny = (y + flowY[i].round()).clamp(0, aquaticGrid - 1);
      if (nx == x && ny == y) break;
      x = nx;
      y = ny;
    }
    if (points.length > 4) {
      rivers.add(
        RiverChannel(
          points: points,
          width: 0.008 + accumulation[source] / 1800,
        ),
      );
    }
  }
  return rivers;
}

bool _nearOcean(List<bool> ocean, int x, int y, int radius) {
  for (var oy = -radius; oy <= radius; oy++) {
    for (var ox = -radius; ox <= radius; ox++) {
      final tx = x + ox;
      final ty = y + oy;
      if (tx < 0 || ty < 0 || tx >= aquaticGrid || ty >= aquaticGrid) continue;
      if (ocean[ty * aquaticGrid + tx]) return true;
    }
  }
  return false;
}

bool _localMinimum(List<double> height, int x, int y) {
  final h = height[y * aquaticGrid + x];
  for (final dir in _dirs) {
    if (height[(y + dir.$2) * aquaticGrid + (x + dir.$1)] < h) return false;
  }
  return true;
}

void _stampBlob(List<bool> water, Offset center, double radius) {
  for (var y = 0; y < aquaticGrid; y++) {
    for (var x = 0; x < aquaticGrid; x++) {
      final nx = x / (aquaticGrid - 1);
      final ny = y / (aquaticGrid - 1);
      if (hypot(nx - center.dx, ny - center.dy) <= radius) {
        water[y * aquaticGrid + x] = true;
      }
    }
  }
}

List<Offset> _blob(Offset center, double radius, int seed) {
  return [
    for (var i = 0; i < 16; i++)
      () {
        final angle = i / 16 * math.pi * 2;
        final wobble =
            0.82 +
            0.18 *
                ((simplex2(seed, math.cos(angle) * 2, math.sin(angle) * 2) +
                        1) /
                    2);
        return Offset(
          center.dx + math.cos(angle) * radius * wobble,
          center.dy + math.sin(angle) * radius * wobble * 0.78,
        );
      }(),
  ];
}

const _dirs = <(int, int)>[
  (1, 0),
  (-1, 0),
  (0, 1),
  (0, -1),
  (1, 1),
  (1, -1),
  (-1, 1),
  (-1, -1),
];

void clearAquaticCache() => _bodyCache.clear();
