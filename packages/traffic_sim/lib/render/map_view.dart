import 'dart:math' as math;

import '../sim/camera.dart';
import '../sim/car.dart';
import '../sim/palette.dart';
import '../sim/road.dart';
import '../sim/simulation.dart';
import '../sim/vec2.dart';
import 'renderer.dart';

/// Draws one simulation frame using only [Renderer] calls.
void drawMap(Renderer renderer, Simulation sim, Camera camera) {
  final map = sim.map;
  final palette = map.palette;
  renderer.pushTransform(camera.worldToScreen(Vec2.zero), 0, camera.zoom);

  final width = map.boundsMax.x - map.boundsMin.x;
  final height = map.boundsMax.y - map.boundsMin.y;
  renderer.drawPolygon([
    map.boundsMin,
    Vec2(map.boundsMin.x + width, map.boundsMin.y),
    map.boundsMax,
    Vec2(map.boundsMin.x, map.boundsMin.y + height),
  ], palette.land);

  for (final park in map.parks) {
    renderer.drawPolygon(_smoothClosed(park), palette.patch);
  }
  for (final water in map.water) {
    renderer.drawPolygon(_smoothClosed(water), palette.water);
    _grid(renderer, water, palette.ink);
  }
  for (final water in map.water) {
    renderer.drawPath(_smoothClosed(water), width: 10, color: palette.accent);
  }

  _shadows(renderer, sim, palette);
  _roads(renderer, sim, palette);
  _highways(renderer, sim, palette);
  _bridges(renderer, sim, palette);
  _buildings(renderer, sim, palette);
  _cars(renderer, sim, palette);
  _trees(renderer, sim, palette);

  for (final label in map.labels) {
    renderer.drawText(
      label.text,
      label.pos,
      size: 13,
      color: palette.ink,
      letterSpacing: 2.4,
    );
  }
  renderer.drawText(
    map.name.toUpperCase(),
    map.boundsMin + const Vec2(24, 28),
    size: 16,
    color: palette.ink,
    letterSpacing: 3,
  );
  renderer.popTransform();
}

void _shadows(Renderer renderer, Simulation sim, Palette palette) {
  final shade = (palette.ink & 0x00FFFFFF) | 0x33000000;
  for (final house in sim.map.houses) {
    renderer.drawRoundedRect(
      house.pos + const Vec2(8, 8),
      const Vec2(16, 12),
      0,
      2,
      shade,
    );
  }
  for (final dest in sim.map.destinations) {
    renderer.drawRoundedRect(
      dest.pos + const Vec2(10, 10),
      const Vec2(28, 22),
      0,
      3,
      shade,
    );
  }
  for (final car in sim.cars) {
    if (!car.active) continue;
    renderer.drawRoundedRect(
      sim.drawPosition(car) + const Vec2(3, 3),
      Vec2(sim.config.carWidth, sim.config.carLength),
      car.heading,
      1.2,
      shade,
    );
  }
}

void _roads(Renderer renderer, Simulation sim, Palette palette) {
  for (final edge in sim.map.edges.values) {
    if (edge.isHighway) continue;
    renderer.drawPath(edge.points, width: 16, color: palette.curb);
    renderer.drawPath(edge.points, width: 12, color: palette.road);
  }
  for (final node in sim.map.nodes.values) {
    if (node.type == NodeType.roundabout) {
      renderer.drawCircle(node.pos, 16, palette.curb);
      renderer.drawCircle(node.pos, 11, palette.road);
      renderer.drawCircle(node.pos, 4, palette.ink);
    } else if (node.type == NodeType.junction) {
      renderer.drawCircle(node.pos, 4.5, palette.ink);
      renderer.drawCircle(node.pos, 3, 0xFFFFFFFF);
    }
  }
}

void _highways(Renderer renderer, Simulation sim, Palette palette) {
  for (final edge in sim.map.edges.values) {
    if (!edge.isHighway) continue;
    final ribbon = (palette.accent & 0x00FFFFFF) | 0x99000000;
    renderer.drawPath(edge.points, width: 18, color: ribbon);
    final mid = edge.pointAt(edge.length * 0.5);
    renderer.drawRoundedRect(mid, const Vec2(16, 12), 0, 2, palette.ink);
    renderer.drawText(
      '${edge.highwayNumber}',
      mid + const Vec2(-3, 4),
      size: 9,
      color: palette.land,
    );
  }
}

