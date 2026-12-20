import 'map_data.dart';
import 'road.dart';

class _Hop {
  _Hop(this.edge, this.forward);

  final RoadEdge edge;
  final bool forward;

  String get end => forward ? edge.to : edge.from;
}

/// Shortest path as a list of edge ids and travel directions.
class Route {
  Route(this.edgeIds, this.forward);

  final List<String> edgeIds;
  final List<bool> forward;
}

/// A* over the road graph. Cost is length / speed limit.
Route? findRoute(MapData map, String startId, String goalId) {
  if (startId == goalId) return Route(const [], const []);
  final hops = <String, List<_Hop>>{};
  for (final edge in map.edges.values) {
    hops.putIfAbsent(edge.from, () => []).add(_Hop(edge, true));
    if (!edge.oneWay) {
      hops.putIfAbsent(edge.to, () => []).add(_Hop(edge, false));
    }
  }
  final goal = map.nodes[goalId];
  if (goal == null || !map.nodes.containsKey(startId)) return null;

  final open = <String>[startId];
  final came = <String, _Hop>{};
  final prev = <String, String>{};
  final cost = <String, double>{startId: 0};
  final maxSpeed = map.edges.values.fold<double>(
    1,
    (best, edge) => edge.speedLimit > best ? edge.speedLimit : best,
  );

  while (open.isNotEmpty) {
    var bestI = 0;
    var bestF = double.infinity;
    for (var i = 0; i < open.length; i++) {
      final id = open[i];
      final node = map.nodes[id]!;
      final f = cost[id]! + (node.pos - goal.pos).length / maxSpeed;
      if (f < bestF) {
        bestF = f;
        bestI = i;
      }
    }
    final current = open.removeAt(bestI);
    if (current == goalId) {
      final ids = <String>[];
      final dirs = <bool>[];
      var cursor = goalId;
      while (cursor != startId) {
        final hop = came[cursor]!;
        ids.add(hop.edge.id);
        dirs.add(hop.forward);
        cursor = prev[cursor]!;
      }
      return Route(ids.reversed.toList(), dirs.reversed.toList());
    }
    for (final hop in hops[current] ?? const <_Hop>[]) {
      final next = hop.end;
      final step = hop.edge.length / hop.edge.speedLimit;
      final nextCost = cost[current]! + step;
      if (nextCost >= (cost[next] ?? double.infinity)) continue;
      cost[next] = nextCost;
      came[next] = hop;
      prev[next] = current;
      if (!open.contains(next)) open.add(next);
    }
  }
  return null;
}
