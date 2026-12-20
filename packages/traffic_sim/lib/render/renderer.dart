import '../sim/vec2.dart';

/// Drawing surface supplied by the host engine.
///
/// Colors are 0xAARRGGBB integers. The simulation never imports dart:ui.
abstract class Renderer {
  void drawPath(
    List<Vec2> points, {
    required double width,
    required int color,
    bool round = true,
  });

  void drawPolygon(List<Vec2> points, int color);

  void drawCircle(Vec2 center, double radius, int color);

  void drawRoundedRect(
    Vec2 center,
    Vec2 size,
    double angle,
    double radius,
    int color,
  );

  void drawText(
    String text,
    Vec2 pos, {
    required double size,
    required int color,
    double letterSpacing = 0,
  });

  void pushTransform(Vec2 translate, double rotation, double scale);

  void popTransform();
}

/// Host loop: advance the simulation, then draw it.
abstract class GameLoopHook {
  void update(double dt);

  void render(Renderer renderer);
}
