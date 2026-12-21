import 'dart:math' as math;

import 'pose_angles.dart';

class Bone {
  const Bone(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  Bone operator +(Bone other) => Bone(x + other.x, y + other.y, z + other.z);

  Bone operator -(Bone other) => Bone(x - other.x, y - other.y, z - other.z);

  Bone operator *(double scale) => Bone(x * scale, y * scale, z * scale);

  Bone addY(double dy) => Bone(x, y + dy, z);

  double get length => math.sqrt(x * x + y * y + z * z);
}

/// Adult rest samples and the child remap.
///
/// Bone lengths are the sample spans times [yH]. Foot length is the
/// approved bone, 0.250 female / 0.300 male, also times [yH].
/// Every y, including joints above the neck base, uses
/// `y' = 1.12 + (y − 1.12) · yH`.
class RestRig {
  RestRig({required this.gender, required this.age});

  /// 0 female, 1 male.
  final double gender;

  /// 0 child, 1 adult. This is body height, not [SheetAge].
  final double age;

  static const neckBase = 1.12;
  static const headJoint = 0.90;

  double g(double female, double male) =>
      female + (male - female) * gender.clamp(0.0, 1.0);

  double get yH {
    final adult = g(6.75, 7.5);
    final child = g(5.0, 5.5);
    final height = child + age.clamp(0.0, 1.0) * (adult - child);
    return (height - neckBase) / (adult - neckBase);
  }

  double yOf(double adultY) => neckBase + (adultY - neckBase) * yH;

  /// Limb tube widths follow the existing body scale. Lengths use [yH].
  double get limbScale => 0.8 + 0.2 * age.clamp(0.0, 1.0);

  double get hipX => g(0.36, 0.38);
  double get hipAdultY => g(3.15, 3.55);
  double get hipY => yOf(hipAdultY);

  double get shoulderX => g(0.69, 0.89);
  double get shoulderAdultY => g(1.40, 1.45);

  double get upperArm =>
      _span(g(0.69, 0.89), g(1.40, 1.45), g(0.795, 1.017), g(2.60, 2.90)) * yH;

  double get forearm =>
      _span(g(0.795, 1.017), g(2.60, 2.90), g(0.856, 1.087), g(3.30, 3.70)) *
      yH;

  double get hand => g(0.70, 0.80) * yH;

  double get thigh =>
      _span(g(0.36, 0.38), g(3.15, 3.55), g(0.31, 0.33), g(4.97, 5.50)) * yH;

  double get shin =>
      _span(g(0.31, 0.33), g(4.97, 5.50), g(0.27, 0.29), g(6.50, 7.20)) * yH;

  /// Approved foot bone. The capsule later stops one radius above this end.
  double get foot => g(0.250, 0.300) * yH;

  double get spineLen => (hipAdultY - neckBase) * yH;

  double get neckLen => (neckBase - headJoint) * yH;

  /// Sole y when both legs and both feet point straight down.
  double get restSoleY => hipY + thigh + shin + foot;

  static double _span(double x0, double y0, double x1, double y1) {
    final dx = x1 - x0;
    final dy = y1 - y0;
    return math.sqrt(dx * dx + dy * dy);
  }
}

/// Joints after forward kinematics and the ground drop.
class SolvedPose {
  SolvedPose({
    required this.rig,
    required this.groundDrop,
    required this.pelvis,
    required this.neck,
    required this.head,
    required this.spineDir,
    required this.shoulderPos,
    required this.elbowPos,
    required this.wristPos,
    required this.handPos,
    required this.shoulderNeg,
    required this.elbowNeg,
    required this.wristNeg,
    required this.handNeg,
    required this.hipPos,
    required this.kneePos,
    required this.anklePos,
    required this.solePos,
    required this.hipNeg,
    required this.kneeNeg,
    required this.ankleNeg,
    required this.soleNeg,
  });

  final RestRig rig;

  /// Added to every joint y so the lower sole sits on [RestRig.restSoleY].
  /// Positive moves the skeleton down. Step is about 0.051 female / 0.055 male.
  final double groundDrop;

  final Bone pelvis;
  final Bone neck;
  final Bone head;
  final Bone spineDir;
  final Bone shoulderPos;
  final Bone elbowPos;
  final Bone wristPos;
  final Bone handPos;
  final Bone shoulderNeg;
  final Bone elbowNeg;
  final Bone wristNeg;
  final Bone handNeg;
  final Bone hipPos;
  final Bone kneePos;
  final Bone anklePos;
  final Bone solePos;
  final Bone hipNeg;
  final Bone kneeNeg;
  final Bone ankleNeg;
  final Bone soleNeg;

  double get restSoleY => rig.restSoleY;