void _bridges(Renderer renderer, Simulation sim, Palette palette) {
  for (final edge in sim.map.edges.values) {
    if (!edge.isBridge) continue;
    final mid = edge.pointAt(edge.length * 0.5);
    final tangent = edge.tangentAt(edge.length * 0.5);
    final side = tangent.normal.normalized * 10;
    renderer.drawPath(
      [mid - tangent * 4 + side, mid - tangent * 4 - side],
      width: 3,
      color: palette.ink,
      round: false,
    );
    renderer.drawPath(
      [mid + tangent * 4 + side, mid + tangent * 4 - side],
      width: 3,
      color: palette.ink,
      round: false,
    );
  }
}

void _buildings(Renderer renderer, Simulation sim, Palette palette) {
  for (final house in sim.map.houses) {
    final color = palette.building(house.colorId);
    renderer.drawRoundedRect(
      house.pos + const Vec2(0, 3),
      const Vec2(16, 10),
      0,
      2,
      color,
    );
    renderer.drawRoundedRect(house.pos, const Vec2(16, 8), 0, 2, _lift(color));
  }
  for (final dest in sim.map.destinations) {
    renderer.drawRoundedRect(dest.pos, const Vec2(46, 36), 0, 6, palette.curb);
    final color = palette.building(dest.colorId);
    for (var i = 0; i < 3; i++) {
      renderer.drawRoundedRect(
        dest.pos + Vec2(0, -4.0 * i),
        const Vec2(22, 16),
        0,
        2,
        i.isEven ? color : _lift(color),
      );
    }
    renderer.drawCircle(dest.pos + const Vec2(0, -16), 3.5, palette.ink);
    final pins = dest.demand.clamp(1, 4);
    for (var i = 0; i < pins; i++) {
      renderer.drawCircle(dest.pos + Vec2(-9.0 + i * 6, 14), 2, palette.accent);
    }
  }
}

void _cars(Renderer renderer, Simulation sim, Palette palette) {
  for (final car in sim.cars) {
    if (!car.active) continue;
    final fade = car.state == CarState.parking ? car.parkFade : 1.0;
    final color = _fade(palette.building(car.colorId), fade);
    final scale = car.state == CarState.parking ? 0.6 + 0.4 * fade : 1.0;
    renderer.drawRoundedRect(
      sim.drawPosition(car),
      Vec2(sim.config.carWidth * scale, sim.config.carLength * scale),
      car.heading + math.pi / 2,
      1.2,
      color,
    );
  }
}

void _trees(Renderer renderer, Simulation sim, Palette palette) {
  final leaf = palette.patch;
  for (var i = 0; i < sim.map.parks.length; i++) {
    final park = sim.map.parks[i];
    if (park.isEmpty) continue;
    final origin = park.first;
    renderer.drawCircle(origin + const Vec2(6, 4), 5, leaf);
    renderer.drawCircle(origin + const Vec2(11, 6), 4, leaf);
    renderer.drawCircle(origin + const Vec2(8, 9), 3.5, leaf);
  }
}

void _grid(Renderer renderer, List<Vec2> water, int ink) {
  if (water.isEmpty) return;
  var minX = water.first.x;
  var maxX = water.first.x;
  var minY = water.first.y;
  var maxY = water.first.y;
  for (final point in water) {
    minX = math.min(minX, point.x);
    maxX = math.max(maxX, point.x);
    minY = math.min(minY, point.y);
    maxY = math.max(maxY, point.y);
  }
  final line = (ink & 0x00FFFFFF) | 0x22000000;
  for (var x = minX; x <= maxX; x += 28) {
    renderer.drawPath(
      [Vec2(x, minY), Vec2(x, maxY)],
      width: 1,
      color: line,
      round: false,
    );
  }
  for (var y = minY; y <= maxY; y += 28) {
    renderer.drawPath(
      [Vec2(minX, y), Vec2(maxX, y)],
      width: 1,
      color: line,
      round: false,
    );
  }
}

List<Vec2> _smoothClosed(List<Vec2> ring) {
  if (ring.length < 3) return ring;
  final closed = [...ring, ring.first, ring[1]];
  return smoothPolyline(closed, steps: 4);
}

int _lift(int color) {
  final a = (color >> 24) & 0xFF;
  final r = math.min(255, ((color >> 16) & 0xFF) + 28);
  final g = math.min(255, ((color >> 8) & 0xFF) + 28);
  final b = math.min(255, (color & 0xFF) + 28);
  return (a << 24) | (r << 16) | (g << 8) | b;
}

int _fade(int color, double fade) {
  final a = (((color >> 24) & 0xFF) * fade).round().clamp(0, 255);
  return (a << 24) | (color & 0x00FFFFFF);
}
