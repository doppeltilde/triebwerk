import 'dart:math' as math;
import 'dart:ui' as ui;

import '../body_frame.dart';
import '../hair_part.dart';
import '../head_part.dart';
import '../part_colors.dart';
import '../sheet_look.dart';
import 'pose_skel.dart';

/// Draws the body from its profiles along the posed bones.
///
/// [look.headScale] is the only head scale. [SolvedPose.rig] age shortens
/// bones and landmarks, and it does not multiply the head.
void paintPosedFigure(
  ui.Canvas canvas, {
  required SheetLook look,
  required SolvedPose pose,
  required double centerX,
  required double crownY,
  bool bones = true,
  void Function(ui.Canvas canvas)? onBody,
}) {
  final rig = pose.rig;
  final hpx = 537.0 * look.headScale;
  final colors = look.colors;

  ui.Offset px(double x, double y) =>
      ui.Offset(centerX + x * hpx, crownY + y * hpx);

  ui.Offset pv(Bone v) => px(v.x, v.y);

  double armW(int index) {
    const female = [0.27, 0.22, 0.24, 0.13];
    const male = [0.42, 0.32, 0.36, 0.20];
    return rig.g(female[index], male[index]) * hpx * rig.limbScale;
  }

  double legW(int index) {
    const female = [0.68, 0.52, 0.30, 0.30, 0.17];
    const male = [0.70, 0.60, 0.38, 0.40, 0.22];
    return rig.g(female[index], male[index]) * hpx * rig.limbScale;
  }

  final groundY = px(0, pose.restSoleY).dy;
  canvas.drawLine(
    ui.Offset(centerX - hpx * 1.8, groundY),
    ui.Offset(centerX + hpx * 1.8, groundY),
    ui.Paint()
      ..strokeWidth = 2
      ..color = const ui.Color(0xFF8A8178),
  );

  final headPx = pv(pose.head);
  const eyeAdult = (530 - 275) / 537;
  final eyeY = headPx.dy - (RestRig.headJoint - eyeAdult) * hpx;
  final headX = headPx.dx;
  const hair = HairPart();
  hair.paintBack(canvas, colors, look, centerX: headX, eyeY: eyeY);

  ui.Path legOf(Bone hip, Bone knee, Bone ankle, Bone sole, double side) {
    final midThigh = hip + (knee - hip) * 0.5;
    final midShin = knee + (ankle - knee) * 0.30;
    final thigh = limbPath(
      [pv(hip), pv(midThigh), pv(knee)],
      [legW(0), legW(1), legW(2)],
    );
    final shin = limbPath(
      [pv(knee), pv(midShin), pv(ankle)],
      [legW(2), legW(3), legW(4)],
    );
    final kneeCap = circlePath(pv(knee), legW(2) / 2);
    final ankleCap = circlePath(pv(ankle), legW(4) / 2);
    final foot = _foot(px, rig, ankle, sole, side);
    return _union([thigh, kneeCap, shin, ankleCap, foot]);
  }

  final legR = legOf(pose.hipPos, pose.kneePos, pose.anklePos, pose.solePos, 1);
  final legL = legOf(
    pose.hipNeg,
    pose.kneeNeg,
    pose.ankleNeg,
    pose.soleNeg,
    -1,
  );

  final edge = <ui.Offset>[
    for (final row in _torso)
      pv(pose.onSpine(rig.g(row.$1, row.$3), rig.g(row.$2, row.$4))),
  ];
  final dip = pv(pose.onSpine(0, rig.g(3.46, 3.81)));
  final torso = profilePath(
    edge,
    axisX: centerX,
    pelvisDrop: dip.dy - edge.last.dy,
  );

  // The shoulder joint sits outside the torso profile. The tube starts
  // inside the chest so the union has no gap at the deltoid.
  ui.Path armOf(Bone shoulder, Bone elbow, Bone wrist, Bone hand, double side) {
    final inset = armW(0) / hpx * 0.75;
    final root = Bone(shoulder.x - side * inset, shoulder.y, shoulder.z);
    final handW = rig.g(0.30, 0.40) * hpx * rig.limbScale;
    final mid = wrist + (hand - wrist) * 0.42;
    final upper = limbPath([pv(root), pv(elbow)], [armW(0), armW(1)]);
    final fore = limbPath([pv(elbow), pv(wrist)], [armW(2), armW(3)]);
    final palm = limbPath(
      [pv(wrist), pv(mid), pv(hand)],
      [armW(3), handW, handW * 0.62],
    );
    return _union([
      upper,
      circlePath(pv(elbow), math.max(armW(1), armW(2)) / 2),
      fore,
      circlePath(pv(wrist), armW(3) / 2),
      palm,
    ]);
  }

  final armR = armOf(
    pose.shoulderPos,
    pose.elbowPos,
    pose.wristPos,
    pose.handPos,
    1,
  );
  final armL = armOf(
    pose.shoulderNeg,
    pose.elbowNeg,
    pose.wristNeg,
    pose.handNeg,
    -1,
  );
  final trunk = _union([legR, legL, torso]);
  _cel(canvas, trunk, colors);
  _fill(canvas, armR, colors);
  _fill(canvas, armL, colors);
  // Stroke only the part of the arm outside the trunk, so the deltoid
  // joins the chest without a line across it and the hand stays its own shape.
  canvas.save();
  canvas.clipPath(_outside(trunk));
  _ink(canvas, armR, colors);
  _ink(canvas, armL, colors);
  canvas.restore();
  final footR = _foot(px, rig, pose.anklePos, pose.solePos, 1);
  final footL = _foot(px, rig, pose.ankleNeg, pose.soleNeg, -1);
  _footMarks(canvas, px, rig, pose.anklePos, pose.solePos, 1, colors, footR);
  _footMarks(canvas, px, rig, pose.ankleNeg, pose.soleNeg, -1, colors, footL);

  onBody?.call(canvas);

  if (bones) {
    _bones(canvas, pose, pv);
  }

  const HeadPart().paint(
    canvas,
    colors,
    centerX: headX,
    eyeY: eyeY,
    headScale: look.headScale,
    age: look.age,
    male: look.male,
    mood: look.mood,
    beard: look.beard,
    showAgeLines: look.showAgeLines,
    ageValue: look.ageValue,
  );
  hair.paintFront(canvas, colors, look, centerX: headX, eyeY: eyeY);
}

