/// Procedural aquatic environment generation.
///
/// Three systems share one seed:
/// - water bodies: oceans, lakes, rivers, and ponds
/// - water surface: shorelines, waves, foam, and ripples
/// - water simulation: shallow-water flow, currents, and land collisions
library;

export 'aquatic_paint.dart';
export 'noise.dart' show domainWarp, fbmSimplex, simplex2;
export 'water_body.dart';
export 'water_sim.dart';
export 'water_surface.dart';
