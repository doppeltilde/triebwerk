import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Runtime state for a cat or dog walking a short route.
class PetActorData {
  PetActorData({
    required this.position,
    required this.route,
    required this.dog,
    this.wait = 0,
  });

  Offset position;
  final List<Offset> route;
  final bool dog;
  double facing = 0;
  bool moving = false;
  int routeIndex = 0;
  double wait;
}

/// Simple top-down cat or dog.
class PetPainter extends CustomPainter {
  const PetPainter({
    required this.dog,
    required this.facing,
    required this.moving,
    required this.elapsed,
  });

  final bool dog;
  final double facing;
  final bool moving;
  final double elapsed;

  @override
  void paint(Canvas canvas, Size size) {
    final at = Offset(size.width / 2, size.height / 2);
    final bob = moving ? math.sin(elapsed * 14).abs() * 1.1 : 0.0;
    canvas.save();
    canvas.translate(at.dx, at.dy - bob);
    canvas.rotate(facing);
    final body = dog ? const Color(0xFFC48A4A) : const Color(0xFF6B655D);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(1, 2), width: 14, height: 7),
      Paint()..color = const Color(0x331A232C),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 13, height: 7),
      Paint()..color = body,
    );
    canvas.drawCircle(const Offset(6, -1), 3.4, Paint()..color = body);
    if (dog) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(5, -4), width: 3, height: 4),
        Paint()..color = body,
      );
      canvas.drawLine(
        const Offset(-6, 0),
        Offset(-10, moving ? -4 : -3),
        Paint()
          ..color = body
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
      );
    } else {
      final ear = Path()
        ..moveTo(4, -3)
        ..lineTo(5.5, -7)
        ..lineTo(7.5, -3)
        ..close();
      canvas.drawPath(ear, Paint()..color = body);
      canvas.drawLine(
        const Offset(-6, 1),
        Offset(-11, moving ? 1 : 3),
        Paint()
          ..color = body
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PetPainter oldDelegate) {
    return oldDelegate.dog != dog ||
        oldDelegate.facing != facing ||
        oldDelegate.moving != moving ||
        oldDelegate.elapsed != elapsed;
  }
}

String petRemark(bool dog) => dog ? 'Woof.' : 'Meow.';

String petSpeaker(bool dog) => dog ? 'Dog' : 'Cat';
