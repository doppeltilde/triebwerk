import 'palette.dart';
import 'road.dart';
import 'vec2.dart';

class House {
  House({
    required this.id,
    required this.nodeId,
    required this.pos,
    required this.colorId,
  });

  final String id;
  final String nodeId;
  final Vec2 pos;
  final int colorId;
}

class Destination {
  Destination({
    required this.id,
    required this.nodeId,
    required this.pos,
    required this.colorId,
    this.demand = 1,
  });

  final String id;
  final String nodeId;
  final Vec2 pos;
  final int colorId;
  int demand;
}

class MapLabel {
  const MapLabel(this.text, this.pos);

  final String text;
  final Vec2 pos;
}

/// Loaded road graph, places, and scenery.
class MapData {
  MapData({
    required this.name,
    required this.palette,
    required this.boundsMin,
    required this.boundsMax,
    required this.nodes,
    required this.edges,
    required this.houses,
    required this.destinations,
    required this.parks,
    required this.water,
    required this.labels,
  });

  final String name;
  final Palette palette;
  final Vec2 boundsMin;
  final Vec2 boundsMax;
  final Map<String, RoadNode> nodes;
  final Map<String, RoadEdge> edges;
  final List<House> houses;
  final List<Destination> destinations;
  final List<List<Vec2>> parks;
  final List<List<Vec2>> water;
  final List<MapLabel> labels;

  factory MapData.fromJson(Map<String, dynamic> json) {
    final nodes = <String, RoadNode>{};
    for (final raw in json['nodes'] as List) {
      final node = raw as Map<String, dynamic>;
      nodes[node['id'] as String] = RoadNode(
        id: node['id'] as String,
        pos: Vec2((node['x'] as num).toDouble(), (node['y'] as num).toDouble()),
        type: _nodeType(node['type'] as String? ?? 'normal'),
      );
    }
    final edges = <String, RoadEdge>{};
    for (final raw in json['edges'] as List) {
      final edge = raw as Map<String, dynamic>;
      final controls = [
        for (final point in edge['points'] as List)
          Vec2(
            ((point as List)[0] as num).toDouble(),
            (point[1] as num).toDouble(),
          ),
      ];
      edges[edge['id'] as String] = RoadEdge(
        id: edge['id'] as String,
        from: edge['from'] as String,
        to: edge['to'] as String,
        points: smoothPolyline(controls),
        speedLimit: (edge['speedLimit'] as num?)?.toDouble() ?? 40,
        oneWay: edge['oneWay'] as bool? ?? false,
        isBridge: edge['bridge'] as bool? ?? false,
        isHighway: edge['highway'] as bool? ?? false,
        highwayNumber: edge['number'] as int? ?? 1,
      );
    }
    final bounds = json['bounds'] as List? ?? const [0, 0, 1200, 900];
    return MapData(
      name: json['name'] as String? ?? 'map',
      palette: Palette.named(json['palette'] as String? ?? 'sage'),
      boundsMin: Vec2(
        (bounds[0] as num).toDouble(),
        (bounds[1] as num).toDouble(),
      ),
      boundsMax: Vec2(
        (bounds[2] as num).toDouble(),
        (bounds[3] as num).toDouble(),
      ),
      nodes: nodes,
      edges: edges,
      houses: [
        for (final raw in json['houses'] as List? ?? const [])
          House(
            id: (raw as Map)['id'] as String,
            nodeId: raw['node'] as String,
            pos: Vec2(
              (raw['x'] as num).toDouble(),
              (raw['y'] as num).toDouble(),
            ),
            colorId: raw['color'] as int? ?? 0,
          ),
      ],
      destinations: [
        for (final raw in json['destinations'] as List? ?? const [])
          Destination(
            id: (raw as Map)['id'] as String,
            nodeId: raw['node'] as String,
            pos: Vec2(
              (raw['x'] as num).toDouble(),
              (raw['y'] as num).toDouble(),
            ),
            colorId: raw['color'] as int? ?? 0,
            demand: raw['demand'] as int? ?? 1,
          ),
      ],
      parks: _rings(json['parks']),
      water: _rings(json['water']),
      labels: [
        for (final raw in json['labels'] as List? ?? const [])
          MapLabel(
            (raw as Map)['text'] as String,
            Vec2((raw['x'] as num).toDouble(), (raw['y'] as num).toDouble()),
          ),
      ],
    );
  }
}

NodeType _nodeType(String raw) {
  return switch (raw) {
    'junction' => NodeType.junction,
    'roundabout' => NodeType.roundabout,
    'endpoint' => NodeType.endpoint,
    _ => NodeType.normal,
  };
}

List<List<Vec2>> _rings(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final ring in raw)
      [
        for (final point in ring as List)
          Vec2(
            ((point as List)[0] as num).toDouble(),
            (point[1] as num).toDouble(),
          ),
      ],
  ];
}