/// Orthographic side sticks. +z, toward the viewer, points to the right.
/// Front view hides a knee that swings toward the camera; this does not.
void paintPoseSide(
  ui.Canvas canvas,
  SolvedPose pose, {
  required double originX,
  required double crownY,
  required double hpx,
}) {
  ui.Offset p(Bone v) => ui.Offset(originX + v.z * hpx, crownY + v.y * hpx);
  final near = ui.Paint()
    ..strokeWidth = 7
    ..strokeCap = ui.StrokeCap.round
    ..color = const ui.Color(0xFF1F4E79);
  final far = ui.Paint()
    ..strokeWidth = 4
    ..strokeCap = ui.StrokeCap.round
    ..color = const ui.Color(0xFF8AA0B8);
  final ground = crownY + pose.restSoleY * hpx;
  canvas.drawLine(
    ui.Offset(originX - hpx * 0.4, ground),
    ui.Offset(originX + hpx * 1.1, ground),
    far,
  );
  void chain(List<Bone> joints, ui.Paint paint) {
    for (var i = 0; i < joints.length - 1; i++) {
      canvas.drawLine(p(joints[i]), p(joints[i + 1]), paint);
    }
    for (final joint in joints) {
      canvas.drawCircle(p(joint), 5, paint);
    }
  }

  chain([pose.pelvis, pose.neck, pose.head], near);
  chain([pose.shoulderNeg, pose.elbowNeg, pose.wristNeg, pose.handNeg], far);
  chain([pose.hipNeg, pose.kneeNeg, pose.ankleNeg, pose.soleNeg], far);
  chain([pose.shoulderPos, pose.elbowPos, pose.wristPos, pose.handPos], near);
  chain([pose.hipPos, pose.kneePos, pose.anklePos, pose.solePos], near);
}

