import 'package:material_ui/material_ui.dart';
import 'package:triebwerk/triebwerk.dart';

class AquaticScreen extends StatefulWidget {
  const AquaticScreen({super.key});

  @override
  State<AquaticScreen> createState() => _AquaticScreenState();
}

class _AquaticScreenState extends State<AquaticScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock;
  var _seed = 7;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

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
      body: AnimatedBuilder(
        animation: _clock,
        builder: (context, _) {
          return CustomPaint(
            painter: _AquaticPainter(seed: _seed, seconds: _clock.value * 8),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _AquaticPainter extends CustomPainter {
  const _AquaticPainter({required this.seed, required this.seconds});

  final int seed;
  final double seconds;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFD7C49A),
    );
    paintAquatic(canvas, size, generateWaterBodies(seed), seconds: seconds);
  }

  @override
  bool shouldRepaint(covariant _AquaticPainter oldDelegate) {
    return oldDelegate.seed != seed || oldDelegate.seconds != seconds;
  }
}
