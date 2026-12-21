import 'dart:ui' as ui;

import 'cel_part.dart';
import 'part_colors.dart';

/// Both legs. The knee sits at y = 1380. Feet are mirrored and do not meet.
class LegsPart extends CelPart {
  const LegsPart();

  @override
  String get id => 'legs';

  @override
  int get zOrder => 1;

  @override
  ui.Offset get anchor => const ui.Offset(440, 860);

  @override
  @override
  void paint(ui.Canvas canvas, PartColors colors, {double shoulder = 0}) {
    final tuck = 12.0 * shoulder;
    hardFill(
      canvas,
      widenBody(_leg(false).shift(ui.Offset(tuck, 0))),
      colors.skin,
      colors,
    );
    hardFill(
      canvas,
      widenBody(_leg(true).shift(ui.Offset(-tuck, 0))),
      colors.skin,
      colors,
    );
  }

  ui.Path _leg(bool mirror) {
    double x(double value) => mirror ? 1024 - value : value;
    final path = ui.Path()..moveTo(x(404), 860);
    cubic(path, x(396), 1040, x(410), 1220, x(420), 1320);
    cubic(path, x(424), 1352, x(426), 1368, x(428), 1380);
    cubic(path, x(432), 1500, x(442), 1620, x(454), 1700);
    cubic(path, x(452), 1752, x(432), 1800, x(418), 1816);
    cubic(path, x(440), 1830, x(486), 1830, x(498), 1816);
    cubic(path, x(486), 1790, x(480), 1750, x(482), 1700);
    cubic(path, x(486), 1580, x(480), 1460, x(472), 1380);
    cubic(path, x(468), 1280, x(478), 1100, x(480), 980);
    cubic(path, x(482), 920, x(478), 880, x(476), 860);
    cubic(path, x(452), 844, x(428), 844, x(404), 860);
    return path;
  }
}
