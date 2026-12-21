import 'dart:math' as math;
import 'dart:ui';

import 'flora_mesh.dart';

class _Turtle {
  _Turtle({
    required this.position,
    required this.heading,
    required this.width,
    required this.depth,
  });

  Offset position;
  double heading;
  double width;
  int depth;

  _Turtle copy() =>
      _Turtle(position: position, heading: heading, width: width, depth: depth);
}

/// Interpret a rewritten L-system string as 2D plant geometry.
///
/// The turtle starts at the origin, heading up the canvas. `F` and `G` draw,
/// `f` moves, `+` and `-` turn, `[` and `]` branch, `L` places a leaf, and
/// `B` places a bloom.
FloraMesh interpretTurtle(
  String word, {
  required double angleDegrees,
  required double step,
  required double width,
  double leafSize = 2.4,
  double bloomSize = 2.2,
}) {
  final turn = angleDegrees * math.pi / 180;
  final stack = <_Turtle>[];
  var turtle = _Turtle(
    position: Offset.zero,
    heading: -math.pi / 2,
    width: width,
    depth: 0,
  );
  final segments = <FloraSegment>[];
  final leaves = <FloraLeaf>[];
  final blooms = <FloraBloom>[];

  Offset stepFrom(_Turtle pose) {
    return Offset(
      pose.position.dx + math.cos(pose.heading) * step,
      pose.position.dy + math.sin(pose.heading) * step,
    );
  }

  for (var i = 0; i < word.length; i++) {
    switch (word[i]) {
      case 'F':
      case 'G':
        final next = stepFrom(turtle);
        segments.add(
          FloraSegment(
            start: turtle.position,
            end: next,
            width: turtle.width,
            depth: turtle.depth,
          ),
        );
        turtle.position = next;
      case 'f':
        turtle.position = stepFrom(turtle);
      case '+':
        turtle.heading -= turn;
      case '-':
        turtle.heading += turn;
      case '[':
        stack.add(turtle.copy());
        turtle.depth += 1;
        turtle.width = math.max(0.45, turtle.width * 0.68);
      case ']':
        if (stack.isNotEmpty) turtle = stack.removeLast();
      case 'L':
        leaves.add(
          FloraLeaf(
            at: turtle.position,
            heading: turtle.heading,
            size: leafSize * (turtle.depth == 0 ? 1.15 : 1),
          ),
        );
      case 'B':
        blooms.add(FloraBloom(at: turtle.position, size: bloomSize));
    }
  }

  return FloraMesh(segments: segments, leaves: leaves, blooms: blooms);
}

/// Scale and shift [mesh] so the plant sits on [root] with the given height.
FloraMesh fitFloraMesh(
  FloraMesh mesh, {
  required Offset root,
  required double height,
}) {
  if (mesh.isEmpty || height <= 0) return mesh;

  var minX = double.infinity;
  var maxX = -double.infinity;
  var minY = double.infinity;
  var maxY = -double.infinity;

  void include(Offset point) {
    minX = math.min(minX, point.dx);
    maxX = math.max(maxX, point.dx);
    minY = math.min(minY, point.dy);
    maxY = math.max(maxY, point.dy);
  }

  for (final segment in mesh.segments) {
    include(segment.start);
    include(segment.end);
  }
  for (final leaf in mesh.leaves) {
    include(leaf.at + Offset(leaf.size, leaf.size));
    include(leaf.at - Offset(leaf.size, leaf.size));
  }
  for (final bloom in mesh.blooms) {
    include(bloom.at + Offset(bloom.size, bloom.size));
    include(bloom.at - Offset(bloom.size, bloom.size));
  }

  final spanY = math.max(0.001, maxY - minY);
  final scale = height / spanY;
  final midX = (minX + maxX) / 2;

  Offset map(Offset point) {
    return Offset(
      root.dx + (point.dx - midX) * scale,
      root.dy + (point.dy - maxY) * scale,
    );
  }

  return FloraMesh(
    segments: [
      for (final segment in mesh.segments)
        FloraSegment(
          start: map(segment.start),
          end: map(segment.end),
          width: math.max(0.6, segment.width * scale),
          depth: segment.depth,
        ),
    ],
    leaves: [
      for (final leaf in mesh.leaves)
        FloraLeaf(
          at: map(leaf.at),
          heading: leaf.heading,
          size: math.max(1.1, leaf.size * scale),
        ),
    ],
    blooms: [
      for (final bloom in mesh.blooms)
        FloraBloom(at: map(bloom.at), size: math.max(1.2, bloom.size * scale)),
    ],
  );
}
