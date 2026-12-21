import 'dart:ui' as ui;

import 'cel_part.dart';
import 'part_colors.dart';

/// Arms end at a 36px mitten. Wrist y = 950, fingertips y = 1130.
/// The thumb is its own shape.
class ArmsPart extends CelPart {
  const ArmsPart();

  @override
  String get id => 'arms';

  @override
  int get zOrder => 3;

  @override
  ui.Offset get anchor => const ui.Offset(370, 450);

  @override
  @override
  void paint(ui.Canvas canvas, PartColors colors, {double shoulder = 0}) {
    for (final mirror in const [false, true]) {
      final shift = (mirror ? 26.0 : -26.0) * shoulder;
      hardFill(
        canvas,
        widenBody(_arm(mirror).shift(ui.Offset(shift, 0))),
        colors.skin,
        colors,
      );
      hardFill(
        canvas,
        widenBody(_thumb(mirror).shift(ui.Offset(shift, 0))),
        colors.skin,
        colors,
      );
    }
  }

  ui.Path _arm(bool mirror) {
    double x(double value) => mirror ? 1024 - value : value;
    final path = ui.Path()..moveTo(x(348), 450);
    cubic(path, x(330), 540, x(322), 640, x(327), 700);
    cubic(path, x(318), 800, x(310), 890, x(312), 950);
    cubic(path, x(300), 1020, x(296), 1090, x(306), 1130);
    cubic(path, x(318), 1142, x(330), 1142, x(342), 1130);
    cubic(path, x(348), 1090, x(350), 1020, x(346), 950);
    cubic(path, x(358), 860, x(366), 760, x(363), 700);
    cubic(path, x(370), 620, x(388), 520, x(394), 450);
    cubic(path, x(378), 436, x(362), 436, x(348), 450);
    return path;
  }

  ui.Path _thumb(bool mirror) {
    double x(double value) => mirror ? 1024 - value : value;
    final path = ui.Path()..moveTo(x(346), 980);
    cubic(path, x(372), 1000, x(390), 1048, x(372), 1090);
    cubic(path, x(360), 1102, x(348), 1064, x(344), 1010);
    cubic(path, x(342), 992, x(344), 984, x(346), 980);
    return path;
  }
}
