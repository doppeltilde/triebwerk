import 'dart:ui';

import '../sim/vec2.dart';
import 'renderer.dart';

/// Reference [Renderer] that paints onto a Flutter [Canvas].
class CanvasRenderer implements Renderer {
  CanvasRenderer(this.canvas);

  final Canvas canvas;

  @override
  void drawPath(
    List<Vec2> points, {
    required double width,
    required int color,
    bool round = true,
  }) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.x, points.first.y);
    for (final point in points.skip(1)) {
      path.lineTo(point.x, point.y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = Color(color)
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = round ? StrokeCap.round : StrokeCap.butt
        ..strokeJoin = round ? StrokeJoin.round : StrokeJoin.miter,
    );
  }

  @override
  void drawPolygon(List<Vec2> points, int color) {
    if (points.length < 3) return;
    final path = Path()..moveTo(points.first.x, points.first.y);
    for (final point in points.skip(1)) {
      path.lineTo(point.x, point.y);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = Color(color));
  }

  @override
  void drawCircle(Vec2 center, double radius, int color) {
    canvas.drawCircle(
      Offset(center.x, center.y),
      radius,
      Paint()..color = Color(color),
    );
  }

  @override
  void drawRoundedRect(
    Vec2 center,
    Vec2 size,
    double angle,
    double radius,
    int color,
  ) {
    canvas.save();
    canvas.translate(center.x, center.y);
    canvas.rotate(angle);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: size.x, height: size.y),
        Radius.circular(radius),
      ),
      Paint()..color = Color(color),
    );
    canvas.restore();
  }

  @override
  void drawText(
    String text,
    Vec2 pos, {
    required double size,
    required int color,
    double letterSpacing = 0,
  }) {
    final builder = ParagraphBuilder(ParagraphStyle(fontSize: size))
      ..pushStyle(TextStyle(color: Color(color), letterSpacing: letterSpacing));
    builder.addText(text);
    final paragraph = builder.build()
      ..layout(const ParagraphConstraints(width: 400));
    canvas.drawParagraph(paragraph, Offset(pos.x, pos.y));
  }

  @override
  void pushTransform(Vec2 translate, double rotation, double scale) {
    canvas.save();
    canvas.translate(translate.x, translate.y);
    canvas.rotate(rotation);
    canvas.scale(scale);
  }

  @override
  void popTransform() => canvas.restore();
}
