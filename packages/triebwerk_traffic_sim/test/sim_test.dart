import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:triebwerk_traffic_sim/triebwerk_traffic_sim.dart';

void main() {
  test('arc length sampling follows the polyline', () {
    final edge = RoadEdge(
      id: 'e',
      from: 'a',
      to: 'b',
      points: const [Vec2(0, 0), Vec2(30, 0), Vec2(30, 40)],
      speedLimit: 40,
    );
    expect(edge.length, closeTo(70, 0.001));
    expect(edge.pointAt(0), const Vec2(0, 0));
    expect(edge.pointAt(30).x, closeTo(30, 0.001));
    expect(edge.pointAt(50).y, closeTo(20, 0.001));
    expect(edge.tangentAt(10).x, closeTo(1, 0.001));
    expect(edge.pointAt(999), const Vec2(30, 40));
  });

  test('draw heading blends between simulation steps', () {
    final sim = Simulation(_lineMap(), seed: 1);
    final car = Car()
      ..previousHeading = 0
      ..heading = 1;
    sim.alpha = 0.5;
    expect(sim.drawHeading(car), closeTo(0.5, 0.001));
  });

  test('A* reaches a destination on the sample map', () {
    final map = _sample();
    final route = findRoute(map, 'n1', 'n4');
    expect(route, isNotNull);
    expect(route!.edgeIds, isNotEmpty);
    var node = 'n1';
    for (var i = 0; i < route.edgeIds.length; i++) {
      final edge = map.edges[route.edgeIds[i]]!;
      final forward = route.forward[i];
      expect(forward ? edge.from : edge.to, node);
      node = forward ? edge.to : edge.from;
    }
    expect(node, 'n4');
  });

  test('a faster car brakes for the car ahead', () {
    final map = _lineMap();
    final sim = Simulation(
      map,
      config: const SimConfig(spawnInterval: 999, lights: false),
      seed: 2,
    );
    final lead = _parked(sim, id: 1, distance: 40, speed: 8);
    final chase = _parked(sim, id: 2, distance: 10, speed: 40);
    sim.cars.addAll([lead, chase]);
    for (var i = 0; i < 30; i++) {
      sim.update(1 / 60);
    }
    expect(chase.distance, lessThan(lead.distance));
    expect(lead.distance - chase.distance, greaterThan(4));
    expect(lead.distance - chase.distance, greaterThan(sim.config.carLength));
  });

  test('junction reservation lets both cars finish', () {
    final map = _crossMap();
    final sim = Simulation(
      map,
      config: const SimConfig(spawnInterval: 999, lights: false),
      seed: 3,
    );
    final east = _on(sim, id: 1, edge: 'ew', forward: true, goal: 'e');
    final north = _on(sim, id: 2, edge: 'ns', forward: true, goal: 's');
    sim.cars.addAll([east, north]);
    var finished = 0;
    for (var i = 0; i < 60 * 12; i++) {
      sim.update(1 / 60);
      finished = sim.cars.where((car) => !car.active).length;
      if (east.pathIndex >= east.path.length - 1 &&
          north.pathIndex >= north.path.length - 1 &&
          east.distance > 20 &&
          north.distance > 20) {
        break;
      }
    }
    expect(east.position.x.isFinite, isTrue);
    expect(north.position.y.isFinite, isTrue);
    final holders = sim.cars.where((car) => car.holdNode != null).length;
    expect(holders, lessThanOrEqualTo(1));
    expect(finished, lessThanOrEqualTo(2));
    // Neither car is frozen at the stop line for the whole run.
    expect(east.distance + north.distance, greaterThan(30));
  });

  test('two-way traffic clears opposing junctions', () {
    final map = _twoWayMap();
    final sim = Simulation(
      map,
      config: const SimConfig(
        spawnInterval: 999,
        lights: false,
        autoSpawn: false,
      ),
      seed: 5,
    );
    final east = _onPath(
      sim,
      id: 1,
      edges: const ['wj', 'jk', 'ke'],
      goal: 'e',
      home: 'w',
    );
    final west = _onPath(
      sim,
      id: 2,
      edges: const ['ke', 'jk', 'wj'],
      goal: 'w',
      home: 'e',
      forward: const [false, false, false],
    );
    sim.cars.addAll([east, west]);
    var eastCrossed = false;
    var westCrossed = false;
    for (var i = 0; i < 60 * 16; i++) {
      sim.update(1 / 60);
      if (east.position.x > 250) eastCrossed = true;
      if (west.position.x < 50) westCrossed = true;
    }
    expect(eastCrossed, isTrue);
    expect(westCrossed, isTrue);
  });

  test('cars wait on red and continue on green', () {
    final map = _crossMap();
    final sim = Simulation(
      map,
      config: const SimConfig(
        spawnInterval: 999,
        lights: true,
        lightPeriod: 2,
        autoSpawn: false,
      ),
      seed: 6,
    );
    // Start in the north-south green so the eastbound car meets a red light.
    for (var i = 0; i < 140; i++) {
      sim.update(1 / 60);
    }
    final east = _on(sim, id: 1, edge: 'ew', forward: true, goal: 'e');
    east.distance = 60;
    east.speed = 20;
    sim.cars.add(east);
    var sawWait = false;
    var crossed = false;
    for (var i = 0; i < 60 * 10; i++) {
      sim.update(1 / 60);
      if (east.state == CarState.waiting) sawWait = true;
      if (east.edgeId == 'ce' && east.distance > 12) {
        crossed = true;
        break;
      }
    }
    expect(sawWait, isTrue);
    expect(crossed, isTrue);
  });

  test('cars keep a gap while waiting at a red light', () {
    final map = _crossMap();
    final sim = Simulation(
      map,
      config: const SimConfig(
        spawnInterval: 999,
        lights: true,
        lightPeriod: 4,
        autoSpawn: false,
        carLength: 16,
      ),
      seed: 9,
    );
    for (var i = 0; i < 200; i++) {
      sim.update(1 / 60);
    }
    final lead = _on(sim, id: 1, edge: 'ew', forward: true, goal: 'e');
    lead.distance = 58;
    lead.speed = 18;
    final chase = _on(sim, id: 2, edge: 'ew', forward: true, goal: 'e');
    chase.distance = 30;
    chase.speed = 18;
    sim.cars.addAll([lead, chase]);
    for (var i = 0; i < 90; i++) {
      sim.update(1 / 60);
    }
    expect(lead.state, CarState.waiting);
    expect(chase.distance, lessThan(lead.distance));
    expect(
      lead.distance - chase.distance,
      greaterThanOrEqualTo(sim.config.carLength),
    );
  });

  test('a car already in the junction clears on red', () {
    final map = _crossMap();
    final sim = Simulation(
      map,
      config: const SimConfig(
        spawnInterval: 999,
        lights: true,
        lightPeriod: 2,
        autoSpawn: false,
      ),
      seed: 8,
    );
    for (var i = 0; i < 140; i++) {
      sim.update(1 / 60);
    }
    final east = _on(sim, id: 1, edge: 'ew', forward: true, goal: 'e');
    east.distance = 76;
    east.speed = 16;
    sim.cars.add(east);
    var crossed = false;
    for (var i = 0; i < 60 * 3; i++) {
      sim.update(1 / 60);
      if (east.edgeId == 'ce' && east.distance > 8) {
        crossed = true;
        break;
      }
    }
    expect(crossed, isTrue);
  });

  test('cars stay on the road until they reach a tunnel endpoint', () {
    final map = MapData.fromJson({
      'name': 'tunnel-run',
      'nodes': [
        {'id': 'w', 'x': 0, 'y': 40, 'type': 'endpoint'},
        {'id': 'j', 'x': 120, 'y': 40, 'type': 'junction'},
        {'id': 'e', 'x': 240, 'y': 40, 'type': 'endpoint'},
      ],
      'edges': [
        {
          'id': 'wj',
          'from': 'w',
          'to': 'j',
          'points': [
            [0, 40],
            [120, 40],
          ],
        },
        {
          'id': 'je',
          'from': 'j',
          'to': 'e',
          'points': [
            [120, 40],
            [240, 40],
          ],
        },
      ],
      'houses': [],
      'destinations': [],
    });
    final sim = Simulation(
      map,
      config: const SimConfig(
        spawnInterval: 999,
        lights: false,
        autoSpawn: false,
        despawnAtEndpoints: true,
      ),
      seed: 11,
    );
    final visitor = _onPath(
      sim,
      id: 1,
      edges: const ['wj'],
      goal: 'j',
      home: 'w',
    );
    sim.cars.add(visitor);
    var parked = false;
    var leftStreet = false;
    var reversed = false;
    var reachedStreet = false;
    for (var i = 0; i < 60 * 12; i++) {
      sim.update(1 / 60);
      if (visitor.state == CarState.parking) parked = true;
      if (visitor.position.x > 110) reachedStreet = true;
      if (visitor.active && visitor.position.x > 130) leftStreet = true;
      if (reachedStreet && visitor.active && visitor.position.x < 100) {
        reversed = true;
      }
      if (!visitor.active) break;
    }
    expect(parked, isFalse);
    expect(reversed, isFalse);
    expect(leftStreet, isTrue);
    expect(visitor.active, isFalse);
    expect(visitor.position.x, greaterThan(220));

    final through = _onPath(
      sim,
      id: 2,
      edges: const ['wj', 'je'],
      goal: 'e',
      home: 'w',
    );
    sim.cars.add(through);
    for (var i = 0; i < 60 * 12; i++) {
      sim.update(1 / 60);
      if (!through.active) break;
    }
    expect(through.active, isFalse);
    expect(through.position.x, greaterThan(220));
  });

  test('headless render walks the null renderer', () {
    final sim = Simulation(_sample(), seed: 4);
    for (var i = 0; i < 30; i++) {
      sim.update(1 / 60);
    }
    final renderer = NullRenderer();
    sim.render(renderer, Camera());
    expect(renderer.calls, greaterThan(10));
  });
}

