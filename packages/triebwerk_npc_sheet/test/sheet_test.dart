import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:triebwerk_npc_sheet/triebwerk_npc_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('lineup figures paint clothed', () async {
    expect(SheetLook.lineup, isNotEmpty);
    for (final look in [...SheetLook.lineup, ...SheetLook.gallery]) {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      BodyStage(debugGuides: false, look: look).paint(canvas, centerX: 240);
      final picture = recorder.endRecording();
      final image = await picture.toImage(480, 900);
      picture.dispose();
      expect(image.width, 480);
      image.dispose();
    }
  });
}
