import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:triebwerk/triebwerk.dart';
import 'package:triebwerk_example/screens/session_screen.dart';

const _bannerKey = Key('package-banner');
const _size = Size(1280, 720);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('render package banners from live package output', (
    tester,
  ) async {
    if (Platform.environment['TRIEBWERK_BANNER_DIR'] == null) {
      return;
    }
    tester.view.physicalSize = _size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final out = Directory(
      Platform.environment['TRIEBWERK_BANNER_DIR'] ??
          '${Directory.current.path}/../.banner_build',
    )..createSync(recursive: true);

    await _writeBanner(tester, out, 'triebwerk_world_map', _worldBanner());
    await _writeBanner(tester, out, 'triebwerk_traffic_sim', _trafficBanner());
    await _writeBanner(
      tester,
      out,
      'triebwerk_narrative_actors',
      _actorsBanner(),
    );
    await _writeBanner(tester, out, 'triebwerk_npc_sheet', _sheetBanner());
    await _writeBanner(tester, out, 'triebwerk_flora', _floraBanner());
    await _writeBanner(tester, out, 'triebwerk_aquatic', _aquaticBanner());
    await _writeBanner(tester, out, 'triebwerk_meadow', _meadowBanner());
    await tester.runAsync(_loadScreenshotFonts);
    await _writeBanner(
      tester,
      out,
      'triebwerk_narrative_session',
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          fontFamily: 'Roboto',
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2F6F4E)),
          useMaterial3: true,
        ),
        home: const SessionScreen(),
      ),
    );
  });
}

Widget _worldBanner() {
  final world = generateTerrainWorld(7);
  return CustomPaint(
    size: _size,
    painter: WorldMapPainter(
      world: world,
      seconds: 1.4,
      minute: 8 * 60,
      era: WorldEra.modern,
      hereId: world.startLocationId,
    ),
  );
}

Widget _trafficBanner() {
  final raw = File(
    '../packages/triebwerk_traffic_sim/assets/maps/sample.json',
  ).readAsStringSync();
  final map = MapData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  final sim = Simulation(
    map,
    seed: 3,
    config: const SimConfig(lights: true, lightPeriod: 5),
  );
  for (var i = 0; i < 240; i++) {
    sim.update(1 / 60);
  }
  final camera = Camera()
    ..boundsMin = map.boundsMin
    ..boundsMax = map.boundsMax
    ..fit(_size.width, _size.height);
  return CustomPaint(
    size: _size,
    painter: _TrafficBannerPainter(sim: sim, camera: camera),
  );
}

Widget _sheetBanner() {
  return CustomPaint(size: _size, painter: _SheetBannerPainter());
}

Widget _floraBanner() {
  return CustomPaint(size: _size, painter: _FloraBannerPainter());
}

Widget _aquaticBanner() {
  return CustomPaint(size: _size, painter: _AquaticBannerPainter());
}

// The committed triebwerk_meadow banner is the fscene 3D render produced
// by `flutter run -d macos -t lib/meadow_3d_banner_main.dart` (the test
// harness cannot render flutter_scene 3D in this SDK). This 2D painter
// remains as a fallback that regenerates a flat side-view banner.
Widget _meadowBanner() {
  return CustomPaint(size: _size, painter: _MeadowBannerPainter());
}

