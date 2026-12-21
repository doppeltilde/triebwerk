import 'package:material_ui/material_ui.dart';
import 'package:triebwerk/triebwerk.dart';

class SheetScreen extends StatelessWidget {
  const SheetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final looks = SheetLook.lineup;
    return Scaffold(
      appBar: AppBar(title: const Text('NPC sheet')),
      body: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(16),
        children: [
          for (final look in looks)
            SizedBox(
              width: 280,
              child: Column(
                children: [
                  Text(
                    look.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: CustomPaint(
                      painter: _SheetPainter(look),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SheetPainter extends CustomPainter {
  const _SheetPainter(this.look);

  final SheetLook look;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFD9D9D9),
    );
    canvas.save();
    canvas.translate(size.width / 2, 12);
    canvas.scale(size.width / 520);
    canvas.translate(-240, 0);
    BodyStage(debugGuides: false, look: look).paint(canvas, centerX: 240);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SheetPainter oldDelegate) =>
      oldDelegate.look != look;
}
