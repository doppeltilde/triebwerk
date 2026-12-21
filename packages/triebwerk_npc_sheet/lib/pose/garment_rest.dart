import 'dart:ui' as ui;

import '../body_frame.dart';
import '../part_colors.dart';
import '../sheet_look.dart';
import 'pose_skel.dart';

/// Rest silhouettes on the neutral pose. Half-widths are the approved
/// ease table, with the tunic hip and hem clearance substituted.
enum RestGarment { tunic, dress, robe }

void paintRestClothes(
  ui.Canvas canvas, {
  required SheetLook look,
  required SolvedPose pose,
  required double centerX,
  required double crownY,
  required RestGarment garment,
}) {
  final rig = pose.rig;
  final hpx = 537.0 * look.headScale;
  final colors = look.colors;
  ui.Offset at(double x, double y) {
    final p = pose.onSpine(x, y);
    return ui.Offset(centerX + p.x * hpx, crownY + p.y * hpx);
  }

  ui.Offset joint(Bone v) => ui.Offset(centerX + v.x * hpx, crownY + v.y * hpx);

  if (garment == RestGarment.tunic) {
    _trousers(canvas, colors, rig, joint, pose);
  }
  if (garment == RestGarment.robe) {
    _wideSleeves(canvas, colors, rig, joint, pose);
  } else if (garment == RestGarment.tunic) {
    _closeSleeves(canvas, colors, rig, joint, pose, ease: 0.04);
  }

  final shell = _torso(rig, at, centerX, hpx, garment);
  _cloth(canvas, shell, colors, _bodyColor(colors, garment));
  if (garment == RestGarment.dress) {
    _straps(canvas, colors, rig, at, joint, pose);
  }
  _belt(canvas, colors, rig, at, garment);
  _neckLine(canvas, colors, rig, at, garment, hpx);
}

int _bodyColor(PartColors colors, RestGarment garment) => switch (garment) {
  RestGarment.robe => colors.accent,
  _ => colors.suit,
};

void _trousers(
  ui.Canvas canvas,
  PartColors colors,
  RestRig rig,
  ui.Offset Function(Bone) joint,
  SolvedPose pose,
) {
  final hip = rig.g(0.380, 0.390) * 2;
  final knee = rig.g(0.201, 0.241) * 2;
  final ankle = rig.g(0.145, 0.170) * 2;
  ui.Path leg(Bone hipJ, Bone kneeJ, Bone ankleJ) {
    final mid = hipJ + (kneeJ - hipJ) * 0.5;
    final sag = ankleJ + (ankleJ - kneeJ) * (0.03 / rig.shin);
    return limbPath(
      [joint(hipJ), joint(mid), joint(kneeJ), joint(ankleJ), joint(sag)],
      [
        hip * rigH(rig),
        knee * rigH(rig),
        knee * rigH(rig),
        ankle * rigH(rig),
        ankle * rigH(rig),
      ],
    );
  }

  final path = _union([
    leg(pose.hipPos, pose.kneePos, pose.anklePos),
    leg(pose.hipNeg, pose.kneeNeg, pose.ankleNeg),
  ]);
  _cloth(canvas, path, colors, PartColors.shade(colors.suit));
}

void _closeSleeves(
  ui.Canvas canvas,
  PartColors colors,
  RestRig rig,
  ui.Offset Function(Bone) joint,
  SolvedPose pose, {
  required double ease,
}) {
  final shoulder = (rig.g(0.135, 0.210) + ease) * 2;
  final elbow = (rig.g(0.110, 0.160) + ease) * 2;
  ui.Path sleeve(Bone a, Bone b) {
    return limbPath(
      [joint(a), joint(b)],
      [shoulder * rigH(rig), elbow * rigH(rig)],
    );
  }

  final path = _union([
    sleeve(pose.shoulderPos, pose.elbowPos),
    sleeve(pose.shoulderNeg, pose.elbowNeg),
  ]);
  _cloth(canvas, path, colors, colors.suit);
}

void _wideSleeves(
  ui.Canvas canvas,
  PartColors colors,
  RestRig rig,
  ui.Offset Function(Bone) joint,
  SolvedPose pose,
) {
  final shoulder = (rig.g(0.135, 0.210) + 0.10) * 2;
  final elbow = rig.g(0.210, 0.260) * 2;
  final cuff = rig.g(0.365, 0.400) * 2;
  ui.Path sleeve(Bone shoulderJ, Bone elbowJ) {
    final drop = rig.forearm;
    final end = Bone(elbowJ.x, elbowJ.y + drop, elbowJ.z);
    final band = Bone(elbowJ.x, elbowJ.y + drop + 0.06 * rig.yH, elbowJ.z);
    return _union([
      limbPath(
        [joint(shoulderJ), joint(elbowJ)],
        [shoulder * rigH(rig), elbow * rigH(rig)],
      ),
      limbPath(
        [joint(elbowJ), joint(end), joint(band)],
        [elbow * rigH(rig), cuff * rigH(rig), cuff * rigH(rig)],
      ),
    ]);
  }

  _cloth(
    canvas,
    _union([
      sleeve(pose.shoulderPos, pose.elbowPos),
      sleeve(pose.shoulderNeg, pose.elbowNeg),
    ]),
    colors,
    colors.accent,
  );
}