class _MeadowBannerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    paintMeadow(canvas, size, generateMeadow(19), time: 2.0);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AquaticBannerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFD7C49A),
    );
    paintAquatic(canvas, size, generateWaterBodies(19));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FloraBannerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFE7F0D8),
    );
    final kinds = FloraKind.values;
    final columns = 6;
    final rows = 2;
    final cellW = size.width / columns;
    final cellH = size.height / rows;
    for (var i = 0; i < kinds.length; i++) {
      final column = i % columns;
      final row = i ~/ columns;
      paintFlora(
        canvas,
        Offset(column * cellW + cellW / 2, row * cellH + cellH * 0.82),
        kind: kinds[i],
        seed: 5 + i * 9,
        height: cellH * 0.62,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SheetBannerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFD9D9D9),
    );
    final looks = SheetLook.lineup;
    final slot = size.width / looks.length;
    for (var i = 0; i < looks.length; i++) {
      canvas.save();
      canvas.translate(slot * i + slot / 2, 8);
      canvas.scale(slot / 560);
      canvas.translate(-240, 0);
      BodyStage(debugGuides: false, look: looks[i]).paint(canvas, centerX: 240);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

Widget _actorsBanner() {
  const walls = <Rect>[
    Rect.fromLTWH(220, 90, 28, 260),
    Rect.fromLTWH(220, 430, 28, 180),
    Rect.fromLTWH(520, 40, 28, 240),
    Rect.fromLTWH(520, 360, 28, 280),
    Rect.fromLTWH(760, 180, 220, 28),
  ];
  bool walkable(Offset point) {
    if (point.dx < 16 ||
        point.dy < 16 ||
        point.dx > _size.width - 16 ||
        point.dy > _size.height - 16) {
      return false;
    }
    for (final wall in walls) {
      if (wall.inflate(10).contains(point)) return false;
    }
    return true;
  }

  final nav = WalkNav(size: _size, walkable: walkable);
  final trip = WalkTrip()..reset(const Offset(80, 80));
  trip.follow(nav.findPath(trip.position, const Offset(1080, 560)));
  trip.tick(0.8, 140);

  return ColoredBox(
    color: const Color(0xFFF4EFE4),
    child: Stack(
      children: [
        CustomPaint(
          size: _size,
          painter: _WallPainter(walls: walls),
        ),
        const CustomPaint(size: _size, painter: _FurniturePainter()),
        CustomPaint(
          size: _size,
          painter: WalkPathPainter(points: trip.remaining, elapsed: 0.8),
        ),
        Positioned(
          left: trip.position.dx - 28,
          top: trip.position.dy - 40,
          child: PlayerMarker(
            facing: trip.facing,
            moving: trip.moving,
            elapsed: 0.8,
            textScale: 1,
          ),
        ),
        const Positioned(
          left: 980,
          top: 120,
          child: SizedBox(
            width: 56,
            height: 68,
            child: CustomPaint(
              painter: CharacterGlyphPainter(
                skinTone: Color(0xFFE0B089),
                outfitTone: Color(0xFF2F6F4E),
                facing: 3.4,
                moving: false,
                elapsed: 0,
                nearby: true,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

Future<void> _writeBanner(
  WidgetTester tester,
  Directory out,
  String name,
  Widget child,
) async {
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(size: _size),
        child: RepaintBoundary(
          key: _bannerKey,
          child: SizedBox(
            width: _size.width,
            height: _size.height,
            child: child,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));

  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_bannerKey),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('${out.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

class _TrafficBannerPainter extends CustomPainter {
  const _TrafficBannerPainter({required this.sim, required this.camera});

  final Simulation sim;
  final Camera camera;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Color(sim.map.palette.land),
    );
    sim.render(CanvasRenderer(canvas), camera);
  }

  @override
  bool shouldRepaint(covariant _TrafficBannerPainter oldDelegate) => true;
}

Future<void> _loadScreenshotFonts() async {
  final flutterRoot =
      Platform.environment['FLUTTER_ROOT'] ?? '/Users/x/Documents/flutter';
  final fonts = Directory('$flutterRoot/bin/cache/artifacts/material_fonts');
  Future<void> load(String family, String file) async {
    final bytes = File('${fonts.path}/$file').readAsBytesSync();
    final loader = FontLoader(family)
      ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
    await loader.load();
  }

  await load('Roboto', 'Roboto-Regular.ttf');
  await load('Roboto', 'Roboto-Medium.ttf');
  await load('Roboto', 'Roboto-Bold.ttf');
  await load('MaterialIcons', 'MaterialIcons-Regular.otf');
}

class _FurniturePainter extends CustomPainter {
  const _FurniturePainter();

  static const _palette = PropPalette(
    ground: Color(0xFFF4EFE4),
    water: Color(0xFF7BA7A4),
    waterBank: Color(0xFF5C5346),
    shadow: Color(0x401A232C),
    ink: Color(0xFF1A232C),
  );

  @override
  void paint(Canvas canvas, Size size) {
    paintInteriorFurniture(
      canvas,
      const Rect.fromLTWH(40, 420, 150, 140),
      'bed',
      _palette,
      sceneScale: 1,
    );
    paintInteriorFurniture(
      canvas,
      const Rect.fromLTWH(980, 420, 180, 150),
      'kitchen',
      _palette,
      sceneScale: 1,
      shellKind: 'shop',
    );
  }

  @override
  bool shouldRepaint(covariant _FurniturePainter oldDelegate) => false;
}

class _WallPainter extends CustomPainter {
  const _WallPainter({required this.walls});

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
  bool shouldRepaint(covariant _WallPainter oldDelegate) =>
      oldDelegate.walls != walls;
}
