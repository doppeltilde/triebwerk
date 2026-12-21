import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:triebwerk_flora/triebwerk_flora.dart';

import 'coast_mask.dart';
import 'map_lab_data.dart';
import 'terrain_chart.dart';
import 'terrain_scene.dart';
import 'world_era.dart';

class WorldMapPainter extends CustomPainter {
  const WorldMapPainter({
    required this.world,
    this.seconds = 0,
    this.minute = 12 * 60,
    this.season = 'Summer',
    this.weather = 'Clear',
    this.hereId,
    this.zoom = 1,
    this.era = WorldEra.modern,
  });

  final MapWorld world;
  final double seconds;
  final int minute;
  final String season;
  final String weather;
  final int? hereId;
  final double zoom;
  final WorldEra era;

  @override
  void paint(Canvas canvas, Size size) {
    if (world.style == MapStyle.terrain) {
      paintTerrainScene(
        canvas,
        size,
        world: world,
        seconds: seconds,
        minute: minute,
        season: season,
        weather: weather,
        hereId: hereId,
        zoom: zoom,
        era: era,
      );
      return;
    }
    switch (world.style) {
      case MapStyle.inkAtlas:
        _paintInk(canvas, size);
      case MapStyle.neonDistrict:
        _paintNeon(canvas, size);
      case MapStyle.tideIslands:
        _paintTide(canvas, size);
      case MapStyle.orbitalDeck:
        _paintOrbital(canvas, size);
      case MapStyle.terrain:
        _paintTerrain(canvas, size);
    }
    _paintRoutes(canvas, size);
    if (world.style == MapStyle.terrain) {
      _paintDayNight(canvas, size);
      _paintTraffic(canvas, size);
    }
  }