void _straps(
  ui.Canvas canvas,
  PartColors colors,
  RestRig rig,
  ui.Offset Function(double, double) at,
  ui.Offset Function(Bone) joint,
  SolvedPose pose,
) {
  final width = 0.07 * rigH(rig);
  ui.Path strap(double side, Bone shoulder) {
    return limbPath(
      [at(rig.g(0.16, 0.20) * side, 1.20), joint(shoulder)],
      [width, width],
    );
  }

  _cloth(
    canvas,
    _union([strap(1, pose.shoulderPos), strap(-1, pose.shoulderNeg)]),
    colors,
    colors.suit,
  );
}

ui.Path _torso(
  RestRig rig,
  ui.Offset Function(double, double) at,
  double centerX,
  double hpx,
  RestGarment garment,
) {
  final rows = _rows(rig, garment);
  final right = <ui.Offset>[for (final row in rows) at(row.$1, row.$2)];
  final neckHalf = _neckHalf(rig, garment);
  final neckY = RestRig.neckBase;
  final dip = _dip(garment);
  final neckR = at(neckHalf, neckY);
  final neckL = at(-neckHalf, neckY);
  final low = at(garment == RestGarment.robe ? -neckHalf * 0.35 : 0, neckY);
  final neckMid = ui.Offset(low.dx, low.dy + dip * rig.yH * hpx);
  final hem = rows.last;
  final sideHem = at(hem.$1, hem.$2);
  final midHem = at(0, hem.$2);
  final sag = ui.Offset(midHem.dx, midHem.dy + 0.03 * rig.yH * hpx);
  return _shell(right, centerX, neckR, neckL, neckMid, sag, sideHem);
}

/// (half-width, adult y) down the positive-x edge.
List<(double, double)> _rows(RestRig rig, RestGarment garment) {
  (double, double) g(double fH, double fY, double mH, double mY) =>
      (rig.g(fH, mH), rig.g(fY, mY));
  return switch (garment) {
    RestGarment.tunic => [
      g(0.640, 1.28, 0.840, 1.27),
      g(0.660, 1.85, 0.840, 2.00),
      g(0.540, 2.65, 0.660, 2.95),
      g(0.770, 3.15, 0.800, 3.55),
      g(0.755, 3.30, 0.790, 3.70),
    ],
    RestGarment.dress => [
      g(0.630, 1.28, 0.830, 1.27),
      g(0.650, 1.85, 0.830, 2.00),
      g(0.530, 2.65, 0.650, 2.95),
      g(0.750, 3.15, 0.730, 3.55),
      ..._skirt(
        rig,
        ease: 0.03,
        flare: 0.35,
        hemHalf: rig.g(0.801, 0.864),
        hemY: rig.g(5.735, 6.35),
      ),
    ],
    RestGarment.robe => [
      g(0.700, 1.28, 0.900, 1.27),
      g(0.720, 1.85, 0.900, 2.00),
      g(0.600, 2.65, 0.720, 2.95),
      g(0.820, 3.15, 0.800, 3.55),
      ..._skirt(
        rig,
        ease: 0.10,
        flare: 0.30,
        hemHalf: rig.g(0.764, 0.810),
        hemY: rig.g(6.40, 7.10),
      ),
    ],
  };
}

List<(double, double)> _skirt(
  RestRig rig, {
  required double ease,
  required double flare,
  required double hemHalf,
  required double hemY,
}) {
  final hipY = rig.hipAdultY;
  final span = hemY - hipY;
  final out = <(double, double)>[];
  for (var i = 1; i <= 4; i++) {
    final y = hipY + span * i / 4;
    final t = _smooth(i / 4);
    final half = i == 4 ? hemHalf : _legOuter(rig, y) + ease + flare * t;
    out.add((half, y));
  }
  return out;
}