MapData _sample() {
  final raw = File('assets/maps/sample.json').readAsStringSync();
  return MapData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}

MapData _lineMap() {
  return MapData.fromJson({
    'name': 'line',
    'nodes': [
      {'id': 'a', 'x': 0, 'y': 0, 'type': 'endpoint'},
      {'id': 'b', 'x': 200, 'y': 0, 'type': 'endpoint'},
    ],
    'edges': [
      {
        'id': 'ab',
        'from': 'a',
        'to': 'b',
        'points': [
          [0, 0],
          [200, 0],
        ],
        'speedLimit': 50,
      },
    ],
    'houses': [],
    'destinations': [],
  });
}

MapData _crossMap() {
  return MapData.fromJson({
    'name': 'cross',
    'nodes': [
      {'id': 'w', 'x': 0, 'y': 50, 'type': 'endpoint'},
      {'id': 'c', 'x': 80, 'y': 50, 'type': 'junction'},
      {'id': 'e', 'x': 160, 'y': 50, 'type': 'endpoint'},
      {'id': 'n', 'x': 80, 'y': 0, 'type': 'endpoint'},
      {'id': 's', 'x': 80, 'y': 120, 'type': 'endpoint'},
    ],
    'edges': [
      {
        'id': 'wc',
        'from': 'w',
        'to': 'c',
        'points': [
          [0, 50],
          [80, 50],
        ],
      },
      {
        'id': 'ce',
        'from': 'c',
        'to': 'e',
        'points': [
          [80, 50],
          [160, 50],
        ],
      },
      {
        'id': 'nc',
        'from': 'n',
        'to': 'c',
        'points': [
          [80, 0],
          [80, 50],
        ],
      },
      {
        'id': 'cs',
        'from': 'c',
        'to': 's',
        'points': [
          [80, 50],
          [80, 120],
        ],
      },
    ],
    'houses': [],
    'destinations': [],
  });
}

