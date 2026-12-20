import 'dart:math' as math;

import 'vec2.dart';

/// Pan and zoom for a map that keeps its world size.
class Camera {
  Camera({
    this.position = Vec2.zero,
    this.zoom = 1,
    this.minZoom = 0.35,
    this.maxZoom = 3.5,
    this.boundsMin = Vec2.zero,
    this.boundsMax = const Vec2(1200, 900),
  });

  Vec2 position;
  double zoom;
  final double minZoom;
  final double maxZoom;
  Vec2 boundsMin;
  Vec2 boundsMax;

  void pan(Vec2 delta) {
    position = position + delta;
    clamp();
  }

  void zoomBy(double factor, {Vec2? focus}) {
    final next = (zoom * factor).clamp(minZoom, maxZoom);
    if (focus != null) {
      final before = screenToWorld(focus);
      zoom = next;
      final after = screenToWorld(focus);
      position = position + (before - after) * zoom;
    } else {
      zoom = next;
    }
    clamp();
  }

  void clamp() {
    zoom = zoom.clamp(minZoom, maxZoom);
    final x = position.x.clamp(boundsMin.x, boundsMax.x);
    final y = position.y.clamp(boundsMin.y, boundsMax.y);
    position = Vec2(x.toDouble(), y.toDouble());
  }

  Vec2 worldToScreen(Vec2 world) => (world - position) * zoom;

  Vec2 screenToWorld(Vec2 screen) => position + screen * (1 / zoom);

  /// Fit the world into a viewport without changing the world's own size.
  void fit(double width, double height) {
    final worldW = math.max(1, boundsMax.x - boundsMin.x);
    final worldH = math.max(1, boundsMax.y - boundsMin.y);
    zoom = math.min(width / worldW, height / worldH).clamp(minZoom, maxZoom);
    position = boundsMin;
  }
}
