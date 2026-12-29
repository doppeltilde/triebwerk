/// Trees in six shapes, their leaves scattered over overlapping
/// spheres, ported from the reference `trees.ts` and `plan.ts`.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'meadow_air.dart';
import 'meadow_noise.dart';
import 'meadow_rng.dart';


/// The six tree shapes, in the order of the reference `CROWNS` list.
enum MeadowTreeKind {
  /// Broad and round, twice as wide as its trunk is tall.
  broad,

  /// Taller, in two storeys, with a lobe of its own out to one side.
  twoStorey,

  /// Leaning, swept over to one side like a cloud.
  leaning,

  /// Upright like an egg, half as wide as it is high.
  egg,

  /// Conifer: boughs in tiers round a straight stem.
  conifer,

  /// Birch: small tufts with air between them, up a slim leader.
  birch,
}

/// Half the thickness of a trunk at size 1, by kind.
const meadowGirth = [0.40, 0.40, 0.40, 0.29, 0.30, 0.17];

/// Where each trunk forks, `(x, y)` in metres at size 1.
const meadowForks = [
  (0.10, 2.75),
  (-0.10, 2.95),
  (0.42, 2.60),
  (0.04, 2.40),
  (0.0, 9.2),
  (0.12, 3.35),
];

/// What the trees by the clearing wear, by kind.
final meadowTints = [
  MeadowRgb.hex('#569E40'),
  MeadowRgb.hex('#4D9A49'),
  MeadowRgb.hex('#61A33C'),
  MeadowRgb.hex('#D1A724'),
  MeadowRgb.hex('#2F7658'),
  MeadowRgb.hex('#85AC2D'),
];

/// Leaf colours for loose groves.
final meadowGreens = [
  MeadowRgb.hex('#569E40'),
  MeadowRgb.hex('#4D9A49'),
  MeadowRgb.hex('#61A33C'),
  MeadowRgb.hex('#3D8846'),
  MeadowRgb.hex('#3F905B'),
  MeadowRgb.hex('#6EAA3A'),
];
final meadowGolds = [
  MeadowRgb.hex('#D1A724'),
  MeadowRgb.hex('#D49D1F'),
  MeadowRgb.hex('#CDB129'),
];
final meadowLimes = [MeadowRgb.hex('#89AB2A'), MeadowRgb.hex('#7DAA30')];
final meadowPines = [
  MeadowRgb.hex('#2F7658'),
  MeadowRgb.hex('#35714C'),
  MeadowRgb.hex('#296E5E'),
];

/// Bark colours by the reference `Wood.kind`: warm brown, dark brown,
/// conifer red-brown, and birch white.
final meadowBarks = [
  MeadowRgb.hex('#7A5A3A'),
  MeadowRgb.hex('#5E4630'),
  MeadowRgb.hex('#6B4A3A'),
  MeadowRgb.hex('#E8E4DA'),
];
const meadowBarkOfKind = [0, 0, 0, 1, 2, 3];

/// One sphere of a crown at size 1, in metres: `x`, `y`, `z`, half the
/// width, half the height. The first is the heart. None hangs below 3 m.
class MeadowCrownMass {
  const MeadowCrownMass(this.x, this.y, this.z, this.rx, this.ry);

  final double x;
  final double y;
  final double z;
  final double rx;
  final double ry;
}

const _conifer = MeadowTreeKind.conifer;
const _tiers = 7;