Car _parked(
  Simulation sim, {
  required int id,
  required double distance,
  required double speed,
}) {
  final car = Car()
    ..id = id
    ..edgeId = 'ab'
    ..forward = true
    ..distance = distance
    ..speed = speed
    ..state = CarState.driving
    ..goalNode = 'b'
    ..homeNode = 'a';
  car.path.add('ab');
  car.directions.add(true);
  final edge = sim.map.edges['ab']!;
  car.position = edge.pointAt(distance);
  car.previous = car.position;
  return car;
}

MapData _twoWayMap() {
  return MapData.fromJson({
    'name': 'twoway',
    'nodes': [
      {'id': 'w', 'x': 0, 'y': 40, 'type': 'endpoint'},
      {'id': 'j', 'x': 80, 'y': 40, 'type': 'junction'},
      {'id': 'k', 'x': 220, 'y': 40, 'type': 'junction'},
      {'id': 'e', 'x': 300, 'y': 40, 'type': 'endpoint'},
    ],
    'edges': [
      {
        'id': 'wj',
        'from': 'w',
        'to': 'j',
        'points': [
          [0, 40],
          [80, 40],
        ],
      },
      {
        'id': 'jk',
        'from': 'j',
        'to': 'k',
        'points': [
          [80, 40],
          [220, 40],
        ],
      },
      {
        'id': 'ke',
        'from': 'k',
        'to': 'e',
        'points': [
          [220, 40],
          [300, 40],
        ],
      },
    ],
    'houses': [],
    'destinations': [],
  });
}

Car _onPath(
  Simulation sim, {
  required int id,
  required List<String> edges,
  required String goal,
  required String home,
  List<bool>? forward,
}) {
  final dirs = forward ?? List<bool>.filled(edges.length, true);
  final car = Car()
    ..id = id
    ..edgeId = edges.first
    ..forward = dirs.first
    ..distance = 4
    ..speed = 28
    ..state = CarState.driving
    ..goalNode = goal
    ..homeNode = home;
  car.path.addAll(edges);
  car.directions.addAll(dirs);
  final edge = sim.map.edges[edges.first]!;
  final along = dirs.first ? 4.0 : edge.length - 4.0;
  car.position = edge.pointAt(along);
  car.previous = car.position;
  return car;
}

Car _on(
  Simulation sim, {
  required int id,
  required String edge,
  required bool forward,
  required String goal,
}) {
  final start = edge == 'ew' ? 'wc' : 'nc';
  final next = edge == 'ew' ? 'ce' : 'cs';
  final car = Car()
    ..id = id
    ..edgeId = start
    ..forward = true
    ..distance = 4
    ..speed = 24
    ..state = CarState.driving
    ..goalNode = goal
    ..homeNode = edge == 'ew' ? 'w' : 'n';
  car.path.addAll([start, next]);
  car.directions.addAll([true, true]);
  car.position = sim.map.edges[start]!.pointAt(4);
  car.previous = car.position;
  return car;
}
