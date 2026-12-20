import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:triebwerk/triebwerk.dart';

class WalkScreen extends StatefulWidget {
  const WalkScreen({super.key});

  @override
  State<WalkScreen> createState() => _WalkScreenState();
}

class _WalkScreenState extends State<WalkScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  WalkNav? _nav;
  final _trip = WalkTrip();
  Size _size = Size.zero;
  double _elapsed = 0;
  Duration _last = Duration.zero;

  static const _walls = <Rect>[
    Rect.fromLTWH(180, 80, 28, 260),
    Rect.fromLTWH(180, 400, 28, 160),
    Rect.fromLTWH(420, 0, 28, 220),
    Rect.fromLTWH(420, 300, 28, 280),
    Rect.fromLTWH(620, 140, 180, 28),
  ];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  bool _walkable(Offset point) {
    if (point.dx < 16 ||
        point.dy < 16 ||
        point.dx > _size.width - 16 ||
        point.dy > _size.height - 16) {
      return false;
    }
    for (final wall in _walls) {
      if (wall.inflate(10).contains(point)) return false;
    }
    return true;
  }

  Future<void> _ensureNav(Size size) async {
    if (_nav != null && _size == size) return;
    _size = size;
    final nav = WalkNav(size: size, walkable: _walkable);
    await nav.warmUp();
    if (!mounted) return;
    setState(() {
      _nav = nav;
      _trip.reset(const Offset(64, 64));
    });
  }

  void _tick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 0.016
        : (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    _elapsed = elapsed.inMilliseconds / 1000;
    _trip.tick(dt, 140);
    if (mounted) setState(() {});
  }

  void _go(Offset target) {
    final nav = _nav;
    if (nav == null) return;
    final path = nav.findPath(_trip.position, target);
    _trip.follow(path);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Walk and actors')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          if (_nav == null || _size != size) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _ensureNav(size);
            });
          }
          return GestureDetector(
            onTapDown: (details) => _go(details.localPosition),
            child: CustomPaint(
              size: size,
              painter: _RoomPainter(walls: _walls),
              child: Stack(
                children: [
                  if (_trip.hasPath)
                    CustomPaint(
                      size: size,
                      painter: WalkPathPainter(
                        points: _trip.remaining,
                        elapsed: _elapsed,
                      ),
                    ),
                  Positioned(
                    left: _trip.position.dx - 28,
                    top: _trip.position.dy - 40,
                    child: PlayerMarker(
                      facing: _trip.facing,
                      moving: _trip.moving,
                      elapsed: _elapsed,
                      textScale: 1,
                    ),
                  ),
                  const Positioned(
                    left: 16,
                    bottom: 16,
                    child: Text('Tap the floor to walk around the walls.'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RoomPainter extends CustomPainter {
  const _RoomPainter({required this.walls});

  final List<Rect> walls;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFF4EFE4),
    );
    final wallPaint = Paint()..color = const Color(0xFF5C5346);
    for (final wall in walls) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(wall, const Radius.circular(4)),
        wallPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RoomPainter oldDelegate) =>
      oldDelegate.walls != walls;
}
