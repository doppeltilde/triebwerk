import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'stage_palette.dart';

/// Standing figure used for the player and for NPCs.
class CharacterGlyphPainter extends CustomPainter {
  const CharacterGlyphPainter({
    required this.skinTone,
    required this.outfitTone,
    required this.facing,
    required this.moving,
    required this.elapsed,
    required this.nearby,
    this.showPulse = false,
  });

  final Color skinTone;
  final Color outfitTone;
  final double facing;
  final bool moving;
  final double elapsed;
  final bool nearby;
  final bool showPulse;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final bob = moving ? math.sin(elapsed * 16).abs() * 2 : 0.0;
    final body = center - Offset(0, bob);
    canvas.drawOval(
      Rect.fromCenter(
        center: center + const Offset(2, 5),
        width: 22,
        height: 10,
      ),
      Paint()..color = const Color(0x401A232C),
    );
    if (showPulse) {
      canvas.drawCircle(
        center,
        15 + math.sin(elapsed * 4) * 1.2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = nearby ? 3 : 2
          ..color = nearby ? StagePalette.accent : const Color(0x6628313A),
      );
    }
    canvas.drawCircle(
      body + const Offset(-7, 2),
      3,
      Paint()..color = outfitTone,
    );
    canvas.drawCircle(
      body + const Offset(7, 2),
      3,
      Paint()..color = outfitTone,
    );
    canvas.drawCircle(body, 11.5, Paint()..color = StagePalette.darkInk);
    canvas.drawCircle(body, 8.8, Paint()..color = outfitTone);
    final head = body + const Offset(0, -5.5);
    canvas.drawCircle(head, 6.4, Paint()..color = StagePalette.darkInk);
    canvas.drawCircle(head, 5, Paint()..color = skinTone);
    canvas.drawCircle(
      body + Offset(math.cos(facing) * 4.2, math.sin(facing) * 4.2),
      2.5,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(CharacterGlyphPainter oldDelegate) =>
      oldDelegate.skinTone != skinTone ||
      oldDelegate.outfitTone != outfitTone ||
      oldDelegate.facing != facing ||
      oldDelegate.moving != moving ||
      oldDelegate.elapsed != elapsed ||
      oldDelegate.nearby != nearby ||
      oldDelegate.showPulse != showPulse;
}

/// Labeled player marker for building interiors.
class PlayerMarker extends StatelessWidget {
  const PlayerMarker({
    super.key,
    required this.facing,
    required this.moving,
    required this.elapsed,
    required this.textScale,
  });

  final double facing;
  final bool moving;
  final double elapsed;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'You',
      child: SizedBox(
        width: 56,
        height: 68,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(
              size: const Size(34, 34),
              painter: CharacterGlyphPainter(
                skinTone: const Color(0xFFFFD1AF),
                outfitTone: StagePalette.coral,
                facing: facing,
                moving: moving,
                elapsed: elapsed,
                nearby: false,
                showPulse: true,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              'You',
              style: TextStyle(
                fontFamily: 'lexend',
                fontSize: 10 * textScale,
                fontWeight: FontWeight.w600,
                color: StagePalette.darkInk,
                shadows: const [
                  Shadow(color: StagePalette.cream, blurRadius: 3),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Town-map pawn drawn in scene coordinates.
void paintTownPlayer(
  Canvas canvas, {
  required Offset position,
  required double facing,
  required bool moving,
  required double elapsed,
}) {
  final bob = moving ? math.sin(elapsed * 16).abs() * 3.5 : 0.0;
  canvas.drawOval(
    Rect.fromCenter(
      center: position + const Offset(2, 6),
      width: 22,
      height: 12,
    ),
    Paint()..color = const Color(0x401A232C),
  );
  canvas.drawCircle(
    position,
    15 + math.sin(elapsed * 4) * 1.5,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0x6628313A),
  );
  final bodyCenter = position + Offset(0, -bob);
  canvas.drawCircle(bodyCenter, 11.5, Paint()..color = StagePalette.darkInk);
  canvas.drawCircle(bodyCenter, 8.8, Paint()..color = StagePalette.coral);
  final face =
      bodyCenter + Offset(math.cos(facing) * 4.2, math.sin(facing) * 4.2);
  canvas.drawCircle(face, 2.5, Paint()..color = Colors.white);
}
