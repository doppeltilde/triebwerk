import 'dart:ui';

/// One drawn stem or branch.
class FloraSegment {
  const FloraSegment({
    required this.start,
    required this.end,
    required this.width,
    required this.depth,
  });

  final Offset start;
  final Offset end;
  final double width;
  final int depth;
}

/// A leaf or needle tuft at a turtle pose.
class FloraLeaf {
  const FloraLeaf({
    required this.at,
    required this.heading,
    required this.size,
  });

  final Offset at;
  final double heading;
  final double size;
}

/// A bloom at a turtle pose.
class FloraBloom {
  const FloraBloom({required this.at, required this.size});

  final Offset at;
  final double size;
}

/// Geometry grown from an L-system string.
class FloraMesh {
  const FloraMesh({
    required this.segments,
    required this.leaves,
    required this.blooms,
  });

  final List<FloraSegment> segments;
  final List<FloraLeaf> leaves;
  final List<FloraBloom> blooms;

  bool get isEmpty => segments.isEmpty && leaves.isEmpty && blooms.isEmpty;
}
