/// Tunable numbers for one simulation. Distances are world units.
class SimConfig {
  const SimConfig({
    this.step = 1 / 60,
    this.maxSpeed = 60,
    this.accel = 120,
    this.brake = 240,
    this.laneWidth = 8,
    this.carLength = 16,
    this.carWidth = 3,
    this.spawnInterval = 3.2,
    this.spawnJitter = 1.4,
    this.parkSeconds = 1.4,
    this.roundaboutSpeed = 28,
    this.highwaySpeed = 90,
    this.roundaboutClockwise = true,
    this.lights = false,
    this.lightPeriod = 6,
    this.hashCell = 48,
    this.autoSpawn = true,
    this.despawnAtEndpoints = false,
  });

  final double step;
  final double maxSpeed;
  final double accel;
  final double brake;
  final double laneWidth;
  final double carLength;
  final double carWidth;
  final double spawnInterval;
  final double spawnJitter;
  final double parkSeconds;
  final double roundaboutSpeed;
  final double highwaySpeed;
  final bool roundaboutClockwise;
  final bool lights;
  final double lightPeriod;
  final double hashCell;
  final bool autoSpawn;

  /// Skip parking. Street visits continue to [Car.homeNode], and cars leave
  /// the map only when they arrive at an endpoint.
  final bool despawnAtEndpoints;
}
