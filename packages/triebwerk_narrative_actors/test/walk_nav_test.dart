import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:triebwerk_narrative_actors/triebwerk_narrative_actors.dart';

void main() {
  test('a clear floor walks straight to the tap', () {
    final nav = WalkNav(
      size: const Size(200, 120),
      cell: 10,
      walkable: (_) => true,
    );
    final path = nav.findPath(const Offset(20, 20), const Offset(160, 80));
    expect(path, isNotEmpty);
    expect(path.last, const Offset(160, 80));
    expect(path.length, lessThan(4));
  });

  test('a wall with a doorway is routed around', () {
    bool walkable(Offset point) {
      final inWall = point.dx >= 90 && point.dx <= 110;
      final inDoor = point.dy >= 50 && point.dy <= 70;
      return !(inWall && !inDoor);
    }

    final nav = WalkNav(
      size: const Size(200, 120),
      cell: 10,
      walkable: walkable,
    );
    final path = nav.findPath(const Offset(30, 20), const Offset(170, 20));
    expect(path, isNotEmpty);
    expect(path.last.dx, closeTo(170, 12));
    expect(path.any((point) => point.dy >= 48 && point.dy <= 72), isTrue);
    for (final point in path) {
      expect(walkable(point), isTrue);
    }
  });

  test('WalkTrip follows a path to the end', () {
    final trip = WalkTrip()..reset(const Offset(0, 0));
    trip.follow(const [Offset(10, 0), Offset(10, 10)]);
    trip.tick(1, 20);
    expect(trip.position, const Offset(10, 10));
    expect(trip.moving, isFalse);
  });
}
