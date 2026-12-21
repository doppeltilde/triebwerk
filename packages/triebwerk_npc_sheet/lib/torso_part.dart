import 'dart:ui' as ui;

import 'cel_part.dart';
import 'part_colors.dart';

/// Neck through crotch, in master space, then widened about x = 512.
class TorsoPart extends CelPart {
  const TorsoPart();

  @override
  String get id => 'torso';

  @override
  int get zOrder => 2;

  @override
  ui.Offset get anchor => const ui.Offset(512, 440);

  @override
  @override
  void paint(ui.Canvas canvas, PartColors colors, {double shoulder = 0}) {
    final body = widenBody(_silhouette(shoulder));
    hardFill(canvas, body, colors.skin, colors);
    final chin = ui.Path.combine(
      ui.PathOperation.intersect,
      widenBody(_underChin()),
      body,
    );
    canvas.drawPath(chin, ui.Paint()..color = colors.tone(colors.skinShadow));
  }

  ui.Path _silhouette(double shoulder) {
    double xAt(double x, double y) {
      final t = ((y - 320) / 560).clamp(0.0, 1.0);
      final spread = 1 + shoulder * (0.18 * (1 - t) - 0.10 * t);
      return 512 + (x - 512) * spread;
    }

    void bend(
      ui.Path path,
      double x1,
      double y1,
      double x2,
      double y2,
      double x,
      double y,
    ) {
      cubic(path, xAt(x1, y1), y1, xAt(x2, y2), y2, xAt(x, y), y);
    }

    final path = ui.Path()..moveTo(xAt(488, 340), 340);
    bend(path, 488, 396, 430, 412, 370, 440);
    bend(path, 358, 490, 382, 530, 400, 560);
    bend(path, 412, 620, 420, 660, 427, 700);
    bend(path, 432, 770, 360, 820, 377, 860);
    bend(path, 420, 940, 470, 990, 512, 1000);
    bend(path, 554, 990, 604, 940, 647, 860);
    bend(path, 664, 820, 592, 770, 597, 700);
    bend(path, 604, 660, 612, 620, 624, 560);
    bend(path, 642, 530, 666, 490, 654, 440);
    bend(path, 594, 412, 536, 396, 536, 340);
    bend(path, 524, 334, 500, 334, 488, 340);
    return path;
  }

  ui.Path _underChin() {
    final path = ui.Path()..moveTo(470, 352);
    cubic(path, 490, 392, 534, 392, 554, 352);
    cubic(path, 534, 430, 490, 430, 470, 352);
    return path;
  }
}