/// The spheres of each crown, by kind. The conifer's are generated:
/// boughs in tiers round a straight stem, each tier narrower than the
/// one below and drooping at the rim.
List<MeadowCrownMass> meadowCrownMasses(MeadowTreeKind kind) {
  final base = switch (kind) {
    MeadowTreeKind.broad => [
      const MeadowCrownMass(0.1, 5.7, 0.0, 2.0, 1.55),
      const MeadowCrownMass(2.35, 4.85, 0.35, 1.55, 1.08),
      const MeadowCrownMass(1.0, 4.70, 2.15, 1.50, 1.00),
      const MeadowCrownMass(-1.45, 4.95, 1.85, 1.45, 1.10),
      const MeadowCrownMass(-2.50, 4.75, -0.35, 1.55, 1.02),
      const MeadowCrownMass(-0.95, 5.00, -2.20, 1.45, 1.10),
      const MeadowCrownMass(1.45, 4.80, -1.90, 1.50, 1.05),
      const MeadowCrownMass(1.20, 6.55, 0.95, 1.35, 1.10),
      const MeadowCrownMass(-1.25, 6.60, 0.55, 1.40, 1.15),
      const MeadowCrownMass(0.15, 6.50, -1.30, 1.35, 1.05),
      const MeadowCrownMass(0.05, 7.35, 0.05, 1.30, 0.95),
    ],
    MeadowTreeKind.twoStorey => [
      const MeadowCrownMass(-0.3, 6.1, 0.1, 1.90, 1.70),
      const MeadowCrownMass(1.75, 5.35, 0.75, 1.50, 1.10),
      const MeadowCrownMass(0.25, 5.10, 1.95, 1.45, 1.05),
      const MeadowCrownMass(-1.95, 5.30, 1.00, 1.45, 1.10),
      const MeadowCrownMass(-1.70, 5.05, -1.35, 1.45, 1.00),
      const MeadowCrownMass(0.75, 5.25, -1.80, 1.50, 1.10),
      const MeadowCrownMass(3.15, 4.55, -0.45, 1.25, 0.86),
      const MeadowCrownMass(0.75, 7.15, 0.70, 1.35, 1.10),
      const MeadowCrownMass(-1.15, 7.30, -0.20, 1.35, 1.10),
      const MeadowCrownMass(0.20, 7.25, -1.00, 1.25, 1.00),
      const MeadowCrownMass(-0.15, 8.10, 0.15, 1.15, 0.85),
    ],
    MeadowTreeKind.leaning => [
      const MeadowCrownMass(0.8, 5.5, 0.1, 1.85, 1.45),
      const MeadowCrownMass(2.70, 5.25, 0.55, 1.50, 1.10),
      const MeadowCrownMass(3.90, 4.75, -0.35, 1.15, 0.85),
      const MeadowCrownMass(1.55, 4.80, 2.00, 1.40, 1.00),
      const MeadowCrownMass(-0.75, 4.80, 1.55, 1.40, 0.95),
      const MeadowCrownMass(-1.85, 5.05, -0.25, 1.35, 1.00),
      const MeadowCrownMass(0.05, 4.85, -1.95, 1.45, 1.00),
      const MeadowCrownMass(2.20, 5.05, -1.65, 1.35, 1.00),
      const MeadowCrownMass(1.75, 6.50, 0.45, 1.40, 1.10),
      const MeadowCrownMass(-0.15, 6.45, 0.25, 1.40, 1.10),
      const MeadowCrownMass(0.95, 6.45, -1.05, 1.25, 0.95),
      const MeadowCrownMass(0.75, 7.20, 0.05, 1.10, 0.80),
    ],
    MeadowTreeKind.egg => [
      const MeadowCrownMass(0.0, 5.15, 0.0, 1.55, 1.90),
      const MeadowCrownMass(1.00, 4.05, 0.25, 1.10, 0.90),
      const MeadowCrownMass(-0.20, 4.10, 1.05, 1.10, 0.88),
      const MeadowCrownMass(-1.02, 3.95, -0.15, 1.12, 0.90),
      const MeadowCrownMass(0.15, 4.15, -1.02, 1.08, 0.88),
      const MeadowCrownMass(0.72, 5.45, 0.75, 1.10, 1.00),
      const MeadowCrownMass(-0.78, 5.60, 0.62, 1.08, 1.02),
      const MeadowCrownMass(-0.62, 5.40, -0.80, 1.10, 1.00),
      const MeadowCrownMass(0.80, 5.65, -0.62, 1.08, 1.02),
      const MeadowCrownMass(0.35, 6.75, 0.42, 0.92, 0.95),
      const MeadowCrownMass(-0.45, 6.90, -0.05, 0.92, 0.95),
      const MeadowCrownMass(0.28, 6.70, -0.48, 0.90, 0.95),
      const MeadowCrownMass(0.02, 7.85, 0.0, 0.66, 0.90),
    ],
    MeadowTreeKind.conifer => _coniferMasses(),
    MeadowTreeKind.birch => [
      const MeadowCrownMass(0.05, 6.25, 0.0, 0.92, 1.35),
      const MeadowCrownMass(1.00, 4.70, 0.35, 0.86, 0.62),
      const MeadowCrownMass(-0.80, 5.05, 0.70, 0.88, 0.66),
      const MeadowCrownMass(0.10, 5.25, -1.00, 0.86, 0.66),
      const MeadowCrownMass(-1.20, 4.10, -0.35, 0.62, 0.44),
      const MeadowCrownMass(-0.80, 6.20, -0.50, 0.82, 0.70),
      const MeadowCrownMass(0.80, 6.45, 0.25, 0.80, 0.72),
      const MeadowCrownMass(-0.10, 7.10, 0.60, 0.78, 0.72),
      const MeadowCrownMass(0.05, 8.20, 0.0, 0.64, 0.88),
    ],
  };
  return List.unmodifiable(base);
}

