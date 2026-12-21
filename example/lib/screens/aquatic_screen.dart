import 'package:material_ui/material_ui.dart';
import 'package:triebwerk/triebwerk.dart';

class AquaticScreen extends StatefulWidget {
  const AquaticScreen({super.key});

  @override
  State<AquaticScreen> createState() => _AquaticScreenState();
}

class _AquaticScreenState extends State<AquaticScreen> {
  var _seed = 7;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aquatic'),
        actions: [
          IconButton(
            tooltip: 'New seed',
            onPressed: () => setState(() => _seed += 1),
            icon: const Icon(Icons.casino_outlined),
          ),
        ],
      ),
      body: CustomPaint(
        painter: _AquaticPainter(seed: _seed),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _AquaticPainter extends CustomPainter {
  const _AquaticPainter({required this.seed});

  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFD7C49A),
    );
    paintAquatic(canvas, size, generateWaterBodies(seed));
  }

  @override
  bool shouldRepaint(covariant _AquaticPainter oldDelegate) {
    return oldDelegate.seed != seed;
  }
}