void _bones(ui.Canvas canvas, SolvedPose pose, ui.Offset Function(Bone) pv) {
  final ink = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 3
    ..strokeCap = ui.StrokeCap.round
    ..color = const ui.Color(0xCC1F4E79);
  final dot = ui.Paint()..color = const ui.Color(0xFF1F4E79);
  void link(Bone a, Bone b) => canvas.drawLine(pv(a), pv(b), ink);
  void joint(Bone v) => canvas.drawCircle(pv(v), 5, dot);
  link(pose.pelvis, pose.neck);
  link(pose.neck, pose.head);
  for (final chain in [
    [pose.shoulderPos, pose.elbowPos, pose.wristPos, pose.handPos],
    [pose.shoulderNeg, pose.elbowNeg, pose.wristNeg, pose.handNeg],
    [pose.hipPos, pose.kneePos, pose.anklePos, pose.solePos],
    [pose.hipNeg, pose.kneeNeg, pose.ankleNeg, pose.soleNeg],
  ]) {
    for (var i = 0; i < chain.length - 1; i++) {
      link(chain[i], chain[i + 1]);
    }
    for (final jointV in chain) {
      joint(jointV);
    }
  }
  joint(pose.pelvis);
  joint(pose.neck);
}

ui.Path _foot(
  ui.Offset Function(double, double) px,
  RestRig rig,
  Bone ankle,
  Bone sole,
  double side,
) {
  final rows = rig.gender > 0.5 ? _maleFoot : _femaleFoot;
  return _mapped(px, rig, ankle, sole, side, rows);
}

void _footMarks(
  ui.Canvas canvas,
  ui.Offset Function(double, double) px,
  RestRig rig,
  Bone ankle,
  Bone sole,
  double side,
  PartColors colors,
  ui.Path foot,
) {
  final heel = rig.gender > 0.5 ? _maleHeel : _femaleHeel;
  final toe = rig.gender > 0.5 ? _maleToe : _femaleToe;
  canvas.save();
  canvas.clipPath(foot);
  canvas.drawPath(
    _mapped(px, rig, ankle, sole, side, heel),
    ui.Paint()..color = colors.tone(colors.skinShadow),
  );
  canvas.restore();
  canvas.drawPath(
    _mapped(px, rig, ankle, sole, side, toe),
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = PartColors.detail
      ..strokeCap = ui.StrokeCap.round
      ..color = colors.tone(colors.outline),
  );
}

ui.Path _mapped(
  ui.Offset Function(double, double) px,
  RestRig rig,
  Bone ankle,
  Bone sole,
  double side,
  List<List<double>> rows,
) {
  final anchorX = rig.g(0.27, 0.29);
  final anchorY = rig.g(6.50, 7.20);
  final dx = sole.x - ankle.x;
  final dy = sole.y - ankle.y;
  final len = math.max(1e-6, math.sqrt(dx * dx + dy * dy));
  final downX = dx / len;
  final downY = dy / len;
  final rightX = downY;
  final rightY = -downX;

  ui.Offset at(double x, double y) {
    final lx = (x - anchorX) * rig.limbScale * side;
    final ly = (y - anchorY) * rig.yH;
    return px(
      ankle.x + rightX * lx + downX * ly,
      ankle.y + rightY * lx + downY * ly,
    );
  }

  final path = ui.Path();
  final origin = at(rows.first[0], rows.first[1]);
  path.moveTo(origin.dx, origin.dy);
  for (final row in rows) {
    final c1 = at(row[2], row[3]);
    final c2 = at(row[4], row[5]);
    final end = at(row[6], row[7]);
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
  }
  return path;
}