List<MeadowCrownMass> _coniferMasses() {
  final masses = <MeadowCrownMass>[];
  for (var i = 0; i < _tiers; i++) {
    final t = i / (_tiers - 1);
    masses.add(
      MeadowCrownMass(
        0,
        3.55 + 5.75 * math.pow(t, 0.94).toDouble(),
        0,
        meadowLerp(1.08, 0.24, t),
        meadowLerp(0.48, 0.78, t),
      ),
    );
  }
  for (var i = 0; i < _tiers - 1; i++) {
    final tier = masses[i];
    final many = i < 2 ? 7 : (i < 4 ? 6 : 5);
    for (var k = 0; k < many; k++) {
      final a = i * 1.9 +
          (k + 0.22 * math.sin(i * 5 + k * 3.7)) / many * math.pi * 2;
      final far = tier.rx * (1.46 + 0.22 * math.sin(k * 2.3 + i));
      masses.add(
        MeadowCrownMass(
          math.cos(a) * far,
          tier.y - 0.38 - 0.10 * math.sin(k * 4.1 + i * 2),
          math.sin(a) * far,
          tier.rx * 0.58,
          0.25,
        ),
      );
    }
  }
  return masses;
}

/// One spray of leaves on a crown sphere: where it sits on the sphere
/// (local metres, already scaled and turned), how large it is, its tone,
/// and the sphere normal there, which shades it like the sphere.
class MeadowLeaf {
  const MeadowLeaf({
    required this.dx,
    required this.dy,
    required this.depth,
    required this.radius,
    required this.tone,
    required this.nx,
    required this.ny,
  });

  final double dx;
  final double dy;

  /// Depth of the host sphere, for paint order and distance shade.
  final double depth;

  final double radius;
  final double tone;
  final double nx;
  final double ny;
}

/// A limb: a cubic from the trunk into a crown mass, with its girth.
class MeadowLimb {
  const MeadowLimb({
    required this.start,
    required this.controlA,
    required this.controlB,
    required this.end,
    required this.girth,
  });

  final Offset start;
  final Offset controlA;
  final Offset controlB;
  final Offset end;
  final double girth;
}

/// A tree standing at (`x`, `groundY`) in world metres. Local offsets
/// are already scaled by [size] and turned by [turn]; `y` is up.
class MeadowTree {
  const MeadowTree({
    required this.x,
    required this.groundY,
    required this.size,
    required this.turn,
    required this.kind,
    required this.tint,
    required this.bark,
    required this.masses,
    required this.leaves,
    required this.trunk,
    required this.trunkRadii,
    required this.limbs,
  });

  final double x;
  final double groundY;

  /// Size 1 is about 7.5 m tall.
  final double size;
  final double turn;
  final MeadowTreeKind kind;
  final MeadowRgb tint;

  /// Index into [meadowBarks].
  final int bark;

  /// Crown spheres in local metres: `(x, y, depth, rx, ry)`.
  final List<(double, double, double, double, double)> masses;

  /// Leaf sprays, parallel to [masses].
  final List<List<MeadowLeaf>> leaves;

  /// The trunk polyline, root first, in local metres.
  final List<Offset> trunk;
  final List<double> trunkRadii;
  final List<MeadowLimb> limbs;

  /// How far the crown reaches sideways from the trunk, in metres.
  double get crownReach {
    var reach = 0.0;
    for (final m in masses) {
      final r = (m.$1.abs() + m.$4) > reach ? (m.$1.abs() + m.$4) : reach;
      reach = r;
    }
    return reach;
  }

  /// The top of the crown above the ground, in metres.
  double get crownTop {
    var top = 0.0;
    for (final m in masses) {
      final t = m.$2 + m.$5;
      if (t > top) top = t;
    }
    return top;
  }
}

