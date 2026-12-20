import '../sim/vec2.dart';
import 'renderer.dart';

/// Renderer that records nothing. Used by headless tests and benchmarks.
class NullRenderer implements Renderer {
  int calls = 0;

  @override
  void drawPath(
    List<Vec2> points, {
    required double width,
    required int color,
    bool round = true,
  }) {
    calls++;
  }

  @override
  void drawPolygon(List<Vec2> points, int color) {
    calls++;
  }

  @override
  void drawCircle(Vec2 center, double radius, int color) {
    calls++;
  }

  @override
  void drawRoundedRect(
    Vec2 center,
    Vec2 size,
    double angle,
    double radius,
    int color,
  ) {
    calls++;
  }

  @override
  void drawText(
    String text,
    Vec2 pos, {
    required double size,
    required int color,
    double letterSpacing = 0,
  }) {
    calls++;
  }

  @override
  void pushTransform(Vec2 translate, double rotation, double scale) {
    calls++;
  }

  @override
  void popTransform() {
    calls++;
  }
}
