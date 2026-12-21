import 'dart:math' as math;

/// Absolute degrees from straight down.
///
/// Knee flex: positive = the shin goes back, away from the viewer.
/// Forearm flex uses that same sign: positive folds the hand back.
/// Spine flex: positive leans the chest toward the viewer.
/// Abduct: positive swings the limb outward.
/// Upper-arm and thigh flex: positive swings the limb toward the viewer.
/// Foot flex: positive swings the sole toward the viewer. Zero keeps the
/// foot pointing straight down, so a tilted shin does not tip the sole.
class PoseAngles {
  const PoseAngles({
    this.spineFlex = 0,
    this.abductPos = 0,
    this.abductNeg = 0,
    this.armFlexPos = 0,
    this.armFlexNeg = 0,
    this.forearmFlexPos = 0,
    this.forearmFlexNeg = 0,
    this.thighFlexPos = 0,
    this.thighFlexNeg = 0,
    this.thighAbductPos = 0,
    this.thighAbductNeg = 0,
    this.kneeFlexPos = 0,
    this.kneeFlexNeg = 0,
    this.footFlexPos = 0,
    this.footFlexNeg = 0,
  });

  /// Idle keeps the standing 5° arms. Every other joint is straight down.
  static const idle = PoseAngles(abductPos: 5, abductNeg: 5);

  static const armsOut = PoseAngles(abductPos: 90, abductNeg: 90);

  /// +x is the leading side: knee forward, opposite arm forward.
  /// Knee flex +25 folds that shin back so the foot drops under the knee.
  static const step = PoseAngles(
    thighFlexPos: 25,
    kneeFlexPos: 25,
    armFlexPos: -15,
    thighFlexNeg: -10,
    armFlexNeg: 20,
  );

  static const bend = PoseAngles(spineFlex: 20);

  /// Every joint is uniform inside its slider range.
  factory PoseAngles.random(math.Random random) {
    double pick(PoseJoint joint) {
      final span = ranges[joint]!;
      return span.$1 + random.nextDouble() * (span.$2 - span.$1);
    }

    return PoseAngles(
      spineFlex: pick(PoseJoint.spineFlex),
      abductPos: pick(PoseJoint.abductPos),
      abductNeg: pick(PoseJoint.abductNeg),
      armFlexPos: pick(PoseJoint.armFlexPos),
      armFlexNeg: pick(PoseJoint.armFlexNeg),
      forearmFlexPos: pick(PoseJoint.forearmFlexPos),
      forearmFlexNeg: pick(PoseJoint.forearmFlexNeg),
      thighFlexPos: pick(PoseJoint.thighFlexPos),
      thighFlexNeg: pick(PoseJoint.thighFlexNeg),
      thighAbductPos: pick(PoseJoint.thighAbductPos),
      thighAbductNeg: pick(PoseJoint.thighAbductNeg),
      kneeFlexPos: pick(PoseJoint.kneeFlexPos),
      kneeFlexNeg: pick(PoseJoint.kneeFlexNeg),
      footFlexPos: pick(PoseJoint.footFlexPos),
      footFlexNeg: pick(PoseJoint.footFlexNeg),
    );
  }

  static const presets = <String, PoseAngles>{
    'idle': idle,
    'armsOut': armsOut,
    'step': step,
    'bend': bend,
  };

  final double spineFlex;
  final double abductPos;
  final double abductNeg;
  final double armFlexPos;
  final double armFlexNeg;
  final double forearmFlexPos;
  final double forearmFlexNeg;
  final double thighFlexPos;
  final double thighFlexNeg;
  final double thighAbductPos;
  final double thighAbductNeg;

  /// Positive sends the shin back. See the class note.
  final double kneeFlexPos;
  final double kneeFlexNeg;
  final double footFlexPos;
  final double footFlexNeg;

  static const ranges = <PoseJoint, (double, double)>{
    PoseJoint.spineFlex: (-10, 40),
    PoseJoint.abductPos: (-30, 180),
    PoseJoint.abductNeg: (-30, 180),
    PoseJoint.armFlexPos: (-30, 180),
    PoseJoint.armFlexNeg: (-30, 180),
    PoseJoint.forearmFlexPos: (-30, 180),
    PoseJoint.forearmFlexNeg: (-30, 180),
    PoseJoint.thighFlexPos: (-30, 90),
    PoseJoint.thighFlexNeg: (-30, 90),
    PoseJoint.thighAbductPos: (-30, 90),
    PoseJoint.thighAbductNeg: (-30, 90),
    PoseJoint.kneeFlexPos: (0, 140),
    PoseJoint.kneeFlexNeg: (0, 140),
    PoseJoint.footFlexPos: (-45, 45),
    PoseJoint.footFlexNeg: (-45, 45),
  };

  double value(PoseJoint joint) => switch (joint) {
    PoseJoint.spineFlex => spineFlex,
    PoseJoint.abductPos => abductPos,
    PoseJoint.abductNeg => abductNeg,
    PoseJoint.armFlexPos => armFlexPos,
    PoseJoint.armFlexNeg => armFlexNeg,
    PoseJoint.forearmFlexPos => forearmFlexPos,
    PoseJoint.forearmFlexNeg => forearmFlexNeg,
    PoseJoint.thighFlexPos => thighFlexPos,
    PoseJoint.thighFlexNeg => thighFlexNeg,
    PoseJoint.thighAbductPos => thighAbductPos,
    PoseJoint.thighAbductNeg => thighAbductNeg,
    PoseJoint.kneeFlexPos => kneeFlexPos,
    PoseJoint.kneeFlexNeg => kneeFlexNeg,
    PoseJoint.footFlexPos => footFlexPos,
    PoseJoint.footFlexNeg => footFlexNeg,
  };