/// Grow one tree. [tint] overrides the kind's own leaf colour, for
/// autumn gold and lime trees among the green.
MeadowTree meadowGenerateTree(
  MeadowRng rng, {
  required MeadowTreeKind kind,
  required double x,
  required double groundY,
  double size = 1.0,
  double turn = 0,
  MeadowRgb? tint,
}) {
  final c = math.cos(turn);
  final s = math.sin(turn);
  // Turn in 3D, then project to the side view: depth shifts a little
  // sideways and down, so crowns read as volumes, not flat discs.
  (double, double, double) project(double a, double b, double d) {
    final wx = a * c + d * s;
    final wz = d * c - a * s;
    return ((wx + wz * 0.35) * size, b * size - wz * 0.06 * size, wz);
  }

  final kindIndex = kind.index;
  final raw = meadowCrownMasses(kind);
  final masses = <(double, double, double, double, double)>[];
  for (final m in raw) {
    final (px, py, depth) = project(m.x, m.y, m.z);
    final k = size * rng.range(0.94, 1.06);
    masses.add((px, py, depth, m.rx * k, m.ry * k));
  }
  // Every mass carries smaller ones on its shoulders.
  if (kind != _conifer) {
    final shoulders = <(double, double, double, double, double)>[];
    for (final m in masses) {
      for (var i = 0; i < 3; i++) {
        final a = rng.range(0, math.pi * 2);
        final v = rng.range(-0.25, 0.85);
        final f = math.sqrt(1 - v * v) * 0.74;
        final k = rng.range(0.40, 0.56);
        shoulders.add((
          m.$1 + math.cos(a) * f * m.$4,
          m.$2 + v * 0.74 * m.$5,
          m.$3,
          m.$4 * k,
          m.$5 * k * 1.1,
        ));
      }
    }
    masses.addAll(shoulders);
  }

  final leafTint = (tint ?? meadowTints[kindIndex]) * rng.range(0.92, 1.10);
  final leaves = <List<MeadowLeaf>>[];
  for (final m in masses) {
    final count = (m.$4 * m.$5 * 20).round().clamp(6, 46);
    final sprays = <MeadowLeaf>[];
    for (var i = 0; i < count; i++) {
      final a = rng.range(0, math.pi * 2);
      final v = rng.range(-1, 1);
      final f = math.sqrt(1 - v * v);
      final dx = math.cos(a) * f * m.$4 * rng.range(0.72, 1.04);
      final dy = v * m.$5 * rng.range(0.72, 1.04);
      // The sphere normal where the spray sits, so the crown is shaded
      // like the spheres it is scattered over.
      var nx = dx / (m.$4 * m.$4);
      var ny = dy / (m.$5 * m.$5);
      final nl = meadowHypot(nx, ny);
      if (nl > 0.0001) {
        nx /= nl;
        ny /= nl;
      } else {
        nx = 0;
        ny = 1;
      }
      sprays.add(
        MeadowLeaf(
          dx: m.$1 + dx,
          dy: m.$2 + dy,
          depth: m.$3,
          radius: size * rng.range(0.16, 0.30),
          tone: rng.range(0.85, 1.15),
          nx: nx,
          ny: ny,
        ),
      );
    }
    leaves.add(sprays);
  }

  final thick = meadowGirth[kindIndex] * size;
  final trunk = <Offset>[];
  final radii = <double>[];
  final limbs = <MeadowLimb>[];
  if (kind == _conifer) {
    // One straight stem to the top, bare below, with a bough out to
    // every tuft of the lower tiers.
    const rings = 10;
    final high = 9.6 * size;
    final lean = rng.range(-0.10, 0.10) * size;
    for (var i = 0; i <= rings; i++) {
      final t = i / rings;
      trunk.add(Offset(lean * t * t, meadowLerp(-0.45 * size, high, t)));
      radii.add(thick * (1 - 0.85 * t));
    }
    for (final m in masses) {
      if (m.$2 > high * 0.92) continue;
      final start = Offset(lean * 0.4, m.$2 * 0.92);
      limbs.add(
        MeadowLimb(
          start: start,
          controlA: Offset(m.$1 * 0.4, m.$2 + 0.10 * size),
          controlB: Offset(m.$1 * 0.8, m.$2 - 0.06 * size),
          end: Offset(m.$1, m.$2 - m.$5 * 0.15),
          girth: thick * 0.30,
        ),
      );
    }
  } else {
    // The trunk leans and straightens, then runs on into the heart of
    // the crown.
    final forkRaw = meadowForks[kindIndex];
    final (forkX, forkY, _) = project(forkRaw.$1, forkRaw.$2, 0);
    final fork = Offset(forkX, forkY);
    final heart = Offset(masses.first.$1, masses.first.$2);
    final sway = rng.range(-0.24, 0.24) * size;
    const rings = 9;
    for (var i = 0; i <= rings; i++) {
      final t = i / rings;
      final h = t * t * 0.35 + t * 0.65;
      final px = fork.dx * h + sway * math.sin(h * math.pi) * 1.2;
      final py = meadowLerp(-0.45 * size, fork.dy, h);
      trunk.add(Offset(px, py));
      radii.add(thick * (1 - 0.26 * h));
    }
    const top = 3;
    for (var i = 1; i <= top; i++) {
      final t = i / top;
      trunk.add(Offset(
        meadowLerp(fork.dx, heart.dx, t * 0.9),
        meadowLerp(fork.dy, heart.dy, t * 0.9),
      ));
      radii.add(t == 1 ? 0.004 : thick * meadowLerp(0.66, 0.20, t));
    }
    // One limb to every mass of the crown.
    for (var i = 1; i < masses.length; i++) {
      final m = masses[i];
      final low = m.$2 < heart.dy;
      final end = Offset(m.$1, m.$2 - m.$5 * 0.15);
      final start = low
          ? Offset(fork.dx * rng.range(0.68, 1.0), fork.dy * rng.range(0.68, 1.0))
          : Offset(
              meadowLerp(fork.dx, heart.dx, rng.range(0.25, 0.55)),
              meadowLerp(fork.dy, heart.dy, rng.range(0.25, 0.55)),
            );
      final flat = meadowHypot(end.dx - start.dx, end.dy - start.dy);
      final outX = flat > 0.1 ? (end.dx - start.dx) / flat : 0.0;
      final b = Offset(
        start.dx + outX * flat * 0.34,
        start.dy + (end.dy - start.dy) * 0.22,
      );
      final d = Offset(
        end.dx - outX * flat * 0.30,
        end.dy - (end.dy - start.dy) * 0.30,
      );
      final girth = thick *
          (low
              ? (i % 2 == 0 ? rng.range(0.46, 0.58) : rng.range(0.28, 0.36))
              : 0.28);
      limbs.add(
        MeadowLimb(
          start: start,
          controlA: b,
          controlB: d,
          end: end,
          girth: girth,
        ),
      );
    }
  }

  return MeadowTree(
    x: x,
    groundY: groundY,
    size: size,
    turn: turn,
    kind: kind,
    tint: leafTint,
    bark: meadowBarkOfKind[kindIndex],
    masses: List.unmodifiable(masses),
    leaves: List.unmodifiable(
      leaves.map((sprays) => List<MeadowLeaf>.unmodifiable(sprays)),
    ),
    trunk: List.unmodifiable(trunk),
    trunkRadii: List.unmodifiable(radii),
    limbs: List.unmodifiable(limbs),
  );
}

