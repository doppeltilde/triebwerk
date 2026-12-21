import 'package:material_ui/material_ui.dart';
import 'package:triebwerk/triebwerk.dart';

class FloraScreen extends StatelessWidget {
  const FloraScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Flora')),
      body: CustomPaint(
        painter: const _FloraPainter(),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _FloraPainter extends CustomPainter {
  const _FloraPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFE7F0D8),
    );
    final kinds = FloraKind.values;
    final columns = 4;
    final rows = (kinds.length / columns).ceil();
    final cellW = size.width / columns;
    final cellH = size.height / rows;
    for (var i = 0; i < kinds.length; i++) {
      final column = i % columns;
      final row = i ~/ columns;
      final root = Offset(
        column * cellW + cellW / 2,
        row * cellH + cellH * 0.78,
      );
      paintFlora(
        canvas,
        root,
        kind: kinds[i],
        seed: 11 + i * 7,
        height: cellH * 0.52,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
