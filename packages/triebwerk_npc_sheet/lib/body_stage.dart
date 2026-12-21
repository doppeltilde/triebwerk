import 'dart:ui' as ui;

import 'body_frame.dart';
import 'body_painter.dart';
import 'clothes_paint.dart';
import 'hair_part.dart';
import 'head_part.dart';
import 'part_colors.dart';
import 'sheet_look.dart';

/// One figure. The head scale is shared. Males are taller because their
/// height in head units is taller, not because the head grows.
class BodyStage {
  BodyStage({
    this.debugGuides = true,
    SheetLook? look,
    this.talking = false,
    this.drawCrotchMark = true,
    this.afterForm,
    this.afterDetails,
    this.paintOutfit,
  }) : look = look ?? SheetLook.lineup[0];

  final bool debugGuides;
  final SheetLook look;
  final bool talking;
  final bool drawCrotchMark;
  final SheetBodyHook? afterForm;
  final SheetBodyHook? afterDetails;
  final SheetBodyHook? paintOutfit;

  static const headScale = 0.5;
  static const crownY = 70.0;
  static const slot = 740.0;
  static const pad = 36.0;
  static const figureHeight = crownY + 7.5 * 537 * headScale + 36;
  static const zoomH = 820.0;

  static const width = pad * 2 + slot * 4;
  static const height = figureHeight + zoomH;

  PartColors get colors => look.colors;

  void paint(ui.Canvas canvas, {required double centerX}) {
    _figure(canvas, look, centerX, debugGuides: debugGuides, talking: talking);
  }

  void paintLineup(ui.Canvas canvas, {bool guides = true}) {
    canvas.drawRect(
      const ui.Rect.fromLTWH(0, 0, width, height),
      ui.Paint()..color = const ui.Color(0xFFD9D9D9),
    );
    for (var i = 0; i < SheetLook.lineup.length; i++) {
      final centerX = pad + slot * i + slot / 2;
      _figure(canvas, SheetLook.lineup[i], centerX, debugGuides: guides);
      drawLabel(
        canvas,
        SheetLook.lineup[i].name,
        ui.Offset(centerX - 80, 18),
        const ui.Color(0xFF2A1710),
        size: 22,
      );
    }
    _zooms(canvas);
  }

  void _zooms(ui.Canvas canvas) {
    final panels = <(String, int, bool)>[
      ('Female neck', 0, false),
      ('Female hand', 0, true),
      ('Male neck', 2, false),
      ('Male hand', 2, true),
    ];
    final panelW = width / panels.length;
    for (var i = 0; i < panels.length; i++) {
      final panel = ui.Rect.fromLTWH(panelW * i, figureHeight, panelW, zoomH);
      canvas.drawRect(panel, ui.Paint()..color = const ui.Color(0xFFD0D0D0));
      canvas.drawRect(
        panel,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const ui.Color(0xFF2A1710),
      );
      final look = SheetLook.lineup[panels[i].$2];
      final centerX = pad + slot * panels[i].$2 + slot / 2;
      final frame = BodyFrame(
        gender: look.male ? 1 : 0,
        centerX: centerX,
        crownY: crownY,
        hpx: 537 * look.headScale,
      );
      final focus = panels[i].$3
          ? _handFocus(frame)
          : frame.pt(0, frame.g(1.10, 1.08));
      canvas.save();
      canvas.clipRect(panel.deflate(8));
      canvas.translate(panel.center.dx, panel.center.dy);
      canvas.scale(3);
      canvas.translate(-focus.dx, -focus.dy);
      _figure(canvas, look, centerX, debugGuides: false);
      canvas.restore();
      drawLabel(
        canvas,
        panels[i].$1,
        ui.Offset(panel.left + 16, panel.top + 12),
        const ui.Color(0xFF2A1710),
        size: 22,
      );
    }
  }

  ui.Offset _handFocus(BodyFrame frame) {
    final wrist = frame.pt(frame.g(0.856, 1.087), frame.g(3.30, 3.70));
    final length = frame.g(0.70, 0.80) * frame.hpx;
    const s = 0.08715574274;
    const c = 0.99619469809;
    return wrist + ui.Offset(s * length * 0.55, c * length * 0.55);
  }

  void _figure(
    ui.Canvas canvas,
    SheetLook figure,
    double centerX, {
    required bool debugGuides,
    bool talking = false,
  }) {
    const hair = HairPart();
    const head = HeadPart();
    const body = BodyPainter();
    final eyeY = crownY + (530 - 275) * figure.headScale;
    final frame = BodyFrame(
      gender: figure.male ? 1 : 0,
      centerX: centerX,
      crownY: crownY,
      hpx: 537 * figure.headScale,
      showMuscle: figure.male,
    );
    hair.paintBack(canvas, figure.colors, figure, centerX: centerX, eyeY: eyeY);
    body.paint(
      canvas,
      frame,
      figure.colors,
      debugGuides: debugGuides,
      guideHalf: slot / 2 - 16,
      age: figure.age,
      clothes: figure.clothes,
      drawCrotchMark: drawCrotchMark,
      afterForm: afterForm,
      afterDetails: afterDetails,
      paintOutfit: paintOutfit,
    );
    head.paint(
      canvas,
      figure.colors,
      centerX: centerX,
      eyeY: eyeY,
      headScale: figure.headScale,
      age: figure.age,
      male: figure.male,
      mood: figure.mood,
      beard: figure.beard,
      talking: talking,
      showAgeLines: figure.showAgeLines,
      ageValue: figure.ageValue,
    );
    hair.paintFront(
      canvas,
      figure.colors,
      figure,
      centerX: centerX,
      eyeY: eyeY,
    );
    paintHat(
      canvas,
      figure.colors,
      figure.hat,
      centerX: centerX,
      eyeY: eyeY,
      headScale: figure.headScale,
    );
  }
}