/// Paint one tree: trunk and limbs first, then the crown spheres from
/// far to near, each shaded like the sphere it is: sunlit paint on the
/// sun side, the same paint cooled toward teal in the shade. [project]
/// maps world metres to screen pixels and [scale] is its pixels per
/// metre.
void meadowPaintTree(
  Canvas canvas,
  MeadowTree tree,
  MeadowAir air,
  Offset Function(double x, double y) project, {
  double light = 1.0,
  double scale = 1.0,
}) {
  Offset at(double dx, double dy) => project(tree.x + dx, tree.groundY + dy);

  final bark = meadowBarks[tree.bark];
  final barkPaint = Paint()
    ..color = air.sunlit(bark, light * 0.95).toColor()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  // Limbs behind the trunk.
  for (final limb in tree.limbs) {
    final path = Path()
      ..moveTo(at(limb.start.dx, limb.start.dy).dx, at(limb.start.dx, limb.start.dy).dy)
      ..cubicTo(
        at(limb.controlA.dx, limb.controlA.dy).dx,
        at(limb.controlA.dx, limb.controlA.dy).dy,
        at(limb.controlB.dx, limb.controlB.dy).dx,
        at(limb.controlB.dx, limb.controlB.dy).dy,
        at(limb.end.dx, limb.end.dy).dx,
        at(limb.end.dx, limb.end.dy).dy,
      );
    canvas.drawPath(
      path,
      barkPaint
        ..color = air.sunlit(bark * 0.85, light * 0.9).toColor()
        ..strokeWidth = math.max(1, limb.girth * 2 * scale).toDouble(),
    );
  }

  // The trunk as a tapered strip along its polyline.
  final left = <Offset>[];
  final right = <Offset>[];
  for (var i = 0; i < tree.trunk.length; i++) {
    final p = tree.trunk[i];
    // Metres, with a floor so the trunk never thins below a pixel.
    final r = math.max(tree.trunkRadii[i], 0.5 / scale).toDouble();
    final prev = tree.trunk[(i - 1).clamp(0, tree.trunk.length - 1)];
    final next = tree.trunk[(i + 1).clamp(0, tree.trunk.length - 1)];
    var tx = next.dx - prev.dx;
    var ty = next.dy - prev.dy;
    final tl = meadowHypot(tx, ty);
    if (tl > 0.0001) {
      tx /= tl;
      ty /= tl;
    } else {
      tx = 0;
      ty = 1;
    }
    final nx = -ty;
    final ny = tx;
    left.add(at(p.dx + nx * r, p.dy + ny * r));
    right.add(at(p.dx - nx * r, p.dy - ny * r));
  }
  final trunkPath = Path()..moveTo(left.first.dx, left.first.dy);
  for (final p in left.skip(1)) {
    trunkPath.lineTo(p.dx, p.dy);
  }
  for (final p in right.reversed) {
    trunkPath.lineTo(p.dx, p.dy);
  }
  trunkPath.close();
  canvas.drawPath(
    trunkPath,
    Paint()..color = air.sunlit(bark, light * 0.95).toColor(),
  );
  if (tree.bark == 3) {
    // Birch: dark dashes across the white bark.
    final dash = Paint()
      ..color = air.sunlit(const MeadowRgb(0.23, 0.22, 0.20), light).toColor()
      ..strokeWidth = math.max(1, 0.03 * scale).toDouble();
    for (var i = 1; i < tree.trunk.length - 1; i += 2) {
      final p = at(tree.trunk[i].dx, tree.trunk[i].dy);
      final rPx = math.max(tree.trunkRadii[i] * scale, 1.0).toDouble();
      canvas.drawLine(
        Offset(p.dx - rPx, p.dy),
        Offset(p.dx + rPx * 0.6, p.dy - rPx * 0.15),
        dash,
      );
    }
  }

  // Crowns, far spheres first.
  final order = List<int>.generate(tree.masses.length, (i) => i)
    ..sort((a, b) => tree.masses[a].$3.compareTo(tree.masses[b].$3));
  final depths = tree.masses.map((m) => m.$3).toList()..sort();
  final minDepth = depths.first;
  final maxDepth = depths.last;
  for (final index in order) {
    final m = tree.masses[index];
    final far = maxDepth > minDepth
        ? (m.$3 - minDepth) / (maxDepth - minDepth)
        : 0.0;
    final distanceShade = 1 - 0.18 * (1 - far);
    // The dark heart of the sphere, so gaps between sprays read as
    // shade, not sky.
    final center = at(m.$1, m.$2);
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: m.$4 * 2 * scale,
        height: m.$5 * 2 * scale,
      ),
      Paint()
        ..color = air
            .sunlit(tree.tint * 0.55 * distanceShade, light * 0.7)
            .toColor(),
    );
    for (final leaf in tree.leaves[index]) {
      // Sphere shading wraps around the lit side instead of falling to
      // black, so crowns keep their painted colour in the shade.
      final leafLight =
          (0.50 + 0.50 * air.lightOn(leaf.nx, leaf.ny)) * light * distanceShade;
      final color = air.sunlit(tree.tint * leaf.tone * 1.12, leafLight);
      final c = at(leaf.dx, leaf.dy);
      canvas.drawOval(
        Rect.fromCenter(
          center: c,
          width: leaf.radius * 2 * scale,
          height: leaf.radius * 1.5 * scale,
        ),
        Paint()..color = color.toColor(),
      );
    }
  }
}