  void _paintDayNight(Canvas canvas, Size size) {
    final hour = minute / 60;
    final rect = Offset.zero & size;
    Color? wash;
    var stars = false;
    if (hour < 6 || hour >= 18) {
      wash = const Color(0x99101828);
      stars = true;
    } else if (hour < 7) {
      final t = ((hour - 6) / 1).clamp(0.0, 1.0);
      wash = Color.lerp(const Color(0x88101828), const Color(0x33E8A060), t);
    } else if (hour >= 17) {
      final t = ((hour - 17) / 1).clamp(0.0, 1.0);
      wash = Color.lerp(const Color(0x33D4783A), const Color(0x99101828), t);
    }
    if (wash != null) {
      canvas.drawRect(rect, Paint()..color = wash);
    }
    if (!stars) return;
    final star = Paint()..color = const Color(0xCCF4F1E8);
    final random = math.Random(world.terrainSeed ?? 3);
    for (var i = 0; i < 70; i++) {
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height * 0.42,
        ),
        random.nextDouble() * 1.1 + 0.3,
        star,
      );
    }
  }

  void _paintTraffic(Canvas canvas, Size size) {
    final chart = generateTerrainChart(world);
    var lane = 0;
    final rails = [
      for (final railway in chart.railways)
        [
          for (final point in railway.points)
            Offset(point.dx * size.width, point.dy * size.height),
        ],
    ];
    for (final highway in chart.highways) {
      final points = [
        for (final point in highway.points)
          Offset(point.dx * size.width, point.dy * size.height),
      ];
      _vehiclesAlong(canvas, points, lane, scale: 1, rails: rails);
      lane++;
    }
    for (final points in rails) {
      _trainAlong(canvas, points);
    }
  }

  void _vehiclesAlong(
    Canvas canvas,
    List<Offset> points,
    int lane, {
    required double scale,
    List<List<Offset>> rails = const [],
  }) {
    if (points.length < 2) return;
    const colors = [
      Color(0xFFE25B4C),
      Color(0xFFF0C84A),
      Color(0xFF3CB8C8),
      Color(0xFFF7F7F4),
      Color(0xFF6C8EBF),
    ];
    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i];
      final b = points[i + 1];
      final delta = b - a;
      final length = delta.distance;
      if (length < 24) continue;
      final dir = delta / length;
      final random = math.Random(
        Object.hash(lane, i, a.dx.round(), a.dy.round()),
      );
      final hour = minute / 60;
      final density = hour >= 7 && hour < 9.5
          ? 1.0
          : hour >= 16.5 && hour < 18.5
          ? 1.0
          : hour >= 9.5 && hour < 16.5
          ? 0.55
          : hour >= 6 && hour < 7
          ? 0.45
          : 0.1;
      if (random.nextDouble() < 0.16) continue;
      final count = math.max(0, ((random.nextInt(4)) * density).round());
      for (var n = 0; n < count; n++) {
        final forward = random.nextBool();
        final kind = random.nextDouble();
        final laneShift = 3.2 + random.nextDouble() * 1.8;
        final side =
            Offset(-dir.dy, dir.dx) *
            (forward ? laneShift : -laneShift) *
            scale;
        final pace = kind < 0.22
            ? 16.0 + random.nextDouble() * 10
            : kind < 0.48
            ? 32.0 + random.nextDouble() * 16
            : 22.0 + random.nextDouble() * 18;
        final travel =
            (seconds * pace +
                random.nextDouble() * length +
                n * length / math.max(count, 1)) %
            length;
        var along = forward ? travel : length - travel;
        along = _holdForTrain(a, b, along, forward, rails);
        final at = a + dir * along + side;
        canvas.save();
        canvas.translate(at.dx, at.dy);
        canvas.rotate(forward ? dir.direction : dir.direction + math.pi);
        canvas.scale(scale);
        _drawRoadVehicle(
          canvas,
          color: colors[random.nextInt(colors.length)],
          motorbike: kind >= 0.22 && kind < 0.48,
          truck: kind < 0.22,
          emergency: kind >= 0.88,
        );
        canvas.restore();
      }
    }
  }

  void _drawRoadVehicle(
    Canvas canvas, {
    required Color color,
    required bool motorbike,
    required bool truck,
    bool emergency = false,
  }) {
    final night = minute < 6 * 60 || minute >= 18 * 60;
    if (emergency) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 14, height: 8),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFFF7F7F5),
      );
      final flash = (seconds * 8).floor().isEven;
      canvas.drawCircle(
        const Offset(1.4, -1.6),
        1.2,
        Paint()
          ..color = flash ? const Color(0xFFFF3B3B) : const Color(0xFF3B7BFF),
      );
      canvas.drawCircle(
        const Offset(1.4, 1.6),
        1.2,
        Paint()
          ..color = flash ? const Color(0xFF3B7BFF) : const Color(0xFFFF3B3B),
      );
      return;
    }
    if (motorbike) {
      canvas.drawCircle(const Offset(-3.2, 0), 1.7, Paint()..color = color);
      canvas.drawCircle(const Offset(3.4, 0), 1.7, Paint()..color = color);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 8, height: 3.2),
          const Radius.circular(1.4),
        ),
        Paint()..color = color,
      );
      canvas.drawCircle(
        const Offset(0.4, 0),
        1.5,
        Paint()..color = const Color(0xFF2C313A),
      );
      if (night) {
        canvas.drawCircle(
          const Offset(4.4, 0),
          1.2,
          Paint()..color = const Color(0xFFFFF4C8),
        );
      }
      return;
    }
    if (truck) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(-2.2, 0), width: 14, height: 8),
          const Radius.circular(1.4),
        ),
        Paint()..color = color,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(6.4, 0), width: 6, height: 7),
          const Radius.circular(1.4),
        ),
        Paint()..color = Color.lerp(color, const Color(0xFF2C313A), 0.25)!,
      );
      if (night) {
        canvas.drawCircle(
          const Offset(9, -2),
          1.2,
          Paint()..color = const Color(0xFFFFF4C8),
        );
        canvas.drawCircle(
          const Offset(9, 2),
          1.2,
          Paint()..color = const Color(0xFFFFF4C8),
        );
      }
      return;
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 14, height: 8),
        const Radius.circular(2),
      ),
      Paint()..color = color,
    );
    if (night) {
      canvas.drawCircle(
        const Offset(6, -2),
        1.3,
        Paint()..color = const Color(0xFFFFF4C8),
      );
      canvas.drawCircle(
        const Offset(6, 2),
        1.3,
        Paint()..color = const Color(0xFFFFF4C8),
      );
      canvas.drawCircle(
        const Offset(-6, -2),
        1.1,
        Paint()..color = const Color(0xFFE23B32),
      );
      canvas.drawCircle(
        const Offset(-6, 2),
        1.1,
        Paint()..color = const Color(0xFFE23B32),
      );
    }
  }

  double _holdForTrain(
    Offset a,
    Offset b,
    double along,
    bool forward,
    List<List<Offset>> rails,
  ) {
    final delta = b - a;
    final length = delta.distance;
    if (length < 1 || rails.isEmpty) return along;
    var held = along;
    for (final rail in rails) {
      final train = _trainWindow(rail);
      if (train == null) continue;
      for (var i = 0; i < rail.length - 1; i++) {
        final hit = _segmentHit(a, b, rail[i], rail[i + 1]);
        if (hit == null) continue;
        if (!_trainNear(rail, train, hit)) continue;
        final cross = (hit - a).distance;
        const stop = 16.0;
        if (forward && held >= cross - stop && along < cross + 8) {
          held = math.min(held, math.max(0, cross - stop));
        }
        if (!forward && held <= cross + stop && along > cross - 8) {
          held = math.max(held, math.min(length, cross + stop));
        }
      }
    }
    return held;
  }

  ({double head, bool forward, double length})? _trainWindow(
    List<Offset> points,
  ) {
    final length = _polylineLength(points);
    if (length < 40) return null;
    const speed = 46.0;
    final cycle = length * 2;
    final travel = (seconds * speed) % cycle;
    final forward = travel <= length;
    final head = forward ? travel : cycle - travel;
    return (head: head, forward: forward, length: length);
  }

  bool _trainNear(
    List<Offset> rail,
    ({double head, bool forward, double length}) train,
    Offset hit,
  ) {
    final along = _distanceOn(rail, hit);
    if (along == null) return false;
    const consist = 70.0;
    const approach = 48.0;
    final tail = train.forward ? train.head - consist : train.head + consist;
    final lo = math.min(train.head, tail) - approach;
    final hi = math.max(train.head, tail) + approach;
    return along >= lo && along <= hi;
  }

  double? _distanceOn(List<Offset> points, Offset hit) {
    var walked = 0.0;
    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i];
      final b = points[i + 1];
      final span = (b - a).distance;
      if (span <= 0) continue;
      final t =
          (((hit - a).dx * (b - a).dx + (hit - a).dy * (b - a).dy) /
                  (span * span))
              .clamp(0.0, 1.0);
      final at = a + (b - a) * t;
      if ((at - hit).distance < 2) return walked + span * t;
      walked += span;
    }
    return null;
  }

  Offset? _segmentHit(Offset a, Offset b, Offset c, Offset d) {
    final r = b - a;
    final s = d - c;
    final denom = r.dx * s.dy - r.dy * s.dx;
    if (denom.abs() < 0.0001) return null;
    final q = c - a;
    final t = (q.dx * s.dy - q.dy * s.dx) / denom;
    final u = (q.dx * r.dy - q.dy * r.dx) / denom;
    if (t < 0 || t > 1 || u < 0 || u > 1) return null;
    return a + r * t;
  }

  void _trainAlong(Canvas canvas, List<Offset> points) {
    final length = _polylineLength(points);
    if (length < 40) return;
    const speed = 46.0;
    const cars = 4;
    const carLength = 16.0;
    final cycle = length * 2;
    final travel = (seconds * speed) % cycle;
    final forward = travel <= length;
    final head = forward ? travel : cycle - travel;
    for (var i = 0; i < cars; i++) {
      final along = (head - i * (carLength + 2)).clamp(0.0, length);
      final sample = _samplePolyline(points, along);
      if (sample == null) continue;
      canvas.save();
      canvas.translate(sample.$1.dx, sample.$1.dy);
      canvas.rotate(
        forward ? sample.$2.direction : sample.$2.direction + math.pi,
      );
      final body = i == 0 ? const Color(0xFF3C6E8F) : const Color(0xFFE8EEF2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: carLength,
            height: i == 0 ? 8 : 7,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = body,
      );
      if (i == 0 && (minute < 6 * 60 || minute >= 18 * 60)) {
        canvas.drawCircle(
          const Offset(7, 0),
          1.6,
          Paint()..color = const Color(0xFFFFF4C8),
        );
      }
      canvas.restore();
    }
  }

  double _polylineLength(List<Offset> points) {
    var length = 0.0;
    for (var i = 0; i < points.length - 1; i++) {
      length += (points[i + 1] - points[i]).distance;
    }
    return length;
  }

  (Offset, Offset)? _samplePolyline(List<Offset> points, double distance) {
    var left = distance;
    for (var i = 0; i < points.length - 1; i++) {
      final delta = points[i + 1] - points[i];
      final span = delta.distance;
      if (span <= 0) continue;
      if (left <= span || i == points.length - 2) {
        final dir = delta / span;
        return (points[i] + dir * left.clamp(0.0, span), dir);
      }
      left -= span;
    }
    return null;
  }

  void _paintInk(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF0D7A8), Color(0xFFD2AE78), Color(0xFFC49A62)],
        ).createShader(rect),
    );

    final speckle = Paint()..color = const Color(0x226B4A2A);
    final random = math.Random(4);
    for (var i = 0; i < 700; i++) {
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
        random.nextDouble() * 1.15,
        speckle,
      );
    }

    final sea = _smoothClosed(size, const [
      Offset(-0.02, 0.08),
      Offset(0.28, 0.04),
      Offset(0.36, 0.22),
      Offset(0.22, 0.40),
      Offset(0.38, 0.58),
      Offset(0.30, 0.78),
      Offset(0.18, 1.02),
      Offset(-0.04, 1.02),
    ]);
    canvas.drawPath(sea, Paint()..color = const Color(0xFF7E9C98));
    canvas.drawPath(
      sea,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF5E7C78),
    );

    final shore = Paint()
      ..color = const Color(0x55F6E7C8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8;
    canvas.drawPath(sea, shore);

    _label(
      canvas,
      'THE SALT MERE',
      Offset(size.width * 0.14, size.height * 0.48),
      const TextStyle(
        fontFamily: 'HammersmithOne',
        fontSize: 13,
        letterSpacing: 1.4,
        color: Color(0xFF234240),
      ),
    );

    final pine = world.locationById(4);
    final cave = world.locationById(5);
    final treeRandom = math.Random(9);
    const pineColors = FloraColors(
      bark: Color(0xFF5A4030),
      leaf: Color(0xFF3E5A38),
      leafDark: Color(0xFF2F4A32),
      bloom: Color(0xFF6A7A48),
    );
    for (var i = 0; i < 36; i++) {
      final center = Offset(
        (pine.dx + (treeRandom.nextDouble() - 0.5) * 0.14) * size.width,
        (pine.dy + (treeRandom.nextDouble() - 0.5) * 0.12) * size.height,
      );
      final height = 10 + treeRandom.nextDouble() * 10;
      paintFlora(
        canvas,
        center,
        kind: FloraKind.pine,
        seed: 9 + i * 17,
        height: height,
        colors: pineColors,
        shadow: false,
      );
    }

    final ridge = Paint()
      ..color = const Color(0xFF6B4A2A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 5; i++) {
      final tip = Offset(
        (cave.dx - 0.06 + i * 0.025) * size.width,
        (cave.dy + 0.06) * size.height,
      );
      canvas.drawPath(
        Path()
          ..moveTo(tip.dx - 8, tip.dy + 10)
          ..lineTo(tip.dx, tip.dy)
          ..lineTo(tip.dx + 8, tip.dy + 10),
        ridge,
      );
    }

    final frame = Rect.fromLTWH(16, 16, size.width - 32, size.height - 32);
    final framePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = const Color(0xFF6B4A2A);
    canvas.drawRect(frame, framePaint);
    canvas.drawRect(frame.deflate(5), framePaint..strokeWidth = 0.6);

    final compass = Offset(size.width - 72, size.height * 0.16);
    canvas.drawCircle(
      compass,
      22,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF6B4A2A),
    );
    canvas.drawLine(
      compass + const Offset(0, -16),
      compass + const Offset(0, 16),
      ridge,
    );
    canvas.drawLine(
      compass + const Offset(-16, 0),
      compass + const Offset(16, 0),
      ridge,
    );
    _label(
      canvas,
      'N',
      compass + const Offset(0, -28),
      const TextStyle(
        fontFamily: 'HammersmithOne',
        fontSize: 12,
        color: Color(0xFF6B4A2A),
      ),
    );

    _vignette(canvas, size, const Color(0x553A2A1A));
  }

  void _paintNeon(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = const Color(0xFF070B14));

    final grid = Paint()..color = const Color(0x143EE0FF);
    const step = 46.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final river = Path()
      ..moveTo(size.width * 0.02, size.height * 0.92)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.70,
        size.width * 0.36,
        size.height * 0.48,
      )
      ..quadraticBezierTo(
        size.width * 0.46,
        size.height * 0.22,
        size.width * 0.96,
        size.height * 0.08,
      );
    canvas.drawPath(
      river,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 28
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x3328C8E8)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawPath(
      river,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF145868),
    );

    const blocks = <Rect>[
      Rect.fromLTWH(0.08, 0.14, 0.16, 0.10),
      Rect.fromLTWH(0.58, 0.22, 0.14, 0.08),
      Rect.fromLTWH(0.08, 0.40, 0.10, 0.12),
      Rect.fromLTWH(0.56, 0.62, 0.18, 0.10),
      Rect.fromLTWH(0.62, 0.78, 0.22, 0.08),
      Rect.fromLTWH(0.36, 0.16, 0.12, 0.07),
    ];
    final blockFill = Paint()..color = const Color(0xFF101826);
    final blockStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFF1E3A4C);
    for (final block in blocks) {
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          block.left * size.width,
          block.top * size.height,
          block.width * size.width,
          block.height * size.height,
        ),
        const Radius.circular(6),
      );
      canvas.drawRRect(r, blockFill);
      canvas.drawRRect(r, blockStroke);
    }

    _cornerMarks(canvas, size, const Color(0xFF3EE0FF));
    _label(
      canvas,
      'RAIN DISTRICT',
      Offset(size.width * 0.5, size.height * 0.08),
      const TextStyle(
        fontFamily: 'spacemono',
        fontSize: 12,
        letterSpacing: 3,
        color: Color(0xFF3EE0FF),
      ),
    );
  }

  void _paintTide(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8ED0C8), Color(0xFF1E7A92), Color(0xFF0C3E56)],
        ).createShader(rect),
    );

    final wave = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0x33F7F1E4);
    for (var row = 0; row < 14; row++) {
      final path = Path();
      final y = size.height * (0.08 + row * 0.065);
      path.moveTo(0, y);
      for (double x = 0; x <= size.width; x += 16) {
        final dy = math.sin((x / 28) + row) * 4;
        path.lineTo(x, y + dy);
      }
      canvas.drawPath(path, wave);
    }

    final sand = Paint()..color = const Color(0xFFE7D3A4);
    final sandEdge = Paint()
      ..color = const Color(0xFFF7F1E4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    const islandFlora = FloraColors(
      bark: Color(0xFF6A4A30),
      leaf: Color(0xFF7EA36A),
      leafDark: Color(0xFF4E7A48),
      bloom: Color(0xFFD4C070),
    );
    for (final location in world.locations) {
      final center = _at(size, location.dx, location.dy);
      final radius = location.locked ? 46.0 : 58.0;
      final island = _blob(center, radius, location.id);
      canvas.drawPath(island, sand);
      canvas.drawPath(island, sandEdge);
      paintFlora(
        canvas,
        center.translate(0, 8),
        kind: FloraKind.palm,
        seed: location.id * 17,
        height: radius * 0.42,
        colors: islandFlora,
        shadow: false,
      );
    }

    for (final rock in const [Offset(0.62, 0.68), Offset(0.40, 0.16)]) {
      final center = _at(size, rock.dx, rock.dy);
      canvas.drawPath(
        _blob(center, 18, 3),
        Paint()..color = const Color(0xFFD7C095),
      );
    }

    _label(
      canvas,
      'LOW ISLES',
      Offset(size.width * 0.5, size.height * 0.10),
      const TextStyle(
        fontFamily: 'Fredoka',
        fontSize: 18,
        color: Color(0xFFF7F1E4),
      ),
    );
  }

  void _paintOrbital(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF05060A),
    );

    final star = Paint()..color = const Color(0xFFD9D2C5);
    final random = math.Random(2);
    for (var i = 0; i < 80; i++) {
      star.color = const Color(
        0xFFD9D2C5,
      ).withValues(alpha: 0.25 + random.nextDouble() * 0.55);
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
        random.nextDouble() * 1.3,
        star,
      );
    }

    final center = Offset(size.width / 2, size.height / 2);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x338EA58A);
    for (final scale in [0.16, 0.28, 0.40]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: size.shortestSide * scale * 2.15,
          height: size.shortestSide * scale * 2.15,
        ),
        ring,
      );
    }

    final spoke = Paint()
      ..color = const Color(0x228EA58A)
      ..strokeWidth = 1;
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi / 6;
      final end =
          center +
          Offset(math.cos(angle), math.sin(angle)) * size.shortestSide * 0.46;
      canvas.drawLine(center, end, spoke);
    }

    final plate = Paint()..color = const Color(0xFF171B22);
    final plateEdge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFFE2B657);
    for (final location in world.locations) {
      final at = _at(size, location.dx, location.dy);
      final deck = RRect.fromRectAndRadius(
        Rect.fromCenter(center: at, width: 74, height: 46),
        const Radius.circular(8),
      );
      canvas.drawRRect(deck, plate);
      canvas.drawRRect(
        deck,
        plateEdge
          ..color = location.locked
              ? const Color(0xFF5C564C)
              : const Color(0x66E2B657),
      );
    }

    canvas.drawCircle(
      _at(size, 0.50, 0.50),
      18,
      Paint()..color = const Color(0xFF2A2418),
    );

    _cornerMarks(canvas, size, const Color(0xFFE2B657));
    _label(
      canvas,
      'HALCYON  /  DECK',
      Offset(size.width * 0.5, 36),
      const TextStyle(
        fontFamily: 'VT323',
        fontSize: 22,
        letterSpacing: 2,
        color: Color(0xFFE2B657),
      ),
    );
  }

  void _paintTerrain(Canvas canvas, Size size) {
    final seed = world.terrainSeed ?? 0;
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = const Color(0xFFD5E4C2));

    final sea = coastPath(size, seed);
    canvas.drawPath(sea, Paint()..color = const Color(0xFF8FCBE0));
    canvas.drawPath(
      sea,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..color = const Color(0xFFF4E6C8),
    );

    final chart = generateTerrainChart(world);
    _paintChartRoads(canvas, size, chart);

    for (final location in world.locations) {
      _paintTerrainPatch(canvas, size, location, seed);
    }
    for (final mark in chart.curiosities) {
      _paintCuriosity(canvas, size, mark);
    }

    _label(
      canvas,
      world.title.toUpperCase(),
      Offset(size.width * 0.5, size.height * 0.08),
      const TextStyle(
        fontFamily: 'lexend',
        fontSize: 15,
        letterSpacing: 1.4,
        color: Color(0xFF1C1C1C),
      ),
    );
  }

  void _paintTerrainPatch(
    Canvas canvas,
    Size size,
    MapLocation location,
    int seed,
  ) {
    final center = _at(size, location.dx, location.dy);
    final kind = location.background ?? 'plains';
    final random = math.Random(seed + location.id * 31);

    switch (kind) {
      case 'forest':
        const forestColors = FloraColors(
          bark: Color(0xFF5A4030),
          leaf: Color(0xFF5E9A58),
          leafDark: Color(0xFF3E6A40),
          bloom: Color(0xFF8AAA62),
        );
        for (var i = 0; i < 14; i++) {
          final at =
              center +
              Offset(
                (random.nextDouble() - 0.5) * 90,
                (random.nextDouble() - 0.5) * 70,
              );
          final height = 12 + random.nextDouble() * 14;
          paintFlora(
            canvas,
            at,
            kind: FloraKind.pine,
            seed: seed + location.id * 31 + i,
            height: height,
            colors: forestColors,
            shadow: false,
          );
        }
      case 'mountain':
        final paint = Paint()
          ..color = const Color(0xFF5C5348)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 4; i++) {
          final tip = center + Offset(-24 + i * 16.0, 8);
          canvas.drawPath(
            Path()
              ..moveTo(tip.dx - 12, tip.dy + 16)
              ..lineTo(tip.dx, tip.dy - 8)
              ..lineTo(tip.dx + 12, tip.dy + 16),
            paint,
          );
        }
      case 'city' || 'town' || 'village' || 'ruins':
        final roofs = kind == 'village'
            ? 3
            : kind == 'ruins'
            ? 4
            : 6;
        final fill = Paint()
          ..color = kind == 'ruins'
              ? const Color(0xFFB0A89C)
              : const Color(0xFFF0A07A);
        for (var i = 0; i < roofs; i++) {
          final at =
              center +
              Offset(
                (random.nextDouble() - 0.5) * 50,
                (random.nextDouble() - 0.5) * 36,
              );
          canvas.drawRect(
            Rect.fromCenter(
              center: at,
              width: 10 + random.nextDouble() * 8,
              height: 7,
            ),
            fill,
          );
        }
      case 'lake':
        canvas.drawPath(
          _blob(center, 36, location.id),
          Paint()..color = const Color(0xFF8FCBE0),
        );
      case 'beach':
        canvas.drawPath(
          _blob(center, 42, location.id),
          Paint()..color = const Color(0xFFF2E2C4),
        );
      case 'swamp':
        canvas.drawPath(
          _blob(center, 40, location.id),
          Paint()..color = const Color(0xFF5E6E48),
        );
      case 'desert':
        canvas.drawPath(
          _blob(center, 48, location.id),
          Paint()..color = const Color(0xFFE0C48A),
        );
      case 'hills':
        final paint = Paint()..color = const Color(0xFF8AAA62);
        for (var i = 0; i < 3; i++) {
          canvas.drawOval(
            Rect.fromCenter(
              center: center + Offset(-16 + i * 16.0, 4),
              width: 36,
              height: 16,
            ),
            paint,
          );
        }
      default:
        canvas.drawPath(
          _blob(center, 34, location.id),
          Paint()..color = const Color(0x668AAA62),
        );
    }
  }

  void _paintChartRoads(Canvas canvas, Size size, TerrainChart chart) {
    final asphalt = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF3C4250);
    final lane = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFF4F1E8);
    for (final highway in chart.highways) {
      final path = _spanPath(size, highway);
      canvas.drawPath(path, asphalt);
      _dash(canvas, path, lane, dash: 10, gap: 7);
    }

    final rail = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF2C2824);
    final tie = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF5C4632);
    for (final line in chart.railways) {
      final path = _spanPath(size, line);
      for (final metric in path.computeMetrics()) {
        for (var distance = 0.0; distance < metric.length; distance += 9) {
          final tangent = metric.getTangentForOffset(distance);
          if (tangent == null) continue;
          final normal = tangent.vector;
          final length = normal.distance;
          if (length == 0) continue;
          final unit = Offset(-normal.dy / length, normal.dx / length) * 5;
          canvas.drawLine(
            tangent.position - unit,
            tangent.position + unit,
            tie,
          );
        }
      }
      canvas.drawPath(path, rail);
    }
  }

  Path _spanPath(Size size, ChartSpan span) {
    final points = [
      for (final point in span.points) _at(size, point.dx, point.dy),
    ];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    return path;
  }

  void _paintCuriosity(Canvas canvas, Size size, ChartMark mark) {
    final at = _at(size, mark.dx, mark.dy);
    final ink = Paint()
      ..color = const Color(0xFF243024)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = const Color(0xFFC4483A);
    switch (mark.kind) {
      case 'circus':
        canvas.drawPath(
          Path()
            ..moveTo(at.dx, at.dy - 14)
            ..lineTo(at.dx - 12, at.dy + 4)
            ..lineTo(at.dx + 12, at.dy + 4)
            ..close(),
          fill,
        );
        canvas.drawLine(
          at + const Offset(0, -14),
          at + const Offset(4, -18),
          ink,
        );
      case 'zoo':
        canvas.drawRect(
          Rect.fromCenter(center: at, width: 18, height: 12),
          ink,
        );
        canvas.drawCircle(at + const Offset(0, -2), 3, fill);
      case 'fair':
        canvas.drawCircle(at, 7, ink);
        canvas.drawLine(at + const Offset(-6, 0), at + const Offset(6, 0), ink);
        canvas.drawLine(at + const Offset(0, -6), at + const Offset(0, 6), ink);
      case 'lighthouse':
        canvas.drawRect(
          Rect.fromCenter(
            center: at + const Offset(0, 2),
            width: 5,
            height: 16,
          ),
          Paint()..color = const Color(0xFFF4E4C0),
        );
        canvas.drawCircle(at + const Offset(0, -8), 2.5, fill);
      case 'ferry':
        canvas.drawPath(
          Path()
            ..moveTo(at.dx - 10, at.dy)
            ..lineTo(at.dx + 10, at.dy)
            ..lineTo(at.dx + 6, at.dy + 5)
            ..lineTo(at.dx - 6, at.dy + 5)
            ..close(),
          Paint()..color = const Color(0xFF4E6A78),
        );
      case 'observatory':
        canvas.drawRect(
          Rect.fromCenter(
            center: at + const Offset(0, 3),
            width: 12,
            height: 8,
          ),
          ink,
        );
        canvas.drawArc(
          Rect.fromCenter(
            center: at + const Offset(0, 3),
            width: 12,
            height: 12,
          ),
          math.pi,
          math.pi,
          false,
          ink,
        );
      case 'quarry':
        canvas.drawPath(
          Path()
            ..moveTo(at.dx - 10, at.dy + 6)
            ..lineTo(at.dx - 4, at.dy - 6)
            ..lineTo(at.dx + 2, at.dy + 2)
            ..lineTo(at.dx + 10, at.dy - 4)
            ..lineTo(at.dx + 8, at.dy + 6)
            ..close(),
          Paint()..color = const Color(0xFF8A8174),
        );
      case 'windmill':
        canvas.drawLine(at + const Offset(0, 6), at + const Offset(0, -2), ink);
        canvas.drawLine(
          at + const Offset(-7, -6),
          at + const Offset(7, 2),
          ink,
        );
        canvas.drawLine(
          at + const Offset(7, -6),
          at + const Offset(-7, 2),
          ink,
        );
      case 'orchard':
        const orchardColors = FloraColors(
          bark: Color(0xFF6A4A30),
          leaf: Color(0xFF2F6B3A),
          leafDark: Color(0xFF245830),
          bloom: Color(0xFFD48848),
        );
        for (final spot in const [
          Offset(-5, 4),
          Offset(4, 3),
          Offset(-3, 10),
          Offset(5, 9),
        ]) {
          paintFlora(
            canvas,
            at + spot,
            kind: FloraKind.broadleaf,
            seed: spot.dx.round() * 11 + spot.dy.round(),
            height: 10,
            colors: orchardColors,
            shadow: false,
          );
        }
      case 'stones':
        for (final x in const [-6.0, 0.0, 6.0]) {
          canvas.drawRect(
            Rect.fromCenter(
              center: at + Offset(x, 0),
              width: 3,
              height: 10 + x.abs() / 3,
            ),
            Paint()..color = const Color(0xFF6E655C),
          );
        }
      case 'racetrack':
        canvas.drawOval(
          Rect.fromCenter(center: at, width: 22, height: 12),
          ink,
        );
      case 'airfield':
        canvas.drawLine(
          at + const Offset(-12, 2),
          at + const Offset(12, -2),
          ink,
        );
        canvas.drawLine(
          at + const Offset(-2, -6),
          at + const Offset(2, 6),
          ink,
        );
      case 'spring':
        canvas.drawCircle(at, 6, Paint()..color = const Color(0xFF6E9EAE));
        canvas.drawCircle(at + const Offset(-2, -8), 1.2, ink);
        canvas.drawCircle(at + const Offset(2, -11), 1.2, ink);
      case 'graveyard':
        canvas.drawLine(
          at + const Offset(-4, -6),
          at + const Offset(-4, 4),
          ink,
        );
        canvas.drawLine(
          at + const Offset(-7, -2),
          at + const Offset(-1, -2),
          ink,
        );
        canvas.drawLine(at + const Offset(4, -4), at + const Offset(4, 5), ink);
        canvas.drawLine(
          at + const Offset(2, -1),
          at + const Offset(6, -1),
          ink,
        );
      case 'well':
        canvas.drawCircle(at, 5, ink);
        canvas.drawLine(
          at + const Offset(-6, -4),
          at + const Offset(6, -4),
          ink,
        );
      default:
        canvas.drawCircle(at, 4, ink);
    }
    _label(
      canvas,
      mark.name,
      at + const Offset(0, 16),
      const TextStyle(
        fontFamily: 'lexend',
        fontSize: 9,
        color: Color(0xFF243024),
      ),
    );
  }

  void _paintRoutes(Canvas canvas, Size size) {
    final seen = <String>{};
    for (final link in world.links) {
      final a = math.min(link.fromId, link.toId);
      final b = math.max(link.fromId, link.toId);
      if (!seen.add('$a-$b')) continue;

      final from = world.locationById(a);
      final to = world.locationById(b);
      final start = _at(size, from.dx, from.dy);
      final end = _at(size, to.dx, to.dy);
      final path = _curve(start, end, bend: (a + b).isEven ? 1 : -1);
      final locked = from.locked || to.locked || link.condition != null;

      switch (world.style) {
        case MapStyle.inkAtlas:
          final road = Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = locked ? 1.6 : 5
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF8A6840);
          if (locked) {
            _dash(canvas, path, road, dash: 7, gap: 5);
          } else {
            canvas.drawPath(path, road);
            canvas.drawPath(
              path,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.4
                ..strokeCap = StrokeCap.round
                ..color = const Color(0xFFF0D7A8),
            );
          }
        case MapStyle.neonDistrict:
          canvas.drawPath(
            path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 7
              ..strokeCap = StrokeCap.round
              ..color = const Color(0x553EE0FF)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
          );
          final core = Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..strokeCap = StrokeCap.round
            ..color = locked
                ? const Color(0xFF6E8C9A)
                : const Color(0xFFE7F6FF);
          if (locked) {
            _dash(canvas, path, core);
          } else {
            canvas.drawPath(path, core);
          }
        case MapStyle.tideIslands:
          _dash(
            canvas,
            path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6
              ..strokeCap = StrokeCap.round
              ..color = const Color(0xFFF7F1E4),
            dash: 2,
            gap: 7,
          );
        case MapStyle.orbitalDeck:
          final paint = Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = locked
                ? const Color(0xFF5C564C)
                : const Color(0xFF8EA58A);
          if (locked) {
            _dash(canvas, path, paint);
          } else {
            canvas.drawPath(path, paint);
          }
          final mid = _pointAlong(path, 0.5);
          canvas.drawCircle(mid, 2.5, Paint()..color = paint.color);
        case MapStyle.terrain:
          final road = Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = locked ? 1.5 : 6
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF3C4250);
          if (locked) {
            _dash(canvas, path, road, dash: 7, gap: 5);
          } else {
            canvas.drawPath(path, road);
          }
      }
    }
  }

  Offset _at(Size size, double x, double y) =>
      Offset(x * size.width, y * size.height);

  Path _curve(Offset a, Offset b, {required double bend}) {
    final delta = b - a;
    final length = delta.distance;
    final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
    if (length == 0) {
      return Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy);
    }
    final normal = Offset(-delta.dy / length, delta.dx / length);
    final control = mid + normal * (length * 0.16 * bend);
    return Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(control.dx, control.dy, b.dx, b.dy);
  }

  Path _smoothClosed(Size size, List<Offset> normalized) {
    final points = [
      for (final point in normalized) _at(size, point.dx, point.dy),
    ];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length; i++) {
      final current = points[i];
      final next = points[(i + 1) % points.length];
      final mid = Offset(
        (current.dx + next.dx) / 2,
        (current.dy + next.dy) / 2,
      );
      path.quadraticBezierTo(current.dx, current.dy, mid.dx, mid.dy);
    }
    path.close();
    return path;
  }

  Path _blob(Offset center, double radius, int seed) {
    final path = Path();
    const steps = 28;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps * math.pi * 2;
      final wobble =
          0.78 +
          0.16 * math.sin(t * 3 + seed) +
          0.08 * math.cos(t * 5 + seed * 0.7);
      final point = Offset(
        center.dx + math.cos(t) * radius * wobble * 1.35,
        center.dy + math.sin(t) * radius * wobble,
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    return path;
  }

  void _dash(
    Canvas canvas,
    Path path,
    Paint paint, {
    double dash = 9,
    double gap = 6,
  }) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gap;
      }
    }
  }

  Offset _pointAlong(Path path, double t) {
    final metric = path.computeMetrics().first;
    final tangent = metric.getTangentForOffset(metric.length * t);
    return tangent?.position ?? Offset.zero;
  }

  void _vignette(Canvas canvas, Size size, Color edge) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [const Color(0x00000000), edge],
          stops: const [0.55, 1],
        ).createShader(rect),
    );
  }

  void _cornerMarks(Canvas canvas, Size size, Color color) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = color.withValues(alpha: 0.8);
    const arm = 18.0;
    const inset = 18.0;
    final corners = [
      Offset(inset, inset),
      Offset(size.width - inset, inset),
      Offset(inset, size.height - inset),
      Offset(size.width - inset, size.height - inset),
    ];
    final signs = const [
      Offset(1, 1),
      Offset(-1, 1),
      Offset(1, -1),
      Offset(-1, -1),
    ];
    for (var i = 0; i < corners.length; i++) {
      final origin = corners[i];
      final sign = signs[i];
      canvas.drawLine(origin, origin + Offset(arm * sign.dx, 0), paint);
      canvas.drawLine(origin, origin + Offset(0, arm * sign.dy), paint);
    }
  }

  void _label(Canvas canvas, String text, Offset center, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant WorldMapPainter oldDelegate) {
    return oldDelegate.world.id != world.id ||
        oldDelegate.seconds != seconds ||
        oldDelegate.minute != minute ||
        oldDelegate.season != season ||
        oldDelegate.weather != weather ||
        oldDelegate.hereId != hereId ||
        oldDelegate.zoom != zoom ||
        oldDelegate.era != era;
  }
}
