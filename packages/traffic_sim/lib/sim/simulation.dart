import 'dart:math' as math;

import '../render/map_view.dart';
import '../render/renderer.dart';
import 'camera.dart';
import 'car.dart';
import 'config.dart';
import 'map_data.dart';
import 'pathfind.dart';
import 'road.dart';
import 'spatial_hash.dart';
import 'vec2.dart';

/// Deterministic traffic. Call [update] with real frame time; it steps at 1/60.
class Simulation {
  Simulation(
    this.map, {
    this.config = const SimConfig(),
    int seed = 1,
    this.onArrive,
  }) : random = math.Random(seed),
       hash = SpatialHash(config.hashCell) {
    for (final house in map.houses) {
      _spawnIn[house.id] = random.nextDouble() * config.spawnInterval;
    }
  }

  final MapData map;
  final SimConfig config;
  final math.Random random;
  final SpatialHash hash;
  final void Function(Car car, String destinationId)? onArrive;
  final List<Car> cars = [];
  final List<Car> _pool = [];
  final Map<String, int> _held = {};
  final Map<String, double> _spawnIn = {};
  final List<Car> _near = [];
  double _accum = 0;
  double alpha = 0;
  double time = 0;
  int _nextId = 1;

  /// Advance by [dt] seconds using a fixed step and keep the leftover for lerp.
  void update(double dt) {
    _accum += dt;
    while (_accum >= config.step) {
      _step(config.step);
      _accum -= config.step;
    }
    alpha = _accum / config.step;
  }

  void render(Renderer renderer, Camera camera) {
    drawMap(renderer, this, camera);
  }

  /// Flip travel direction on a two-way edge. One-way edges stay one-way.
  void toggleOneWay(String edgeId) {
    final edge = map.edges[edgeId];
    if (edge == null) return;
    edge.oneWay = !edge.oneWay;
  }

  /// Cycle a junction between an open junction and a signal.
  void cycleJunction(String nodeId) {
    final node = map.nodes[nodeId];
    if (node == null) return;
    node.type = node.type == NodeType.junction
        ? NodeType.normal
        : NodeType.junction;
  }

  /// Nearest node, edge, house, or destination under [worldPos].
  String? hitTest(Vec2 worldPos) {
    String? best;
    var bestD = 18.0;
    void consider(String id, Vec2 pos) {
      final d = (pos - worldPos).length;
      if (d < bestD) {
        bestD = d;
        best = id;
      }
    }

    for (final node in map.nodes.values) {
      consider(node.id, node.pos);
    }
    for (final house in map.houses) {
      consider(house.id, house.pos);
    }
    for (final dest in map.destinations) {
      consider(dest.id, dest.pos);
    }
    return best;
  }

  /// Spawn a single car with a precomputed route. Returns null if [route] is
  /// empty or its first edge is missing from [map.edges].
  Car? spawnCar({
    required String homeNode,
    required String goalNode,
    required String destinationId,
    required int colorId,
    required Route route,
  }) {
    if (route.edgeIds.isEmpty) return null;
    if (!map.edges.containsKey(route.edgeIds.first)) return null;
    final car = _pool.isEmpty ? Car() : _pool.removeLast();
    car
      ..id = _nextId++
      ..colorId = colorId
      ..homeNode = homeNode
      ..goalNode = goalNode
      ..destinationId = destinationId
      ..returning = false
      ..state = CarState.driving
      ..speed = 0
      ..parkFade = 1
      ..holdNode = null;
    car.clearRoute();
    car.path.addAll(route.edgeIds);
    car.directions.addAll(route.forward);
    _enter(car, 0);
    cars.add(car);
    return car;
  }

  /// Validate active cars after the host edits or removes edges in [map].
  /// Cars whose current edge was removed despawn cleanly and release locks.
  void notifyGraphChanged() {
    for (final car in cars) {
      if (!car.active) continue;
      if (!map.edges.containsKey(car.edgeId)) {
        _release(car);
        car.state = CarState.despawned;
      }
    }
    cars.removeWhere((car) {
      if (car.state != CarState.despawned) return false;
      _release(car);
      _pool.add(car);
      return true;
    });
  }

