import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../sheet_look.dart';
import 'pose_angles.dart';
import 'pose_body.dart';
import 'pose_controller.dart';
import 'pose_skel.dart';

/// One posed figure plus a slider for every joint.
/// Knee flex is labeled so positive reads as the shin going back.
class PoseLab extends StatefulWidget {
  const PoseLab({super.key, required this.look, this.bodyAge = 1});

  final SheetLook look;
  final double bodyAge;

  @override
  State<PoseLab> createState() => _PoseLabState();
}

class _PoseLabState extends State<PoseLab> with SingleTickerProviderStateMixin {
  late final PoseController _pose;
  late final Ticker _ticker;

  @override
  void initState() {
    super.initState();
    _pose = PoseController()..addListener(_onPose);
    _ticker = createTicker(_pose.tick)..start();
  }

  void _onPose() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    _pose.removeListener(_onPose);
    _pose.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final solved = solvePose(
      RestRig(gender: widget.look.male ? 1 : 0, age: widget.bodyAge),
      _pose.angles,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final name in PoseAngles.presets.keys)
              TextButton(
                onPressed: () => _pose.applyPreset(name),
                child: Text(name),
              ),
          ],
        ),
        SizedBox(
          height: 420,
          child: ClipRect(
            child: Transform.scale(
              scale: 0.2,
              alignment: Alignment.topCenter,
              child: CustomPaint(
                size: const Size(1200, 2200),
                painter: _PosePainter(look: widget.look, pose: solved),
              ),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                for (final joint in PoseJoint.values)
                  _slider(joint, _pose.angles.value(joint)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _slider(PoseJoint joint, double value) {
    final span = PoseAngles.ranges[joint]!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          SizedBox(width: 220, child: Text(joint.label)),
          Expanded(
            child: Slider(
              value: value.clamp(span.$1, span.$2),
              min: span.$1,
              max: span.$2,
              onChanged: (next) => _pose.setAngle(joint, next),
            ),
          ),
          SizedBox(width: 48, child: Text(value.toStringAsFixed(0))),
        ],
      ),
    );
  }
}

class _PosePainter extends CustomPainter {
  const _PosePainter({required this.look, required this.pose});

  final SheetLook look;
  final SolvedPose pose;

  @override
  void paint(Canvas canvas, Size size) {
    paintPosedFigure(
      canvas,
      look: look,
      pose: pose,
      centerX: size.width / 2,
      crownY: 80,
    );
  }

  @override
  bool shouldRepaint(_PosePainter oldDelegate) => true;
}