double _legOuter(RestRig rig, double y) {
  const female = <(double, double)>[
    (3.15, 0.70),
    (4.06, 0.595),
    (4.97, 0.46),
    (5.43, 0.448),
    (6.50, 0.355),
  ];
  const male = <(double, double)>[
    (3.55, 0.73),
    (4.53, 0.655),
    (5.50, 0.52),
    (6.01, 0.518),
    (7.20, 0.40),
  ];
  double sample(List<(double, double)> rows) {
    if (y <= rows.first.$1) return rows.first.$2;
    for (var i = 1; i < rows.length; i++) {
      if (y <= rows[i].$1) {
        final t = (y - rows[i - 1].$1) / (rows[i].$1 - rows[i - 1].$1);
        return rows[i - 1].$2 + (rows[i].$2 - rows[i - 1].$2) * t;
      }
    }
    return rows.last.$2;
  }

  return rig.g(sample(female), sample(male));
}

double _smooth(double t) {
  final x = t.clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

double _neckHalf(RestRig rig, RestGarment garment) => switch (garment) {
  RestGarment.tunic => rig.g(0.190, 0.250),
  RestGarment.robe => rig.g(0.250, 0.310),
  RestGarment.dress => rig.g(0.180, 0.240),
};

/// Crew is a shallow scoop. V and the wrap drop farther down the chest.
double _dip(RestGarment garment) => switch (garment) {
  RestGarment.tunic => 0.05,
  RestGarment.dress => 0.22,
  RestGarment.robe => 0.34,
};

void _belt(
  ui.Canvas canvas,
  PartColors colors,
  RestRig rig,
  ui.Offset Function(double, double) at,
  RestGarment garment,
) {
  final male = rig.gender > 0.5;
  final authored = male ? 0.67 : 0.55;
  final outer = switch (garment) {
    RestGarment.tunic => male ? 0.67 : 0.55,
    RestGarment.robe => male ? 0.73 : 0.61,
    RestGarment.dress => male ? 0.66 : 0.54,
  };
  final scale = outer / authored;
  final rows = male ? _maleBelt : _femaleBelt;
  final path = ui.Path();
  final origin = at(rows.first[0] * scale, rows.first[1]);
  path.moveTo(origin.dx, origin.dy);
  for (final row in rows) {
    final c1 = at(row[2] * scale, row[3]);
    final c2 = at(row[4] * scale, row[5]);
    final end = at(row[6] * scale, row[7]);
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
  }
  path.close();
  _cloth(canvas, path, colors, colors.accent);
  final knot = ui.Path();
  final knotRows = male ? _maleKnot : _femaleKnot;
  final start = at(knotRows.first[0], knotRows.first[1]);
  knot.moveTo(start.dx, start.dy);
  for (final row in knotRows) {
    final c1 = at(row[2], row[3]);
    final c2 = at(row[4], row[5]);
    final end = at(row[6], row[7]);
    knot.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
  }
  knot.close();
  _cloth(canvas, knot, colors, PartColors.shade(colors.accent));
}

void _neckLine(
  ui.Canvas canvas,
  PartColors colors,
  RestRig rig,
  ui.Offset Function(double, double) at,
  RestGarment garment,
  double hpx,
) {
  final half = _neckHalf(rig, garment);
  final y = RestRig.neckBase;
  final right = at(half, y);
  final left = at(-half, y);
  final low = at(garment == RestGarment.robe ? -half * 0.35 : 0, y);
  final mid = ui.Offset(low.dx, low.dy + _dip(garment) * rig.yH * hpx);
  final path = ui.Path()..moveTo(left.dx, left.dy);
  path.cubicTo(
    left.dx + (mid.dx - left.dx) * 0.5,
    left.dy,
    mid.dx + (left.dx - mid.dx) * 0.25,
    mid.dy,
    mid.dx,
    mid.dy,
  );
  path.cubicTo(
    mid.dx + (right.dx - mid.dx) * 0.25,
    mid.dy,
    right.dx + (mid.dx - right.dx) * 0.5,
    right.dy,
    right.dx,
    right.dy,
  );
  canvas.drawPath(
    path,
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = ui.StrokeCap.round
      ..color = colors.tone(colors.outline),
  );
}

/// Pixel scale of a garment half-width. Limb widths follow [RestRig.limbScale].
double rigH(RestRig rig) => 537 * 0.5 * rig.limbScale;

ui.Path _shell(
  List<ui.Offset> right,
  double axisX,
  ui.Offset neckR,
  ui.Offset neckL,
  ui.Offset neckMid,
  ui.Offset hemMid,
  ui.Offset sideHem,
) {
  final left = <ui.Offset>[
    for (final p in right) ui.Offset(axisX - (p.dx - axisX), p.dy),
  ];
  final path = ui.Path();
  _lay(path, smoothOpen(right), move: true);
  final hemR = sideHem;
  final hemL = ui.Offset(axisX - (sideHem.dx - axisX), sideHem.dy);
  path.cubicTo(
    hemR.dx,
    hemR.dy + (hemMid.dy - hemR.dy) * 0.35,
    hemMid.dx + (hemR.dx - hemMid.dx) * 0.35,
    hemMid.dy,
    hemMid.dx,
    hemMid.dy,
  );
  path.cubicTo(
    hemMid.dx - (hemR.dx - hemMid.dx) * 0.35,
    hemMid.dy,
    hemL.dx,
    hemL.dy + (hemMid.dy - hemL.dy) * 0.35,
    hemL.dx,
    hemL.dy,
  );
  final leftSegs = smoothOpen(left);
  _lay(path, [
    for (final seg in leftSegs.reversed) seg.reversed(),
  ], move: false);
  final shoulderL = left.first;
  final shoulderR = right.first;
  path.cubicTo(
    shoulderL.dx + (neckL.dx - shoulderL.dx) * 0.4,
    shoulderL.dy,
    neckL.dx,
    neckL.dy - 6,
    neckL.dx,
    neckL.dy,
  );
  path.cubicTo(
    neckL.dx + (neckMid.dx - neckL.dx) * 0.45,
    neckL.dy,
    neckMid.dx + (neckL.dx - neckMid.dx) * 0.2,
    neckMid.dy,
    neckMid.dx,
    neckMid.dy,
  );
  path.cubicTo(
    neckMid.dx + (neckR.dx - neckMid.dx) * 0.2,
    neckMid.dy,
    neckR.dx + (neckMid.dx - neckR.dx) * 0.45,
    neckR.dy,
    neckR.dx,
    neckR.dy,
  );
  path.cubicTo(
    neckR.dx,
    neckR.dy - 6,
    shoulderR.dx + (neckR.dx - shoulderR.dx) * 0.4,
    shoulderR.dy,
    shoulderR.dx,
    shoulderR.dy,
  );
  path.close();
  return path;
}

void _lay(ui.Path path, List<CubicSeg> segs, {required bool move}) {
  if (segs.isEmpty) return;
  if (move) path.moveTo(segs.first.a.dx, segs.first.a.dy);
  for (final seg in segs) {
    path.cubicTo(
      seg.c1.dx,
      seg.c1.dy,
      seg.c2.dx,
      seg.c2.dy,
      seg.b.dx,
      seg.b.dy,
    );
  }
}

void _cloth(ui.Canvas canvas, ui.Path path, PartColors colors, int rgb) {
  final shadow = ui.Path.combine(
    ui.PathOperation.difference,
    path,
    path.shift(const ui.Offset(-16, -12)),
  );
  canvas.drawPath(path, ui.Paint()..color = colors.tone(rgb));
  canvas.drawPath(
    shadow,
    ui.Paint()..color = colors.tone(PartColors.shade(rgb)),
  );
  canvas.drawPath(
    path,
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = ui.StrokeJoin.round
      ..strokeCap = ui.StrokeCap.round
      ..color = colors.tone(colors.outline),
  );
}

ui.Path _union(List<ui.Path> paths) {
  var acc = paths.first;
  for (final path in paths.skip(1)) {
    acc = ui.Path.combine(ui.PathOperation.union, acc, path);
  }
  return acc;
}

const _femaleBelt = [
  [-0.55, 2.65, -0.18, 2.67, 0.18, 2.67, 0.55, 2.65],
  [0.55, 2.65, 0.56, 2.68, 0.56, 2.71, 0.55, 2.72],
  [0.55, 2.72, 0.18, 2.74, -0.18, 2.74, -0.55, 2.72],
  [-0.55, 2.72, -0.56, 2.71, -0.56, 2.68, -0.55, 2.65],
];

const _femaleKnot = [
  [-0.03, 2.685, -0.03, 2.660, 0.03, 2.660, 0.03, 2.685],
  [0.03, 2.685, 0.03, 2.710, -0.03, 2.710, -0.03, 2.685],
];

const _maleBelt = [
  [-0.67, 2.95, -0.22, 2.97, 0.22, 2.97, 0.67, 2.95],
  [0.67, 2.95, 0.68, 2.98, 0.68, 3.01, 0.67, 3.02],
  [0.67, 3.02, 0.22, 3.04, -0.22, 3.04, -0.67, 3.02],
  [-0.67, 3.02, -0.68, 3.01, -0.68, 2.98, -0.67, 2.95],
];

const _maleKnot = [
  [-0.03, 2.985, -0.03, 2.960, 0.03, 2.960, 0.03, 2.985],
  [0.03, 2.985, 0.03, 3.010, -0.03, 3.010, -0.03, 2.985],
];