  void _step(double dt) {
    time += dt;
    if (config.autoSpawn) _spawn(dt);
    hash.clear();
    for (final car in cars) {
      if (car.active && car.state != CarState.parking) hash.insert(car);
    }
    for (final car in cars) {
      if (!car.active) continue;
      car.previous = car.position;
      car.previousHeading = car.heading;
      if (car.state == CarState.parking) {
        _park(car, dt);
        continue;
      }
      _drive(car, dt);
    }
    cars.removeWhere((car) {
      if (car.state != CarState.despawned) return false;
      _release(car);
      _pool.add(car);
      return true;
    });
  }

  void _spawn(double dt) {
    for (final house in map.houses) {
      final left = (_spawnIn[house.id] ?? 0) - dt;
      if (left > 0) {
        _spawnIn[house.id] = left;
        continue;
      }
      _spawnIn[house.id] =
          config.spawnInterval * (0.45 + random.nextDouble() * 1.1) +
          random.nextDouble() * config.spawnJitter;
      final dest = _destinationFor(house.colorId);
      if (dest == null) continue;
      final route = findRoute(map, house.nodeId, dest.nodeId);
      if (route == null || route.edgeIds.isEmpty) continue;
      final car = _pool.isEmpty ? Car() : _pool.removeLast();
      car
        ..id = _nextId++
        ..colorId = house.colorId
        ..homeNode = house.nodeId
        ..goalNode = dest.nodeId
        ..destinationId = dest.id
        ..returning = false
        ..state = CarState.driving
        ..speed = 0
        ..parkFade = 1
        ..holdNode = null;
      car.clearRoute();
      car.path.addAll(route.edgeIds);
      car.directions.addAll(route.forward);
      _enter(car, 0);
      cars.add(car);
      dest.demand = math.max(0, dest.demand);
    }
  }

  Destination? _destinationFor(int colorId) {
    final matches = [
      for (final dest in map.destinations)
        if (dest.colorId == colorId) dest,
    ];
    if (matches.isEmpty) {
      return map.destinations.isEmpty ? null : map.destinations.first;
    }
    return matches[random.nextInt(matches.length)];
  }

  void _enter(Car car, int index, {bool snapHeading = true}) {
    car.pathIndex = index;
    car.edgeId = car.path[index];
    car.forward = car.directions[index];
    car.distance = 0;
    final edge = map.edges[car.edgeId]!;
    final tangent = _tangent(car, edge);
    if (snapHeading) {
      car.heading = tangent.angle;
      car.previousHeading = car.heading;
    }
    car.position = _lanePoint(car, edge);
    car.previous = car.position;
  }

  void _drive(Car car, double dt) {
    final edge = map.edges[car.edgeId];
    if (edge == null) {
      _release(car);
      car.state = CarState.despawned;
      return;
    }
    _releaseIfCleared(car, edge);
    final target = _targetSpeed(car, edge);
    if (car.speed < target) {
      car.speed = math.min(target, car.speed + config.accel * dt);
    } else {
      car.speed = math.max(target, car.speed - config.brake * dt);
    }
    if (_mustStop(car, edge)) {
      car.speed = 0;
      car.state = CarState.waiting;
    } else if (car.state == CarState.waiting) {
      car.state = CarState.driving;
    }
    var remain = car.speed * dt;
    while (remain > 0 && car.state != CarState.parking) {
      final left = edgeLength(car) - car.distance;
      if (remain < left) {
        car.distance += remain;
        remain = 0;
      } else {
        remain -= left;
        if (!_advance(car)) {
          remain = 0;
        }
      }
    }
    final current = map.edges[car.edgeId];
    if (current == null) {
      _release(car);
      car.state = CarState.despawned;
      return;
    }
    _releaseIfCleared(car, current);
    final tangent = _tangent(car, current);
    car.heading = lerpAngle(
      car.heading,
      tangent.angle,
      1 - math.exp(-4.2 * dt),
    );
    car.position = _lanePoint(car, current);
  }

  double edgeLength(Car car) => map.edges[car.edgeId]?.length ?? 0;

