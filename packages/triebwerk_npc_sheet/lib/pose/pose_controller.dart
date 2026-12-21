import 'package:flutter/foundation.dart';

import 'pose_angles.dart';

/// Holds the live pose. A [Ticker] calls [tick] every frame.
/// W1 keeps the pose still; later phases read [elapsed] for the cloth step.
class PoseController extends ChangeNotifier {
  PoseController({this.angles = PoseAngles.idle, this.preset = 'idle'});

  PoseAngles angles;
  String preset;
  Duration elapsed = Duration.zero;

  void tick(Duration dt) {
    elapsed += dt;
  }

  void applyPreset(String name) {
    final next = PoseAngles.presets[name];
    if (next == null) return;
    preset = name;
    angles = next;
    notifyListeners();
  }

  void setAngle(PoseJoint joint, double degrees) {
    angles = angles.withJoint(joint, degrees);
    preset = 'custom';
    notifyListeners();
  }
}