  PoseAngles withJoint(PoseJoint joint, double degrees) {
    final span = ranges[joint]!;
    final clamped = degrees.clamp(span.$1, span.$2);
    return copyWith(
      spineFlex: joint == PoseJoint.spineFlex ? clamped : null,
      abductPos: joint == PoseJoint.abductPos ? clamped : null,
      abductNeg: joint == PoseJoint.abductNeg ? clamped : null,
      armFlexPos: joint == PoseJoint.armFlexPos ? clamped : null,
      armFlexNeg: joint == PoseJoint.armFlexNeg ? clamped : null,
      forearmFlexPos: joint == PoseJoint.forearmFlexPos ? clamped : null,
      forearmFlexNeg: joint == PoseJoint.forearmFlexNeg ? clamped : null,
      thighFlexPos: joint == PoseJoint.thighFlexPos ? clamped : null,
      thighFlexNeg: joint == PoseJoint.thighFlexNeg ? clamped : null,
      thighAbductPos: joint == PoseJoint.thighAbductPos ? clamped : null,
      thighAbductNeg: joint == PoseJoint.thighAbductNeg ? clamped : null,
      kneeFlexPos: joint == PoseJoint.kneeFlexPos ? clamped : null,
      kneeFlexNeg: joint == PoseJoint.kneeFlexNeg ? clamped : null,
      footFlexPos: joint == PoseJoint.footFlexPos ? clamped : null,
      footFlexNeg: joint == PoseJoint.footFlexNeg ? clamped : null,
    );
  }

  PoseAngles copyWith({
    double? spineFlex,
    double? abductPos,
    double? abductNeg,
    double? armFlexPos,
    double? armFlexNeg,
    double? forearmFlexPos,
    double? forearmFlexNeg,
    double? thighFlexPos,
    double? thighFlexNeg,
    double? thighAbductPos,
    double? thighAbductNeg,
    double? kneeFlexPos,
    double? kneeFlexNeg,
    double? footFlexPos,
    double? footFlexNeg,
  }) {
    return PoseAngles(
      spineFlex: spineFlex ?? this.spineFlex,
      abductPos: abductPos ?? this.abductPos,
      abductNeg: abductNeg ?? this.abductNeg,
      armFlexPos: armFlexPos ?? this.armFlexPos,
      armFlexNeg: armFlexNeg ?? this.armFlexNeg,
      forearmFlexPos: forearmFlexPos ?? this.forearmFlexPos,
      forearmFlexNeg: forearmFlexNeg ?? this.forearmFlexNeg,
      thighFlexPos: thighFlexPos ?? this.thighFlexPos,
      thighFlexNeg: thighFlexNeg ?? this.thighFlexNeg,
      thighAbductPos: thighAbductPos ?? this.thighAbductPos,
      thighAbductNeg: thighAbductNeg ?? this.thighAbductNeg,
      kneeFlexPos: kneeFlexPos ?? this.kneeFlexPos,
      kneeFlexNeg: kneeFlexNeg ?? this.kneeFlexNeg,
      footFlexPos: footFlexPos ?? this.footFlexPos,
      footFlexNeg: footFlexNeg ?? this.footFlexNeg,
    );
  }
}

enum PoseJoint {
  spineFlex,
  abductPos,
  abductNeg,
  armFlexPos,
  armFlexNeg,
  forearmFlexPos,
  forearmFlexNeg,
  thighFlexPos,
  thighFlexNeg,
  thighAbductPos,
  thighAbductNeg,
  kneeFlexPos,
  kneeFlexNeg,
  footFlexPos,
  footFlexNeg,
}

extension PoseJointLabel on PoseJoint {
  String get label => switch (this) {
    PoseJoint.spineFlex => 'Spine flex',
    PoseJoint.abductPos => '+x arm abduct',
    PoseJoint.abductNeg => '−x arm abduct',
    PoseJoint.armFlexPos => '+x arm flex',
    PoseJoint.armFlexNeg => '−x arm flex',
    PoseJoint.forearmFlexPos => '+x forearm (+ folds back)',
    PoseJoint.forearmFlexNeg => '−x forearm (+ folds back)',
    PoseJoint.thighFlexPos => '+x thigh flex',
    PoseJoint.thighFlexNeg => '−x thigh flex',
    PoseJoint.thighAbductPos => '+x thigh abduct',
    PoseJoint.thighAbductNeg => '−x thigh abduct',
    PoseJoint.kneeFlexPos => '+x knee (+ shin back)',
    PoseJoint.kneeFlexNeg => '−x knee (+ shin back)',
    PoseJoint.footFlexPos => '+x foot flex',
    PoseJoint.footFlexNeg => '−x foot flex',
  };
}

/// Straight down, then outward abduct and viewer-facing flex.
/// [side] is +1 on +x and −1 on −x.
({double x, double y, double z}) limbDir(
  double abductDeg,
  double flexDeg,
  double side,
) {
  final a = abductDeg * math.pi / 180;
  final f = flexDeg * math.pi / 180;
  return (
    x: side * math.sin(a) * math.cos(f),
    y: math.cos(a) * math.cos(f),
    z: math.sin(f),
  );
}
