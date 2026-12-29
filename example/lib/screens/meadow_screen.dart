import 'package:material_ui/material_ui.dart';
import 'package:triebwerk/triebwerk.dart';

class MeadowScreen extends StatefulWidget {
  const MeadowScreen({super.key});

  @override
  State<MeadowScreen> createState() => _MeadowScreenState();
}

class _MeadowScreenState extends State<MeadowScreen>
    with SingleTickerProviderStateMixin {
  var _seed = 7;
  late final AnimationController _clock;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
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
        title: const Text('Meadow'),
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
            painter: _MeadowPainter(
              seed: _seed,
              time: _clock.value * 8,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _MeadowPainter extends CustomPainter {
  const _MeadowPainter({required this.seed, required this.time});

  final int seed;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    paintMeadow(canvas, size, generateMeadow(seed), time: time);
  }

  @override
  bool shouldRepaint(covariant _MeadowPainter oldDelegate) {
    return oldDelegate.seed != seed || oldDelegate.time != time;
  }
}
