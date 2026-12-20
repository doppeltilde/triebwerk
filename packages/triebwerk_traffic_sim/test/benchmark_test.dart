import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:triebwerk_traffic_sim/triebwerk_traffic_sim.dart';

void main() {
  test('three hundred cars can step', () {
    final raw = File('assets/maps/sample.json').readAsStringSync();
    final map = MapData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    final sim = Simulation(
      map,
      config: const SimConfig(spawnInterval: 0.05, spawnJitter: 0.02),
      seed: 9,
    );
    final watch = Stopwatch()..start();
    for (var i = 0; i < 60 * 20; i++) {
      sim.update(1 / 60);
    }
    // Keep stepping after the town is busy.
    for (var i = 0; i < 120; i++) {
      sim.update(1 / 60);
    }
    watch.stop();
    expect(sim.cars.length, greaterThan(20));
    expect(watch.elapsedMilliseconds, lessThan(8000));

    // A direct crowd, independent of spawn timing.
    final crowd = Simulation(
      map,
      config: const SimConfig(spawnInterval: 999),
      seed: 1,
    );
    for (var i = 0; i < 300; i++) {
      final car = Car()
        ..id = i + 1
        ..edgeId = 'e5'
        ..forward = true
        ..distance = (i % 20) * 6.0
        ..speed = 20
        ..state = CarState.driving
        ..goalNode = 'n8'
        ..homeNode = 'n6';
      car.path.add('e5');
      car.directions.add(true);
      crowd.cars.add(car);
    }
    final step = Stopwatch()..start();
    for (var i = 0; i < 60; i++) {
      crowd.update(1 / 60);
    }
    step.stop();
    expect(crowd.cars.length, 300);
    expect(step.elapsedMilliseconds, lessThan(2000));
  });
}
