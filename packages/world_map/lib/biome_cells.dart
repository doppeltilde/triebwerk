import 'package:material_ui/material_ui.dart';

import 'biome.dart';
import 'coast_mask.dart';
import 'stable_rng.dart';
import 'voronoi.dart';

/// A land biome patch with a shared Voronoi border.
class BiomeCell {
  const BiomeCell({
    required this.site,
    required this.polygon,
    required this.sample,
  });

  final Offset site;
  final List<Offset> polygon;
  final BiomeSample sample;
}

final _cache = <int, List<BiomeCell>>{};

/// Seeded land cells. Climate still comes from [TerrainField]; Voronoi only
/// partitions the land so neighboring biomes share a border.
List<BiomeCell> generateBiomeCells(int seed) {
  return _cache.putIfAbsent(seed, () => _buildBiomeCells(seed));
}

List<BiomeCell> _buildBiomeCells(int seed) {
  final field = TerrainField(seed);
  final coast = field.coast;
  var sites = _landSites(seed, coast);
  if (sites.isEmpty) {
    sites = [const Offset(0.62, 0.5)];
  }

  for (var pass = 0; pass < 2; pass++) {
    final cells = buildVoronoiCells(sites);
    final relaxed = <Offset>[];
    for (final cell in cells) {
      final centroid = polygonCentroid(cell.polygon);
      final next = Offset(
        centroid.dx.clamp(0.02, 0.98),
        centroid.dy.clamp(0.02, 0.98),
      );
      relaxed.add(inWater(next, coast) ? cell.site : next);
    }
    if (relaxed.length == sites.length) {
      sites = relaxed;
    }
  }

  return [
    for (final cell in buildVoronoiCells(sites))
      BiomeCell(
        site: cell.site,
        polygon: cell.polygon,
        sample: field.sample(cell.site.dx, cell.site.dy),
      ),
  ];
}

List<Offset> _landSites(int seed, int coast) {
  final rng = Mulberry32(childSeed(seed, 'world', 'biome-cells'));
  const cols = 8;
  const rows = 6;
  final sites = <Offset>[];
  for (var y = 0; y < rows; y++) {
    for (var x = 0; x < cols; x++) {
      final nx = (x + 0.5 + (rng.nextDouble() - 0.5) * 0.72) / cols;
      final ny = (y + 0.5 + (rng.nextDouble() - 0.5) * 0.72) / rows;
      final at = Offset(nx.clamp(0.03, 0.97), ny.clamp(0.03, 0.97));
      if (!inWater(at, coast)) sites.add(at);
    }
  }
  if (sites.length >= 12) return sites;

  for (var x = 0.08; x <= 0.92; x += 0.08) {
    for (var y = 0.08; y <= 0.92; y += 0.08) {
      final at = Offset(x, y);
      if (!inWater(at, coast)) sites.add(at);
    }
  }
  return sites;
}