  /// A torso or neck sample. [x] is a half-width or a joint x in adult H.
  Bone onSpine(double x, double adultY) {
    final y = rig.yOf(adultY);
    final Bone placed;
    if (y >= rig.hipY - 1e-9) {
      placed = Bone(x, y, 0);
    } else {
      placed = Bone(pelvis.x + x, 0, 0) + spineDir * (rig.hipY - y);
      // pelvis already includes the ground drop, and spineDir.y is the
      // foreshortened up axis. The y term above replaced pelvis.y, so put
      // the dropped pelvis y back.
      return Bone(placed.x, pelvis.y + placed.y, placed.z);
    }
    return placed.addY(groundDrop);
  }
}

Bone _v(double x, double y, double z) => Bone(x, y, z);

Bone _dir(double abduct, double flex, double side) {
  final d = limbDir(abduct, flex, side);
  return _v(d.x, d.y, d.z);
}

/// Spine points from the pelvis toward the neck. Positive flex leans +z.
Bone spineDirection(double flexDeg) {
  final f = flexDeg * math.pi / 180;
  return Bone(0, -math.cos(f), math.sin(f));
}

SolvedPose solvePose(RestRig rig, PoseAngles pose) {
  final spine = spineDirection(pose.spineFlex);
  final pelvis = Bone(0, rig.hipY, 0);
  final neck = pelvis + spine * rig.spineLen;
  final head = neck + spine * rig.neckLen;

  Bone shoulder(double x) {
    final y = rig.yOf(rig.shoulderAdultY);
    return pelvis + Bone(x, 0, 0) + spine * (rig.hipY - y);
  }

  ({Bone elbow, Bone wrist, Bone hand}) arm(
    Bone root,
    double abduct,
    double flex,
    double forearmFlex,
    double side,
  ) {
    final upper = _dir(abduct, flex, side);
    final elbow = root + upper * rig.upperArm;
    // Forearm flex positive folds back: it subtracts from the upper flex.
    final fore = _dir(abduct, flex - forearmFlex, side);
    final wrist = elbow + fore * rig.forearm;
    final hand = wrist + fore * rig.hand;
    return (elbow: elbow, wrist: wrist, hand: hand);
  }

  ({Bone knee, Bone ankle, Bone sole}) leg(
    Bone root,
    double abduct,
    double flex,
    double kneeFlex,
    double footFlex,
    double side,
  ) {
    final thigh = _dir(abduct, flex, side);
    final knee = root + thigh * rig.thigh;
    // Knee flex positive sends the shin back.
    final shin = _dir(abduct, flex - kneeFlex, side);
    final ankle = knee + shin * rig.shin;
    final foot = _dir(0, footFlex, side);
    final sole = ankle + foot * rig.foot;
    return (knee: knee, ankle: ankle, sole: sole);
  }

  final shoulderP = shoulder(rig.shoulderX);
  final shoulderN = shoulder(-rig.shoulderX);
  final armP = arm(
    shoulderP,
    pose.abductPos,
    pose.armFlexPos,
    pose.forearmFlexPos,
    1,
  );
  final armN = arm(
    shoulderN,
    pose.abductNeg,
    pose.armFlexNeg,
    pose.forearmFlexNeg,
    -1,
  );
  final hipP = Bone(rig.hipX, rig.hipY, 0);
  final hipN = Bone(-rig.hipX, rig.hipY, 0);
  final legP = leg(
    hipP,
    pose.thighAbductPos,
    pose.thighFlexPos,
    pose.kneeFlexPos,
    pose.footFlexPos,
    1,
  );
  final legN = leg(
    hipN,
    pose.thighAbductNeg,
    pose.thighFlexNeg,
    pose.kneeFlexNeg,
    pose.footFlexNeg,
    -1,
  );

  final lowest = math.max(legP.sole.y, legN.sole.y);
  final drop = rig.restSoleY - lowest;
  Bone down(Bone v) => v.addY(drop);

  return SolvedPose(
    rig: rig,
    groundDrop: drop,
    pelvis: down(pelvis),
    neck: down(neck),
    head: down(head),
    spineDir: spine,
    shoulderPos: down(shoulderP),
    elbowPos: down(armP.elbow),
    wristPos: down(armP.wrist),
    handPos: down(armP.hand),
    shoulderNeg: down(shoulderN),
    elbowNeg: down(armN.elbow),
    wristNeg: down(armN.wrist),
    handNeg: down(armN.hand),
    hipPos: down(hipP),
    kneePos: down(legP.knee),
    anklePos: down(legP.ankle),
    solePos: down(legP.sole),
    hipNeg: down(hipN),
    kneeNeg: down(legN.knee),
    ankleNeg: down(legN.ankle),
    soleNeg: down(legN.sole),
  );
}