  bool _advance(Car car) {
    final edge = map.edges[car.edgeId];
    if (edge == null) {
      _release(car);
      car.state = CarState.despawned;
      return false;
    }
    final exitId = car.forward ? edge.to : edge.from;
    _release(car);
    if (car.pathIndex + 1 >= car.path.length) {
      _arrive(car);
      return false;
    }
    final nextEdgeId = car.path[car.pathIndex + 1];
    if (!map.edges.containsKey(nextEdgeId)) {
      car.state = CarState.despawned;
      return false;
    }
    final nextNode = map.nodes[exitId];
    if (nextNode != null &&
        (nextNode.type == NodeType.junction ||
            nextNode.type == NodeType.roundabout)) {
      if (!_claim(car, exitId)) {
        car.distance = edge.length;
        car.speed = 0;
        car.state = CarState.waiting;
        return false;
      }
    }
    _enter(car, car.pathIndex + 1, snapHeading: false);
    return true;
  }

  void _arrive(Car car) {
    if (config.despawnAtEndpoints) {
      _arriveThroughTunnel(car);
      return;
    }
    if (!car.returning) {
      car.state = CarState.parking;
      car.parkLeft = config.parkSeconds + random.nextDouble() * 0.6;
      car.speed = 0;
      _noteArrival(car);
      return;
    }
    car.state = CarState.despawned;
  }

  void _arriveThroughTunnel(Car car) {
    final nodeId = car.returning ? car.homeNode : car.goalNode;
    final node = map.nodes[nodeId];
    if (!car.returning) _noteArrival(car);
    if (car.returning || node?.type == NodeType.endpoint) {
      car.state = CarState.despawned;
      return;
    }
    final exitId = _otherTunnelExit(car.homeNode, nodeId);
    final route = exitId == null ? null : findRoute(map, nodeId, exitId);
    if (exitId == null || route == null || route.edgeIds.isEmpty) {
      car.speed = 0;
      car.state = CarState.waiting;
      return;
    }
    car.homeNode = exitId;
    car.returning = true;
    car.parkFade = 1;
    car.speed = math.max(car.speed, 8);
    car.state = CarState.driving;
    car.clearRoute();
    car.path.addAll(route.edgeIds);
    car.directions.addAll(route.forward);
    _enter(car, 0);
  }

  void _noteArrival(Car car) {
    final dest = map.destinations.cast<Destination?>().firstWhere(
      (item) => item?.id == car.destinationId,
      orElse: () => null,
    );
    if (dest != null && dest.demand > 0) dest.demand -= 1;
    final destId = car.destinationId;
    if (destId != null) onArrive?.call(car, destId);
  }

  String? _tunnelExit(String preferred) {
    if (map.nodes[preferred]?.type == NodeType.endpoint) return preferred;
    for (final node in map.nodes.values) {
      if (node.type == NodeType.endpoint) return node.id;
    }
    return null;
  }

  String? _otherTunnelExit(String home, String from) {
    final origin = map.nodes[from];
    String? best;
    var bestDist = -1.0;
    for (final node in map.nodes.values) {
      if (node.type != NodeType.endpoint || node.id == home) continue;
      final dist = origin == null ? 0.0 : (node.pos - origin.pos).length;
      if (dist > bestDist) {
        bestDist = dist;
        best = node.id;
      }
    }
    return best ?? _tunnelExit(home);
  }

  void _park(Car car, double dt) {
    car.parkLeft -= dt;
    car.parkFade = (car.parkLeft / config.parkSeconds).clamp(0, 1);
    if (car.parkLeft > 0) return;
    final route = findRoute(map, car.goalNode, car.homeNode);
    if (route == null || route.edgeIds.isEmpty) {
      car.state = CarState.despawned;
      return;
    }
    car.returning = true;
    car.parkFade = 1;
    car.state = CarState.driving;
    car.clearRoute();
    car.path.addAll(route.edgeIds);
    car.directions.addAll(route.forward);
    _enter(car, 0);
  }

