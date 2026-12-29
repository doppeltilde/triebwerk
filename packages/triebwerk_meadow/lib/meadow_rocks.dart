/// Rocks worked out by one formula, from rough blocks down to the last
/// chip, ported from the reference `boulder.ts`: planes cut the block to
/// shape, then layers and flakes break it up. Moss grows where the stone
/// faces up.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'meadow_air.dart';
import 'meadow_noise.dart';
import 'meadow_rng.dart';


/// One cutting plane: the rock keeps the half-plane `n · p <= d`.
class MeadowPlane {
  const MeadowPlane(this.nx, this.ny, this.d);

  final double nx;
  final double ny;
  final double d;
}

/// A rock standing at (`x`, `groundY`) in world metres. The polygon is
/// in local metres, y up, origin at the middle of its foot.
class MeadowRock {
  const MeadowRock({
    required this.x,
    required this.groundY,
    required this.r,
    required this.h,
    required this.polygon,
    required this.strata,
    required this.moss,
    required this.tone,
  });

  final double x;
  final double groundY;

  /// Footprint radius and height of the flat top, in metres.
  final double r;
  final double h;

  /// The cut silhouette, counter-clockwise, local metres.
  final List<Offset> polygon;

  /// Horizontal layer boundaries that cross the stone, each a list of
  /// local `y` values with their wobble sampled along `x`.
  final List<double> strata;

  /// Edges of the polygon whose stone faces up, where moss grows:
  /// pairs of local points.
  final List<(Offset, Offset)> moss;

  /// Base tone of the stone, `0…1`.
  final double tone;
}

/// Cut one rock about [r] across and [h] high. Its top slopes by [lean]
/// toward [way] (`-1` left, `1` right); [sides] steep planes and [chips]
/// flatter ones near the top break the block up. No corner stands
/// farther out than `r * 1.10`.
MeadowRock meadowGenerateRock(
  MeadowRng rng, {
  required double x,
  required double groundY,
  double r = 1.5,
  double h = 0.9,
  double turn = 0,
  double lean = 0.16,
  int sides = 9,
  int chips = 5,
}) {
  final way = rng.nextDouble() < 0.5 ? -1.0 : 1.0;
  final planes = <MeadowPlane>[];

  void face(double nx, double ny, double px, double py) {
    final length = meadowHypot(nx, ny);
    final ux = nx / length;
    final uy = ny / length;
    planes.add(MeadowPlane(ux, uy, ux * px + uy * py));
  }

  // The top, sloping by `lean` toward `way`, and the buried bottom.
  face(way * math.sin(lean), math.cos(lean), 0, h);
  planes.add(const MeadowPlane(0, -1, 0.5));

  // Sides round the block: most stand steep, some lean far back.
  final centerY = h * 0.45;
  for (var i = 0; i < sides; i++) {
    final a = (i + rng.range(-0.32, 0.32)) / sides * math.pi * 2 + turn;
    var tilt = rng.range(0.04, 0.24);
    if (rng.nextDouble() < 0.30) tilt = rng.range(0.34, 0.62);
    final k = r * rng.range(0.96, 1.08);
    final px = math.cos(a) * k;
    final py = centerY + math.sin(a) * k * 0.75;
    // The normal leans up by `tilt`, more where the plane sits high.
    face(math.cos(a), math.sin(a) * 0.75 + tilt * (0.4 + 0.6 * math.max(0, math.sin(a)).toDouble()), px, py);
  }
  // Chips near the top.
  for (var i = 0; i < chips; i++) {
    final a = (i + rng.range(-0.4, 0.4)) / chips * math.pi * 2 + turn;
    final k = r * rng.range(0.66, 0.92);
    final tilt = rng.range(0.55, 1.10);
    final px = math.cos(a) * k;
    final py = h * rng.range(0.80, 0.98);
    face(math.cos(a), math.sin(a) * 0.5 + tilt, px, py);
  }

  // Keep the intersection of all half-planes, starting from a wide box.
  var polygon = <Offset>[
    Offset(-r * 1.25, -0.5),
    Offset(r * 1.25, -0.5),
    Offset(r * 1.25, h * 1.25),
    Offset(-r * 1.25, h * 1.25),
  ];
  for (final plane in planes) {
    polygon = _clip(polygon, plane);
    if (polygon.isEmpty) break;
  }

  // Worn edges: cut every corner back by a tenth of the smaller side.
  final worn = math.min(r, h).toDouble() * 0.10;
  polygon = _chamfer(polygon, worn);

  // Strata: layers across the stone, wobbled by noise.
  const layer = 0.5;
  final strata = <double>[];
  var y = -0.5 + layer;
  while (y < h * 1.1) {
    strata.add(y);
    y += layer;
  }

  // Moss grows where the stone faces up.
  final moss = <(Offset, Offset)>[];
  for (var i = 0; i < polygon.length; i++) {
    final a = polygon[i];
    final b = polygon[(i + 1) % polygon.length];
    final ex = b.dx - a.dx;
    final ey = b.dy - a.dy;
    final length = meadowHypot(ex, ey);
    if (length < 0.0001) continue;
    // Outward normal of a counter-clockwise polygon is (ey, -ex).
    final ny = -ex / length;
    if (ny > 0.35 && a.dy > h * 0.25) {
      moss.add((a, b));
    }
  }

  return MeadowRock(
    x: x,
    groundY: groundY,
    r: r,
    h: h,
    polygon: List.unmodifiable(polygon),
    strata: List.unmodifiable(strata),
    moss: List.unmodifiable(moss),
    tone: rng.range(0.82, 1.08),
  );
}

