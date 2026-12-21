import 'dart:typed_data';
import 'dart:ui' as ui;

import 'part_colors.dart';

/// One swappable piece. [paint] draws in its own local space; the part
/// translates to [anchor] itself.
abstract class CelPart {
  const CelPart();

  String get id;
  int get zOrder;
  ui.Offset get anchor;

  void paint(ui.Canvas canvas, PartColors colors);

  void hardFill(
    ui.Canvas canvas,
    ui.Path path,
    int color,
    PartColors colors, {
    bool cool = false,
  }) {
    final shadow = ui.Path.combine(
      ui.PathOperation.difference,
      path,
      path.shift(const ui.Offset(-18, -14)),
    );
    canvas.drawPath(path, ui.Paint()..color = colors.tone(color));
    canvas.drawPath(
      shadow,
      ui.Paint()
        ..color = colors.tone(PartColors.shade(color, cool: cool, warm: !cool)),
    );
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

  void detailLine(ui.Canvas canvas, ui.Path path, PartColors colors) {
    canvas.drawPath(
      path,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = PartColors.detail
        ..strokeJoin = ui.StrokeJoin.round
        ..strokeCap = ui.StrokeCap.round
        ..color = colors.tone(colors.outline),
    );
  }
}

/// Widens a master-space body path about x = 512. The head and the canvas stay put.
ui.Path widenBody(ui.Path path) {
  final matrix = Float64List(16);
  matrix[0] = 1.25;
  matrix[5] = 1;
  matrix[10] = 1;
  matrix[15] = 1;
  matrix[12] = 512 * (1 - 1.25);
  return path.transform(matrix);
}

void cubic(
  ui.Path path,
  double x1,
  double y1,
  double x2,
  double y2,
  double x,
  double y,
) {
  path.cubicTo(x1, y1, x2, y2, x, y);
}