  double _targetSpeed(Car car, RoadEdge edge) {
    var limit = math.min(config.maxSpeed, edge.speedLimit);
    if (edge.isHighway) limit = math.max(limit, config.highwaySpeed);
    final node = map.nodes[car.forward ? edge.to : edge.from];
    if (node?.type == NodeType.roundabout) {
      limit = math.min(limit, config.roundaboutSpeed);
    }
    final curve = edge.curvatureAt(
      car.forward ? car.distance : edge.length - car.distance,
    );
    if (curve > 0.02) {
      limit = math.min(limit, math.max(12, 18 / curve));
    }
    final gap = _gapAhead(car, edge);
    final followGap = config.carLength + 6;
    if (gap < followGap + 16) {
      final closing = car.speed;
      final desired = math.max(0, (gap - followGap) * 2.4).toDouble();
      limit = math.min(limit, desired);
      if (gap < followGap) limit = 0;
      if (closing > desired) limit = math.min(limit, desired);
    }
    return limit;
  }

  double _gapAhead(Car car, RoadEdge edge) {
    var gap = 999.0;
    hash.query(car.position.x, car.position.y, config.carLength + 28, _near);
    for (final other in _near) {
      if (other.id == car.id ||
          other.edgeId != car.edgeId ||
          other.state == CarState.parking) {
        continue;
      }
      if (other.forward != car.forward) continue;
      final delta = other.distance - car.distance;
      if (delta > 0 && delta < gap) gap = delta;
    }
    return gap;
  }

  bool _mustStop(Car car, RoadEdge edge) {
    final exitId = car.forward ? edge.to : edge.from;
    final node = map.nodes[exitId];
    if (node == null) return false;
    final left = edge.length - car.distance;
    final stopLine = config.carLength + 6;
    if (left > stopLine) return false;
    if (node.type == NodeType.roundabout && _ringBusy(exitId, car.id)) {
      return true;
    }
    if (node.type != NodeType.junction && node.type != NodeType.roundabout) {
      return false;
    }
    // Cars already past the stop line clear the box instead of freezing in it.
    final inBox = left <= 8;
    if (config.lights &&
        node.type == NodeType.junction &&
        !_green(exitId, car) &&
        !inBox) {
      return true;
    }
    final holder = _held[exitId];
    return holder != null && holder != car.id;
  }

  bool _green(String nodeId, Car car) {
    final edge = map.edges[car.edgeId];
    if (edge == null) return true;
    final along = car.forward ? car.distance : edge.length - car.distance;
    final tangent = edge.tangentAt(along);
    final eastWest = tangent.x.abs() >= tangent.y.abs();
    final period = math.max(config.lightPeriod, 1);
    final cycle = time % (period * 2);
    const yellow = 0.9;
    if (eastWest) return cycle < period - yellow;
    return cycle >= period && cycle < period * 2 - yellow;
  }

  bool _ringBusy(String nodeId, int carId) {
    for (final car in cars) {
      if (!car.active || car.id == carId) continue;
      if (car.holdNode == nodeId) return true;
    }
    return false;
  }

  bool _claim(Car car, String nodeId) {
    final holder = _held[nodeId];
    if (holder != null && holder != car.id) return false;
    _held[nodeId] = car.id;
    car.holdNode = nodeId;
    return true;
  }

  void _release(Car car) {
    final node = car.holdNode;
    if (node != null && _held[node] == car.id) _held.remove(node);
    car.holdNode = null;
  }

  /// Drop the previous junction once this car is through it, or once it is
  /// waiting at the next stop line. Holding across the whole next block lets
  /// two cars on a two-way street lock each other's exits.
  void _releaseIfCleared(Car car, RoadEdge edge) {
    if (car.holdNode == null) return;
    final clearance = config.carLength + config.laneWidth + 8;
    if (car.distance > clearance) {
      _release(car);
    }
  }

  Vec2 _tangent(Car car, RoadEdge edge) {
    final d = car.forward ? car.distance : edge.length - car.distance;
    final tangent = edge.tangentAt(d);
    return car.forward ? tangent : tangent * -1;
  }

  Vec2 _lanePoint(Car car, RoadEdge edge) {
    final d = car.forward ? car.distance : edge.length - car.distance;
    final point = edge.pointAt(d);
    final tangent = _tangent(car, edge);
    final right = tangent.normal.normalized * (config.laneWidth * 0.5);
    return point + right;
  }

  /// Interpolated draw position between the last two steps.
  Vec2 drawPosition(Car car) => car.previous.lerp(car.position, alpha);

  /// Interpolated heading between the last two steps.
  double drawHeading(Car car) =>
      lerpAngle(car.previousHeading, car.heading, alpha);
}