/// Sutherland–Hodgman clip of a convex polygon to `n · p <= d`.
List<Offset> _clip(List<Offset> polygon, MeadowPlane plane) {
  final out = <Offset>[];
  for (var i = 0; i < polygon.length; i++) {
    final a = polygon[i];
    final b = polygon[(i + 1) % polygon.length];
    final da = plane.nx * a.dx + plane.ny * a.dy - plane.d;
    final db = plane.nx * b.dx + plane.ny * b.dy - plane.d;
    if (da <= 0) out.add(a);
    if ((da <= 0) != (db <= 0)) {
      final t = da / (da - db);
      out.add(Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t));
    }
  }
  return out;
}

/// Cut each corner back along its edges by [worn], rounding the block.
List<Offset> _chamfer(List<Offset> polygon, double worn) {
  if (polygon.length < 3 || worn <= 0) return polygon;
  final out = <Offset>[];
  for (var i = 0; i < polygon.length; i++) {
    final prev = polygon[(i - 1 + polygon.length) % polygon.length];
    final cur = polygon[i];
    final next = polygon[(i + 1) % polygon.length];
    final toPrev = _toward(cur, prev, worn);
    final toNext = _toward(cur, next, worn);
    out.add(toPrev);
    out.add(toNext);
  }
  return out;
}

Offset _toward(Offset from, Offset to, double distance) {
  final dx = to.dx - from.dx;
  final dy = to.dy - from.dy;
  final length = meadowHypot(dx, dy);
  if (length <= distance || length < 0.0001) return from;
  return Offset(from.dx + dx / length * distance, from.dy + dy / length * distance);
}

/// The stone paint: grey broken by strata, flat-shaded per face like the
/// reference lights its rocks, moss on the upward faces.
void meadowPaintRock(
  Canvas canvas,
  MeadowRock rock,
  MeadowAir air,
  Offset Function(double x, double y) project, {
  double light = 1.0,
  double scale = 1.0,
  int seed = 5,
}) {
  Offset at(double dx, double dy) => project(rock.x + dx, rock.groundY + dy);
  if (rock.polygon.length < 3) return;

  final screen = rock.polygon.map((p) => at(p.dx, p.dy)).toList();
  final path = Path()..moveTo(screen.first.dx, screen.first.dy);
  for (final p in screen.skip(1)) {
    path.lineTo(p.dx, p.dy);
  }
  path.close();

  final base = MeadowRgb(0.62, 0.63, 0.66) * rock.tone;

  // Flat-shade each face: a fan from the middle of the stone.
  var cx = 0.0;
  var cy = 0.0;
  for (final p in rock.polygon) {
    cx += p.dx;
    cy += p.dy;
  }
  cx /= rock.polygon.length;
  cy /= rock.polygon.length;
  final center = at(cx, cy);
  for (var i = 0; i < rock.polygon.length; i++) {
    final a = rock.polygon[i];
    final b = rock.polygon[(i + 1) % rock.polygon.length];
    final ex = b.dx - a.dx;
    final ey = b.dy - a.dy;
    final length = meadowHypot(ex, ey);
    if (length < 0.0001) continue;
    final nx = ey / length;
    final ny = -ex / length;
    final faceLight = (0.45 + 0.55 * air.lightOn(nx, ny)) * light;
    final face = Path()
      ..moveTo(center.dx, center.dy)
      ..lineTo(screen[i].dx, screen[i].dy)
      ..lineTo(screen[(i + 1) % screen.length].dx, screen[(i + 1) % screen.length].dy)
      ..close();
    canvas.drawPath(
      face,
      Paint()..color = air.sunlit(base, faceLight).toColor(),
    );
  }

  // Strata: layers stand back a little, so each boundary draws a dark
  // line and the band below it a paler one, wobbled by noise.
  canvas.save();
  canvas.clipPath(path);
  for (var n = 0; n < rock.strata.length; n++) {
    final y = rock.strata[n];
    final wobble = (meadowNoise01(seed + n * 7, rock.x * 0.62 + n * 5.13, n * 3.7) - 0.5) * 0.12;
    final left = at(-rock.r * 1.3, y + wobble);
    final right = at(rock.r * 1.3, y + wobble + 0.03);
    final band = n.isEven
        ? air.sunlit(base * 0.82, light * 0.7)
        : air.sunlit(base * 1.06, light * 0.9);
    canvas.drawLine(
      left,
      right,
      Paint()
        ..color = band.toColor(0.55)
        ..strokeWidth = math.max(1, 0.05 * scale).toDouble(),
    );
  }
  canvas.restore();

  // Moss on the faces that look up.
  final mossPaint = Paint()
    ..color = air.sunlit(MeadowRgb.hex('#5F8F3E'), light).toColor()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  for (final (a, b) in rock.moss) {
    final pa = at(a.dx, a.dy);
    final pb = at(b.dx, b.dy);
    // Moss sits on the upper part of the edge.
    final start = Offset(
      meadowLerp(pa.dx, pb.dx, 0.15),
      meadowLerp(pa.dy, pb.dy, 0.15),
    );
    final end = Offset(
      meadowLerp(pa.dx, pb.dx, 0.85),
      meadowLerp(pa.dy, pb.dy, 0.85),
    );
    canvas.drawLine(
      start,
      end,
      mossPaint..strokeWidth = math.max(1.5, 0.09 * scale).toDouble(),
    );
  }
}
