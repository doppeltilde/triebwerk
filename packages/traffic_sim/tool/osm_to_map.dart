import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

/// Convert an Overpass JSON road extract into the traffic map format.
///
/// Usage:
///   dart run tool/osm_to_map.dart input.json assets/maps/sample.json
///
/// Geometry is simplified with Douglas-Peucker, snapped to a coarse grid,
/// and lightly rounded so the layout stays recognizable but stylized.
void main(List<String> args) {
  if (args.length < 2) {
    stderr.writeln(
      'Usage: dart run tool/osm_to_map.dart <overpass.json> <out.json>',
    );
    exitCode = 64;
    return;
  }
  final source = jsonDecode(File(args[0]).readAsStringSync());
  final map = convertOsm(source as Map<String, dynamic>, name: args[1]);
  File(
    args[1],
  ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(map));
}

Map<String, dynamic> convertOsm(
  Map<String, dynamic> osm, {
  required String name,
  double grid = 18,
  double epsilon = 12,
}) {
  final nodes = <int, List<double>>{};
  for (final raw in osm['elements'] as List? ?? const []) {
    final element = raw as Map<String, dynamic>;
    if (element['type'] == 'node') {
      nodes[element['id'] as int] = [
        (element['lon'] as num).toDouble(),
        (element['lat'] as num).toDouble(),
      ];
    }
  }
  if (nodes.isEmpty) {
    throw StateError('No OSM nodes in the extract.');
  }
  var minLon = double.infinity;
  var maxLon = -double.infinity;
  var minLat = double.infinity;
  var maxLat = -double.infinity;
  for (final point in nodes.values) {
    minLon = math.min(minLon, point[0]);
    maxLon = math.max(maxLon, point[0]);
    minLat = math.min(minLat, point[1]);
    maxLat = math.max(maxLat, point[1]);
  }
  final spanLon = math.max(0.0001, maxLon - minLon);
  final spanLat = math.max(0.0001, maxLat - minLat);

  List<double> project(List<double> lonLat) {
    final x = ((lonLat[0] - minLon) / spanLon) * 1000;
    final y = ((maxLat - lonLat[1]) / spanLat) * 760;
    return [_snap(x, grid), _snap(y, grid)];
  }

  final outNodes = <String, Map<String, dynamic>>{};
  final edges = <Map<String, dynamic>>[];
  var edgeIndex = 1;
  String nodeId(List<double> point) {
    final id = 'n${point[0].round()}_${point[1].round()}';
    outNodes.putIfAbsent(id, () {
      return {'id': id, 'x': point[0], 'y': point[1], 'type': 'normal'};
    });
    return id;
  }

  for (final raw in osm['elements'] as List? ?? const []) {
    final element = raw as Map<String, dynamic>;
    if (element['type'] != 'way') continue;
    final tags = element['tags'] as Map<String, dynamic>? ?? const {};
    if (!tags.containsKey('highway')) continue;
    final refs = (element['nodes'] as List).cast<int>();
    final line = <List<double>>[];
    for (final ref in refs) {
      final lonLat = nodes[ref];
      if (lonLat == null) continue;
      line.add(project(lonLat));
    }
    final simple = douglasPeucker(line, epsilon);
    if (simple.length < 2) continue;
    for (var i = 1; i < simple.length; i++) {
      final from = nodeId(simple[i - 1]);
      final to = nodeId(simple[i]);
      if (from == to) continue;
      final highway =
          tags['highway'] == 'motorway' || tags['highway'] == 'trunk';
      edges.add({
        'id': 'e${edgeIndex++}',
        'from': from,
        'to': to,
        'points': [simple[i - 1], simple[i]],
        'speedLimit': highway ? 80 : 40,
        'highway': highway,
        'oneWay': tags['oneway'] == 'yes',
        'bridge': tags['bridge'] == 'yes',
      });
    }
  }

  final degree = <String, int>{};
  for (final edge in edges) {
    degree[edge['from'] as String] = (degree[edge['from']] ?? 0) + 1;
    degree[edge['to'] as String] = (degree[edge['to']] ?? 0) + 1;
  }
  for (final node in outNodes.values) {
    final count = degree[node['id']] ?? 0;
    node['type'] = count <= 1
        ? 'endpoint'
        : count >= 3
        ? 'junction'
        : 'normal';
  }

  return {
    'name': name,
    'palette': 'sage',
    'bounds': [0, 0, 1000, 760],
    'nodes': outNodes.values.toList(),
    'edges': edges,
    'houses': <Object>[],
    'destinations': <Object>[],
    'water': <Object>[],
    'parks': <Object>[],
    'labels': [
      {'text': name.toUpperCase(), 'x': 24, 'y': 28},
    ],
  };
}

double _snap(double value, double grid) => (value / grid).round() * grid;

/// Ramer–Douglas–Peucker simplification.
List<List<double>> douglasPeucker(List<List<double>> points, double epsilon) {
  if (points.length < 3) return points;
  var maxDist = 0.0;
  var index = 0;
  final start = points.first;
  final end = points.last;
  for (var i = 1; i < points.length - 1; i++) {
    final dist = _perp(points[i], start, end);
    if (dist > maxDist) {
      maxDist = dist;
      index = i;
    }
  }
  if (maxDist <= epsilon) return [start, end];
  final left = douglasPeucker(points.sublist(0, index + 1), epsilon);
  final right = douglasPeucker(points.sublist(index), epsilon);
  return [...left.sublist(0, left.length - 1), ...right];
}

double _perp(List<double> p, List<double> a, List<double> b) {
  final dx = b[0] - a[0];
  final dy = b[1] - a[1];
  final len = math.sqrt(dx * dx + dy * dy);
  if (len == 0) {
    final ex = p[0] - a[0];
    final ey = p[1] - a[1];
    return math.sqrt(ex * ex + ey * ey);
  }
  return ((p[0] - a[0]) * dy - (p[1] - a[1]) * dx).abs() / len;
}
