import 'vec2.dart';

enum CarState { driving, waiting, parking, despawned }

/// One vehicle. Plain data plus the route it is following.
class Car {
  Car();

  int id = 0;
  int colorId = 0;
  String edgeId = '';
  bool forward = true;
  double distance = 0;
  double speed = 0;
  double heading = 0;
  double previousHeading = 0;
  Vec2 position = Vec2.zero;
  Vec2 previous = Vec2.zero;
  final List<String> path = [];
  final List<bool> directions = [];
  int pathIndex = 0;
  CarState state = CarState.despawned;
  String? holdNode;
  String homeNode = '';
  String goalNode = '';
  String? destinationId;
  double parkLeft = 0;
  double parkFade = 1;
  bool returning = false;

  bool get active => state != CarState.despawned;

  void clearRoute() {
    path.clear();
    directions.clear();
    pathIndex = 0;
  }
}
