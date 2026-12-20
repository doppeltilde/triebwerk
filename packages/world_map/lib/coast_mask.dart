import 'package:material_ui/material_ui.dart';

const _westCoast = <Offset>[
  Offset(-0.04, -0.04),
  Offset(0.26, 0.08),
  Offset(0.18, 0.32),
  Offset(0.30, 0.55),
  Offset(0.16, 0.78),
  Offset(0.24, 1.04),
  Offset(-0.04, 1.04),
];

int terrainCoast(int seed) => seed.abs() % 4;

List<Offset> coastPolygon(int side) => switch (side) {
  1 => [for (final point in _westCoast) Offset(1 - point.dx, point.dy)],
  2 => [for (final point in _westCoast) Offset(point.dy, point.dx)],
  3 => [for (final point in _westCoast) Offset(point.dy, 1 - point.dx)],
  _ => _westCoast,
};

bool inWater(Offset normalized, int coast) =>
    _pointInPoly(normalized, coastPolygon(coast));

Path coastPath(Size size, int side) {
  final points = [
    for (final point in coastPolygon(side))
      Offset(point.dx * size.width, point.dy * size.height),
  ];
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (var i = 0; i < points.length; i++) {
    final current = points[i];
    final next = points[(i + 1) % points.length];
    final mid = Offset((current.dx + next.dx) / 2, (current.dy + next.dy) / 2);
    path.quadraticBezierTo(current.dx, current.dy, mid.dx, mid.dy);
  }
  path.close();
  return path;
}

bool _pointInPoly(Offset point, List<Offset> poly) {
  var inside = false;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final a = poly[i];
    final b = poly[j];
    final crosses =
        (a.dy > point.dy) != (b.dy > point.dy) &&
        point.dx < (b.dx - a.dx) * (point.dy - a.dy) / (b.dy - a.dy) + a.dx;
    if (crosses) inside = !inside;
  }
  return inside;
}