void _cel(ui.Canvas canvas, ui.Path path, PartColors colors) {
  _fill(canvas, path, colors);
  _ink(canvas, path, colors);
}

void _fill(ui.Canvas canvas, ui.Path path, PartColors colors) {
  final shadow = ui.Path.combine(
    ui.PathOperation.difference,
    path,
    path.shift(const ui.Offset(-18, -14)),
  );
  canvas.drawPath(path, ui.Paint()..color = colors.tone(colors.skin));
  canvas.drawPath(
    shadow,
    ui.Paint()..color = colors.tone(PartColors.shade(colors.skin, warm: true)),
  );
}

void _ink(ui.Canvas canvas, ui.Path path, PartColors colors) {
  canvas.drawPath(
    path,
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = PartColors.silhouette
      ..strokeJoin = ui.StrokeJoin.round
      ..strokeCap = ui.StrokeCap.round
      ..color = colors.tone(colors.outline),
  );
}

ui.Path _outside(ui.Path body) {
  final rect = ui.Path()..addRect(body.getBounds().inflate(800));
  return ui.Path.combine(ui.PathOperation.difference, rect, body);
}

ui.Path _union(List<ui.Path> paths) {
  var acc = paths.first;
  for (final path in paths.skip(1)) {
    acc = ui.Path.combine(ui.PathOperation.union, acc, path);
  }
  return acc;
}

/// Half-width x and y. The fourth pair is the neck-to-shoulder cubic at t=0.5.
const _torso = <(double, double, double, double)>[
  (0.14, 0.90, 0.19, 0.90),
  (0.15, 1.00, 0.21, 1.00),
  (0.165, 1.08, 0.23, 1.06),
  (0.294, 1.180, 0.395, 1.158),
  (0.60, 1.28, 0.80, 1.27),
  (0.57, 1.65, 0.80, 1.70),
  (0.62, 1.85, 0.80, 2.00),
  (0.52, 2.25, 0.68, 2.50),
  (0.50, 2.65, 0.62, 2.95),
  (0.72, 3.15, 0.70, 3.55),
  (0.60, 3.40, 0.58, 3.75),
];

const _femaleFoot = [
  [0.350, 6.505, 0.420, 6.540, 0.470, 6.610, 0.455, 6.680],
  [0.455, 6.680, 0.420, 6.740, 0.370, 6.750, 0.320, 6.750],
  [0.320, 6.750, 0.270, 6.750, 0.210, 6.730, 0.185, 6.670],
  [0.185, 6.670, 0.170, 6.600, 0.175, 6.530, 0.200, 6.505],
  [0.200, 6.505, 0.250, 6.485, 0.310, 6.485, 0.350, 6.505],
];

const _femaleToe = [
  [0.230, 6.690, 0.225, 6.720, 0.220, 6.740, 0.235, 6.748],
];

const _femaleHeel = [
  [0.340, 6.530, 0.400, 6.560, 0.420, 6.630, 0.380, 6.680],
  [0.380, 6.680, 0.350, 6.640, 0.330, 6.580, 0.340, 6.530],
];

const _maleFoot = [
  [0.400, 7.205, 0.470, 7.260, 0.530, 7.360, 0.510, 7.430],
  [0.510, 7.430, 0.480, 7.490, 0.420, 7.500, 0.354, 7.500],
  [0.354, 7.500, 0.290, 7.500, 0.230, 7.470, 0.204, 7.420],
  [0.204, 7.420, 0.180, 7.340, 0.175, 7.250, 0.190, 7.205],
  [0.190, 7.205, 0.250, 7.180, 0.340, 7.180, 0.400, 7.205],
];

const _maleToe = [
  [0.250, 7.440, 0.245, 7.470, 0.250, 7.490, 0.270, 7.498],
];

const _maleHeel = [
  [0.370, 7.240, 0.450, 7.280, 0.480, 7.370, 0.430, 7.430],
  [0.430, 7.430, 0.390, 7.380, 0.360, 7.300, 0.370, 7.240],
];
