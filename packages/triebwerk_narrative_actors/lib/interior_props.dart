import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'prop_palette.dart';
import 'stage_palette.dart';

const _ink = StagePalette.darkInk;

bool interiorUsesBed(String slug, {required String shellKind}) {
  if (shellKind == 'shop') return false;
  return slug.contains('bed') || slug == 'room' || slug.contains('ward');
}

void paintInteriorFurniture(
  Canvas canvas,
  Rect rect,
  String slug,
  PropPalette palette, {
  required double sceneScale,
  String shellKind = '',
  bool fantasy = false,
  String eraStyle = 'modern',
}) {
  fantasy = fantasy || eraStyle == 'fantasy';
  final galactic = eraStyle == 'galactic';
  final sandEmpire = eraStyle == 'sandEmpire';
  final steampunk = eraStyle == 'steampunk';
  final timber = fantasy || sandEmpire || steampunk;
  if (rect.width < 44 || rect.height < 44) return;
  final scale = sceneScale.clamp(0.82, 1.18).toDouble();
  final unit = 10.0 * scale;
  final wood = fantasy
      ? const Color(0xFF8A5A32)
      : sandEmpire
      ? const Color(0xFFC4843A)
      : steampunk
      ? const Color(0xFF6B3E24)
      : galactic
      ? const Color(0xFF7A94A8)
      : StagePalette.orange;
  final cloth = fantasy
      ? const Color(0xFF7A4A32)
      : sandEmpire
      ? const Color(0xFFC4843A)
      : steampunk
      ? const Color(0xFF6A3040)
      : galactic
      ? const Color(0xFF4A6578)
      : StagePalette.coral;
  final metal = galactic
      ? const Color(0xFFD7E6EE)
      : steampunk
      ? const Color(0xFFC4A15A)
      : StagePalette.cream;
  final board = galactic
      ? const Color(0xFF3A5A70)
      : sandEmpire
      ? const Color(0xFF6A4A28)
      : const Color(0xFF2F4A3C);

  void piece(
    Rect bounds,
    Color color, {
    double radius = 8,
    bool shadow = true,
  }) {
    if (bounds.width < 2 || bounds.height < 2) return;
    final shape = RRect.fromRectAndRadius(
      bounds,
      Radius.circular(
        timber
            ? math.min(radius, 3)
            : galactic
            ? math.min(radius, 5)
            : radius,
      ),
    );
    if (shadow) {
      canvas.drawRRect(
        shape.shift(const Offset(3, 5)),
        Paint()..color = const Color(0x331A232C),
      );
    }
    canvas.drawRRect(shape, Paint()..color = color);
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = _ink,
    );
  }

  void detail(Offset from, Offset to, {Color color = _ink, double width = 2}) {
    canvas.drawLine(
      from,
      to,
      Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  void chair(Offset center, {Color? color}) {
    final fill = color ?? (timber || galactic ? wood : StagePalette.blue);
    canvas.drawCircle(
      center + const Offset(1.2, 1.6),
      unit * 0.42,
      Paint()..color = const Color(0x331A232C),
    );
    if (sandEmpire) {
      canvas.drawOval(
        Rect.fromCenter(center: center, width: unit * 0.95, height: unit * 0.7),
        Paint()..color = fill,
      );
    } else {
      canvas.drawCircle(center, unit * 0.4, Paint()..color = fill);
    }
    canvas.drawCircle(
      center,
      unit * 0.4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = _ink,
    );
  }

  void table(Rect bounds, {Color? color}) {
    piece(bounds, color ?? wood, radius: 7);
  }

  void shelf(Rect bounds, {int items = 5}) {
    piece(bounds, timber ? wood : metal, radius: 4);
    final colors = fantasy
        ? const [
            Color(0xFFC4A15A),
            Color(0xFF8A5A32),
            Color(0xFF6B5344),
            Color(0xFFD7B888),
          ]
        : sandEmpire
        ? const [
            Color(0xFFE2C48A),
            Color(0xFFC4843A),
            Color(0xFF8A6844),
            Color(0xFFD7B57A),
          ]
        : steampunk
        ? const [
            Color(0xFFC4A15A),
            Color(0xFF8C4A3A),
            Color(0xFF4A5560),
            Color(0xFFE8DCC4),
          ]
        : galactic
        ? const [
            Color(0xFFE24B8A),
            Color(0xFF7A94A8),
            Color(0xFF4DE0F0),
            Color(0xFF4A6578),
          ]
        : [
            StagePalette.coral,
            StagePalette.blue,
            StagePalette.accent,
            StagePalette.mint,
            StagePalette.violet,
          ];
    for (var i = 0; i < items; i++) {
      final item = Rect.fromLTWH(
        bounds.left + 4 + i * (bounds.width - 8) / items,
        bounds.top + 3,
        math.max(5.0, (bounds.width - 12) / items - 2),
        bounds.height - 6,
      );
      if (fantasy || sandEmpire) {
        canvas.drawOval(item, Paint()..color = colors[i % colors.length]);
        canvas.drawOval(
          item,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = _ink,
        );
      } else {
        piece(item, colors[i % colors.length], radius: 2, shadow: false);
      }
    }
  }

  void bed(Rect bounds, {Color? blanket}) {
    piece(bounds, timber ? wood : StagePalette.accent, radius: 8);
    blanket ??= timber || galactic ? cloth : StagePalette.violet;
    final mattress = bounds.deflate(unit * 0.35);
    piece(
      mattress,
      Color.lerp(palette.ground, Colors.white, 0.4)!,
      radius: 6,
      shadow: false,
    );
    piece(
      Rect.fromLTWH(
        mattress.left + 3,
        mattress.top + mattress.height * 0.38,
        mattress.width - 6,
        mattress.height * 0.54,
      ),
      blanket,
      radius: 5,
      shadow: false,
    );
    piece(
      Rect.fromLTWH(
        mattress.left + 4,
        mattress.top + 4,
        mattress.width * 0.42,
        mattress.height * 0.2,
      ),
      StagePalette.cream,
      radius: 4,
      shadow: false,
    );
  }

  void plantPot(Offset at) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: at + Offset(0, unit * 0.45),
          width: unit * 0.7,
          height: unit * 0.5,
        ),
        const Radius.circular(2),
      ),
      Paint()..color = StagePalette.orange,
    );
    canvas.drawCircle(
      at,
      unit * 0.48,
      Paint()..color = const Color(0xFF568E63),
    );
  }

  int fit(double span, double size, double gap) {
    return math.max(1, ((span + gap) / (size + gap)).floor());
  }

  if (slug.contains('living')) {
    final rug = Rect.fromCenter(
      center: rect.center + Offset(0, unit * 0.4),
      width: math.min(rect.width * 0.62, unit * 11),
      height: math.min(rect.height * 0.38, unit * 6.2),
    );
    piece(
      rug,
      Color.lerp(palette.ground, StagePalette.coral, 0.25)!,
      radius: 16,
      shadow: false,
    );
    final sofa = Rect.fromLTWH(
      rect.left + unit,
      rect.top + unit * 1.1,
      math.min(rect.width * 0.52, unit * 9.2),
      unit * 2.3,
    );
    piece(sofa, cloth, radius: 10);
    for (var i = 0; i < 3; i++) {
      piece(
        Rect.fromLTWH(
          sofa.left + unit * 0.4 + i * unit * 1.7,
          sofa.top + unit * 0.35,
          unit * 1.4,
          unit * 0.9,
        ),
        Color.lerp(cloth, Colors.white, 0.24)!,
        radius: 4,
        shadow: false,
      );
    }
    piece(
      Rect.fromLTWH(sofa.right + unit * 0.6, sofa.top, unit * 2.2, unit * 2.2),
      StagePalette.violet,
      radius: 8,
    );
    table(
      Rect.fromCenter(
        center: rug.center,
        width: unit * 3.4,
        height: unit * 1.8,
      ),
      color: StagePalette.accent,
    );
    piece(
      Rect.fromLTWH(
        rect.right - unit * 4.4,
        rect.top + unit,
        unit * 3.4,
        unit * 1.3,
      ),
      galactic
          ? const Color(0xFF3A5A70)
          : timber
          ? wood
          : const Color(0xFF2A3140),
      radius: 3,
    );
    if (galactic) {
      canvas.drawRect(
        Rect.fromLTWH(
          rect.right - unit * 4.1,
          rect.top + unit * 1.2,
          unit * 2.8,
          unit * 0.7,
        ),
        Paint()..color = const Color(0xFF4DE0F0),
      );
    } else if (steampunk) {
      canvas.drawCircle(
        Offset(rect.right - unit * 2.7, rect.top + unit * 1.65),
        unit * 0.38,
        Paint()..color = const Color(0xFFC4A15A),
      );
    }
    shelf(
      Rect.fromLTWH(
        rect.left + unit,
        rect.bottom - unit * 2.2,
        math.min(rect.width * 0.38, unit * 6.4),
        unit * 1.3,
      ),
    );
    chair(Offset(rug.left - unit * 0.2, rug.center.dy));
    chair(Offset(rug.right + unit * 0.2, rug.center.dy));
    plantPot(Offset(rect.right - unit * 1.4, rect.bottom - unit * 1.6));
  } else if (slug.contains('cafeteria') || slug.contains('restaurant')) {
    piece(
      Rect.fromLTWH(
        rect.left + unit,
        rect.top + unit,
        rect.width - unit * 2,
        unit * 1.6,
      ),
      StagePalette.cream,
      radius: 6,
    );
    piece(
      Rect.fromLTWH(
        rect.left + unit * 1.6,
        rect.top + unit * 1.8,
        rect.width * 0.28,
        unit * 0.45,
      ),
      StagePalette.mint,
      radius: 2,
      shadow: false,
    );
    final tableW = unit * 4.6;
    final tableH = unit * 1.7;
    final cols = fit(rect.width - unit * 2, tableW, unit * 1.4);
    final rows = fit(rect.height - unit * 5, tableH, unit * 2.2);
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        final tableRect = Rect.fromLTWH(
          rect.left + unit + col * (tableW + unit * 1.4),
          rect.top + unit * 3.4 + row * (tableH + unit * 2.2),
          tableW,
          tableH,
        );
        if (tableRect.bottom > rect.bottom - unit) continue;
        table(tableRect);
        chair(
          Offset(tableRect.center.dx - unit, tableRect.bottom + unit * 0.7),
        );
        chair(
          Offset(tableRect.center.dx + unit, tableRect.bottom + unit * 0.7),
        );
        chair(Offset(tableRect.center.dx - unit, tableRect.top - unit * 0.7));
        chair(Offset(tableRect.center.dx + unit, tableRect.top - unit * 0.7));
      }
    }
  } else if (slug.contains('kitchen')) {
    final counter = Rect.fromLTWH(
      rect.left + unit * 0.6,
      rect.top + unit * 0.6,
      rect.width - unit * 1.2,
      unit * 1.7,
    );
    piece(counter, StagePalette.cream, radius: 6);
    piece(
      Rect.fromLTWH(
        counter.left + unit * 0.4,
        counter.bottom - unit * 0.55,
        counter.width - unit * 0.8,
        unit * 0.4,
      ),
      StagePalette.mint,
      radius: 2,
      shadow: false,
    );
    piece(
      Rect.fromLTWH(
        rect.left + unit * 0.6,
        counter.bottom + unit * 0.4,
        unit * 1.8,
        unit * 3.4,
      ),
      timber
          ? wood
          : galactic
          ? metal
          : StagePalette.blue,
      radius: 4,
    );
    final stove = Rect.fromLTWH(
      rect.right - unit * 3.2,
      counter.bottom + unit * 0.4,
      unit * 2.4,
      unit * 2.2,
    );
    piece(stove, Color.lerp(palette.ground, palette.ink, 0.12)!, radius: 4);
    for (var row = 0; row < 2; row++) {
      for (var col = 0; col < 2; col++) {
        canvas.drawCircle(
          Offset(
            stove.left + unit * 0.6 + col * unit,
            stove.top + unit * 0.6 + row * unit,
          ),
          unit * 0.28,
          Paint()..color = _ink,
        );
      }
    }
    piece(
      Rect.fromLTWH(
        stove.left,
        stove.bottom + unit * 0.4,
        stove.width,
        unit * 1.5,
      ),
      StagePalette.cream,
      radius: 4,
    );
    final tableRect = Rect.fromCenter(
      center: rect.center + Offset(0, unit * 1.2),
      width: unit * 4.2,
      height: unit * 2.4,
    );
    table(tableRect);
    chair(tableRect.topCenter + Offset(0, -unit * 0.7));
    chair(tableRect.bottomCenter + Offset(0, unit * 0.7));
    chair(tableRect.centerLeft + Offset(-unit * 0.7, 0));
    chair(tableRect.centerRight + Offset(unit * 0.7, 0));
    plantPot(Offset(rect.right - unit * 1.3, rect.bottom - unit * 1.4));
  } else if (slug.contains('bath')) {
    final tub = Rect.fromLTWH(
      rect.left + unit,
      rect.top + unit,
      math.min(rect.width * 0.52, unit * 6.4),
      unit * 3.2,
    );
    piece(tub, palette.water, radius: 16);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        tub.deflate(unit * 0.45),
        const Radius.circular(12),
      ),
      Paint()..color = Color.lerp(palette.water, Colors.white, 0.5)!,
    );
    piece(
      Rect.fromCenter(
        center: Offset(rect.right - unit * 2.2, rect.top + unit * 2.2),
        width: unit * 2.2,
        height: unit * 2.4,
      ),
      StagePalette.cream,
      radius: 10,
    );
    piece(
      Rect.fromCenter(
        center: Offset(rect.right - unit * 2.2, rect.bottom - unit * 2.4),
        width: unit * 2,
        height: unit * 2.6,
      ),
      StagePalette.cream,
      radius: 9,
    );
    piece(
      Rect.fromLTWH(
        rect.left + unit,
        rect.bottom - unit * 2.2,
        unit * 3.2,
        unit * 1.2,
      ),
      StagePalette.mint,
      radius: 4,
    );
    detail(
      Offset(rect.left + unit * 1.2, rect.center.dy),
      Offset(rect.left + unit * 3.4, rect.center.dy),
      color: StagePalette.cream,
      width: 3,
    );
  } else if (interiorUsesBed(slug, shellKind: shellKind) &&
      !slug.contains('ward')) {
    final bedW = unit * 5.6;
    final bedH = unit * 7.2;
    final beds = rect.width > bedW * 2.3 ? 2 : 1;
    for (var i = 0; i < beds; i++) {
      final bedRect = Rect.fromLTWH(
        rect.left + unit + i * (bedW + unit * 2.2),
        rect.top + unit * 1.2,
        bedW,
        math.min(bedH, rect.height - unit * 4.2),
      );
      bed(bedRect);
      piece(
        Rect.fromLTWH(
          bedRect.right + unit * 0.3,
          bedRect.top,
          unit * 1.3,
          unit * 1.3,
        ),
        StagePalette.orange,
        radius: 3,
      );
    }
    piece(
      Rect.fromLTWH(
        rect.right - unit * 2.2,
        rect.top + unit,
        unit * 1.5,
        math.min(rect.height * 0.42, unit * 5.4),
      ),
      StagePalette.violet,
      radius: 4,
    );
    shelf(
      Rect.fromLTWH(
        rect.left + unit,
        rect.bottom - unit * 2,
        math.min(rect.width * 0.4, unit * 5.6),
        unit * 1.2,
      ),
      items: 4,
    );
    piece(
      Rect.fromCenter(
        center: Offset(rect.center.dx, rect.bottom - unit * 2.4),
        width: unit * 3.6,
        height: unit * 1.8,
      ),
      Color.lerp(palette.ground, StagePalette.coral, 0.2)!,
      radius: 8,
      shadow: false,
    );
  } else if (slug.contains('garage')) {
    if (fantasy || galactic || sandEmpire || steampunk) {
      piece(
        Rect.fromCenter(
          center: rect.center + Offset(-unit, 0),
          width: unit * 3.4,
          height: unit * 6.4,
        ),
        galactic
            ? const Color(0xFF7A94A8)
            : sandEmpire
            ? const Color(0xFFC4843A)
            : steampunk
            ? const Color(0xFF6B3E24)
            : const Color(0xFF8A5A32),
        radius: 3,
      );
      piece(
        Rect.fromCenter(
          center: rect.center + Offset(unit * 1.6, 0),
          width: unit * 3.8,
          height: unit * 2.4,
        ),
        const Color(0xFFC9844A),
        radius: 3,
      );
      canvas.drawCircle(
        rect.center + Offset(unit * 0.4, unit * 1.6),
        unit * 0.45,
        Paint()..color = const Color(0xFF3A2A22),
      );
      canvas.drawCircle(
        rect.center + Offset(unit * 2.6, unit * 1.6),
        unit * 0.45,
        Paint()..color = const Color(0xFF3A2A22),
      );
    } else {
      final car = Rect.fromCenter(
        center: rect.center + Offset(-unit, 0),
        width: unit * 4.4,
        height: unit * 7.2,
      );
      piece(car, StagePalette.blue, radius: 12);
      piece(
        Rect.fromLTWH(
          car.left + unit * 0.4,
          car.top + car.height * 0.22,
          car.width - unit * 0.8,
          car.height * 0.22,
        ),
        palette.waterBank,
        radius: 6,
        shadow: false,
      );
      shelf(
        Rect.fromLTWH(
          rect.right - unit * 3.4,
          rect.top + unit,
          unit * 2.4,
          unit * 1.3,
        ),
        items: 3,
      );
      piece(
        Rect.fromLTWH(
          rect.right - unit * 3.4,
          rect.top + unit * 2.8,
          unit * 2.4,
          unit * 2.2,
        ),
        StagePalette.orange,
        radius: 4,
      );
      piece(
        Rect.fromLTWH(
          rect.left + unit,
          rect.bottom - unit * 2.2,
          unit * 3.6,
          unit * 1.1,
        ),
        StagePalette.accent,
        radius: 3,
      );
      canvas.drawCircle(
        Offset(rect.left + unit * 2.2, rect.center.dy + unit),
        unit * 0.9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = _ink,
      );
    }
  } else if (slug.contains('garden') ||
      slug.contains('yard') ||
      slug.contains('lawn')) {
    final colors = [
      const Color(0xFF568E63),
      const Color(0xFF79B37D),
      StagePalette.accent,
      StagePalette.coral,
    ];
    piece(
      Rect.fromCenter(
        center: rect.center,
        width: unit * 1.6,
        height: rect.height - unit * 2,
      ),
      Color.lerp(palette.ground, const Color(0xFFD8C39A), 0.45)!,
      radius: 8,
      shadow: false,
    );
    final cols = fit(rect.width - unit * 2, unit * 2.2, unit * 0.8);
    final rows = fit(rect.height - unit * 2, unit * 2.2, unit * 0.8);
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        if (col == cols ~/ 2) continue;
        final center = Offset(
          rect.left + unit * 1.4 + col * unit * 3,
          rect.top + unit * 1.4 + row * unit * 3,
        );
        if (!rect.deflate(unit).contains(center)) continue;
        canvas.drawCircle(
          center + const Offset(2, 3),
          unit * 0.9,
          Paint()..color = palette.shadow,
        );
        canvas.drawCircle(
          center,
          unit * 0.85,
          Paint()..color = colors[(row + col) % colors.length],
        );
      }
    }
    piece(
      Rect.fromLTWH(
        rect.left + unit,
        rect.bottom - unit * 2,
        unit * 3.4,
        unit * 1.1,
      ),
      StagePalette.orange,
      radius: 4,
    );
  } else if (slug.contains('aisle') ||
      slug.contains('library') ||
      slug.contains('gift')) {
    final rows = fit(rect.height - unit * 1.4, unit * 1.5, unit * 1.1);
    for (var row = 0; row < rows; row++) {
      shelf(
        Rect.fromLTWH(
          rect.left + unit * 0.7,
          rect.top + unit * 0.7 + row * (unit * 2.6),
          rect.width - unit * 1.4,
          unit * 1.5,
        ),
        items: math.max(4, (rect.width / (unit * 1.6)).floor()),
      );
    }
    if (slug.contains('library')) {
      table(
        Rect.fromCenter(
          center: Offset(rect.center.dx, rect.bottom - unit * 2.4),
          width: unit * 4.4,
          height: unit * 1.8,
        ),
      );
      chair(Offset(rect.center.dx - unit * 1.4, rect.bottom - unit * 1.1));
      chair(Offset(rect.center.dx + unit * 1.4, rect.bottom - unit * 1.1));
    }
  } else if (slug.contains('checkout') ||
      slug.contains('reception') ||
      slug.contains('desk') ||
      slug.contains('tickets') ||
      slug.contains('entrance')) {
    final counter = Rect.fromLTWH(
      rect.left + unit,
      rect.top + rect.height * 0.28,
      rect.width - unit * 2,
      unit * 1.8,
    );
    piece(
      counter,
      timber
          ? wood
          : galactic
          ? metal
          : StagePalette.orange,
      radius: 7,
    );
    piece(
      Rect.fromLTWH(
        counter.left + unit * 0.5,
        counter.top + unit * 0.4,
        counter.width * 0.45,
        unit * 0.45,
      ),
      galactic ? const Color(0xFFE24B8A) : StagePalette.accent,
      radius: 3,
      shadow: false,
    );
    if (fantasy || sandEmpire) {
      canvas.drawLine(
        Offset(counter.right - unit * 2.1, counter.top + unit * 0.2),
        Offset(counter.right - unit * 2.1, counter.bottom - unit * 0.15),
        Paint()
          ..color = _ink
          ..strokeWidth = 1.4,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(counter.right - unit * 2.1, counter.center.dy),
          width: unit * 1.3,
          height: unit * 0.45,
        ),
        Paint()..color = const Color(0xFFC4A15A),
      );
    } else if (steampunk) {
      piece(
        Rect.fromCenter(
          center: Offset(counter.right - unit * 1.5, counter.center.dy),
          width: unit * 1.3,
          height: unit * 1.1,
        ),
        const Color(0xFFC4A15A),
        radius: 2,
        shadow: false,
      );
    } else {
      canvas.drawCircle(
        Offset(counter.right - unit * 1.4, counter.center.dy),
        unit * 0.35,
        Paint()..color = galactic ? const Color(0xFF4DE0F0) : StagePalette.mint,
      );
    }
    final seats = fit(rect.width - unit * 2, unit, unit * 0.8);
    for (var i = 0; i < seats; i++) {
      chair(
        Offset(
          rect.left + unit * 1.4 + i * unit * 1.8,
          counter.bottom + unit * 2.2,
        ),
      );
    }
    shelf(
      Rect.fromLTWH(
        rect.left + unit,
        rect.bottom - unit * 2.1,
        math.min(rect.width * 0.4, unit * 5),
        unit * 1.2,
      ),
      items: 4,
    );
    plantPot(Offset(rect.right - unit * 1.5, rect.bottom - unit * 1.6));
  } else if (slug.contains('class')) {
    piece(
      Rect.fromLTWH(
        rect.left + rect.width * 0.18,
        rect.top + unit * 0.6,
        rect.width * 0.64,
        unit * 1.2,
      ),
      board,
      radius: 4,
    );
    table(
      Rect.fromLTWH(
        rect.center.dx - unit * 2.1,
        rect.top + unit * 2.2,
        unit * 4.2,
        unit * 1.5,
      ),
    );
    chair(Offset(rect.center.dx, rect.top + unit * 4.2));
    final deskW = unit * 2.8;
    final deskH = unit * 1.6;
    final cols = fit(rect.width - unit * 1.6, deskW, unit * 1.2);
    final rows = fit(rect.height - unit * 6.4, deskH, unit * 1.8);
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        final desk = Rect.fromLTWH(
          rect.left + unit * 0.8 + col * (deskW + unit * 1.2),
          rect.top + unit * 5.2 + row * (deskH + unit * 1.8),
          deskW,
          deskH,
        );
        if (desk.bottom > rect.bottom - unit * 1.1) continue;
        table(desk);
        chair(Offset(desk.center.dx - unit * 0.55, desk.bottom + unit * 0.75));
        chair(Offset(desk.center.dx + unit * 0.55, desk.bottom + unit * 0.75));
        if (steampunk) {
          canvas.drawCircle(
            Offset(desk.center.dx, desk.top + unit * 0.35),
            unit * 0.16,
            Paint()..color = const Color(0xFF2A241E),
          );
        } else if (fantasy) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset(desk.center.dx, desk.center.dy),
                width: unit * 1.1,
                height: unit * 0.7,
              ),
              const Radius.circular(1),
            ),
            Paint()..color = const Color(0xFFD7CBB8),
          );
        }
      }
    }
    table(
      Rect.fromLTWH(
        rect.left + unit,
        rect.bottom - unit * 2.4,
        unit * 3.2,
        unit * 1.4,
      ),
    );
    shelf(
      Rect.fromLTWH(
        rect.right - unit * 3.2,
        rect.top + unit * 2.2,
        unit * 2.4,
        unit * 1.2,
      ),
      items: 3,
    );
  } else if (slug.contains('office')) {
    table(
      Rect.fromLTWH(
        rect.left + unit * 1.2,
        rect.top + unit * 2.2,
        unit * 5.2,
        unit * 2.2,
      ),
    );
    chair(Offset(rect.left + unit * 3.8, rect.top + unit * 5.2));
    chair(
      Offset(rect.left + unit * 2.2, rect.top + unit * 6.6),
      color: StagePalette.violet,
    );
    piece(
      Rect.fromLTWH(
        rect.right - unit * 2.6,
        rect.top + unit,
        unit * 1.6,
        unit * 4.6,
      ),
      timber
          ? wood
          : galactic
          ? metal
          : StagePalette.violet,
      radius: 4,
    );
    detail(
      Offset(rect.right - unit * 2.3, rect.top + unit * 3.2),
      Offset(rect.right - unit * 1.3, rect.top + unit * 3.2),
    );
    if (steampunk) {
      piece(
        Rect.fromLTWH(
          rect.left + unit * 1.6,
          rect.top + unit * 2.45,
          unit * 1.5,
          unit * 0.9,
        ),
        const Color(0xFF3A4148),
        radius: 2,
        shadow: false,
      );
    }
    shelf(
      Rect.fromLTWH(
        rect.left + unit,
        rect.bottom - unit * 2.1,
        unit * 5.4,
        unit * 1.2,
      ),
    );
    piece(
      Rect.fromLTWH(
        rect.right - unit * 4.6,
        rect.bottom - unit * 2.4,
        unit * 1.6,
        unit * 1.6,
      ),
      StagePalette.cream,
      radius: 3,
    );
  } else if (slug.contains('gym')) {
    final court = Rect.fromCenter(
      center: rect.center,
      width: rect.width - unit * 2.4,
      height: rect.height - unit * 3.4,
    );
    piece(
      court,
      Color.lerp(palette.ground, StagePalette.orange, 0.18)!,
      radius: 8,
      shadow: false,
    );
    canvas.drawLine(
      Offset(court.center.dx, court.top + unit * 0.4),
      Offset(court.center.dx, court.bottom - unit * 0.4),
      Paint()
        ..color = StagePalette.cream
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      court.center,
      math.min(court.width, court.height) * 0.16,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = StagePalette.cream,
    );
    piece(
      Rect.fromLTWH(
        rect.left + unit,
        rect.bottom - unit * 1.8,
        unit * 4.2,
        unit * 0.9,
      ),
      StagePalette.blue,
      radius: 3,
    );
    piece(
      Rect.fromLTWH(
        rect.right - unit * 5.2,
        rect.bottom - unit * 1.8,
        unit * 4.2,
        unit * 0.9,
      ),
      StagePalette.blue,
      radius: 3,
    );
    canvas.drawCircle(
      Offset(rect.left + unit * 1.6, rect.top + unit * 1.6),
      unit * 0.55,
      Paint()..color = StagePalette.coral,
    );
    canvas.drawCircle(
      Offset(rect.left + unit * 2.8, rect.top + unit * 1.6),
      unit * 0.55,
      Paint()..color = StagePalette.accent,
    );
  } else if (slug.contains('pool') || slug.contains('fountain')) {
    final pool = Rect.fromCenter(
      center: rect.center,
      width: math.min(rect.width * 0.62, unit * 12),
      height: math.min(rect.height * 0.52, unit * 8),
    );
    canvas.drawOval(
      pool.shift(const Offset(4, 6)),
      Paint()..color = palette.shadow,
    );
    canvas.drawOval(pool, Paint()..color = StagePalette.cream);
    canvas.drawOval(pool.deflate(unit * 0.6), Paint()..color = palette.water);
    canvas.drawOval(
      pool.deflate(unit * 0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = palette.ink,
    );
    for (var i = 0; i < 3; i++) {
      piece(
        Rect.fromLTWH(
          rect.left + unit,
          rect.top + unit + i * unit * 2.2,
          unit * 2.4,
          unit * 1.1,
        ),
        StagePalette.cream,
        radius: 4,
      );
    }
    piece(
      Rect.fromLTWH(
        rect.right - unit * 2.2,
        rect.top + unit,
        unit * 1.2,
        unit * 2.4,
      ),
      StagePalette.accent,
      radius: 3,
    );
  } else if (slug.contains('flat')) {
    piece(
      Rect.fromLTWH(
        rect.left + unit,
        rect.top + unit * 1.1,
        math.min(rect.width * 0.5, unit * 8.4),
        unit * 2.2,
      ),
      StagePalette.coral,
      radius: 10,
    );
    table(
      Rect.fromCenter(
        center: rect.center + Offset(0, unit * 0.6),
        width: unit * 3.6,
        height: unit * 1.8,
      ),
    );
    chair(rect.center + Offset(-unit * 1.6, unit * 2.2));
    chair(rect.center + Offset(unit * 1.6, unit * 2.2));
    shelf(
      Rect.fromLTWH(
        rect.right - unit * 3.4,
        rect.top + unit,
        unit * 2.4,
        unit * 1.2,
      ),
    );
    plantPot(Offset(rect.right - unit * 1.5, rect.bottom - unit * 1.5));
  } else if (interiorUsesBed(slug, shellKind: shellKind) &&
      slug.contains('ward')) {
    final beds = fit(rect.height - unit * 1.4, unit * 3.2, unit * 0.8);
    for (var i = 0; i < beds; i++) {
      final bedRect = Rect.fromLTWH(
        rect.left + unit,
        rect.top + unit * 0.7 + i * (unit * 4),
        math.min(rect.width * 0.62, unit * 7.2),
        unit * 3.2,
      );
      if (bedRect.bottom > rect.bottom - unit * 0.4) break;
      bed(bedRect, blanket: StagePalette.mint);
      piece(
        Rect.fromLTWH(
          bedRect.right + unit * 0.4,
          bedRect.top,
          unit * 1.3,
          unit * 1.3,
        ),
        StagePalette.blue,
        radius: 3,
      );
    }
    piece(
      Rect.fromLTWH(
        rect.right - unit * 2.6,
        rect.bottom - unit * 3.2,
        unit * 1.6,
        unit * 2.2,
      ),
      StagePalette.cream,
      radius: 4,
    );
  } else if (slug.contains('operating')) {
    final tableRect = Rect.fromCenter(
      center: rect.center,
      width: unit * 3.2,
      height: unit * 7.2,
    );
    piece(tableRect, StagePalette.cream, radius: 10);
    piece(
      tableRect.deflate(unit * 0.4),
      Colors.white,
      radius: 8,
      shadow: false,
    );
    canvas.drawCircle(
      Offset(rect.center.dx, rect.top + unit * 1.8),
      unit * 0.9,
      Paint()..color = const Color(0xCCF7F1C8),
    );
    canvas.drawCircle(
      Offset(rect.center.dx, rect.top + unit * 1.8),
      unit * 0.9,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = _ink,
    );
    piece(
      Rect.fromLTWH(
        rect.left + unit,
        rect.bottom - unit * 2.2,
        unit * 3.2,
        unit * 1.2,
      ),
      StagePalette.blue,
      radius: 3,
    );
    piece(
      Rect.fromLTWH(
        rect.right - unit * 3.4,
        rect.top + unit,
        unit * 2.4,
        unit * 2.2,
      ),
      StagePalette.mint,
      radius: 4,
    );
    piece(
      Rect.fromLTWH(
        rect.right - unit * 3.4,
        rect.center.dy,
        unit * 2.4,
        unit * 1.4,
      ),
      StagePalette.cream,
      radius: 3,
    );
    chair(Offset(rect.left + unit * 2, rect.center.dy));
  } else if (slug.contains('stock') || slug.contains('basement')) {
    final cols = fit(rect.width - unit * 1.4, unit * 2.6, unit * 0.6);
    final rows = fit(rect.height - unit * 1.4, unit * 2.2, unit * 0.6);
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        piece(
          Rect.fromLTWH(
            rect.left + unit * 0.7 + col * (unit * 3.2),
            rect.top + unit * 0.7 + row * (unit * 2.8),
            unit * 2.6,
            unit * 2.2,
          ),
          (row + col).isEven ? StagePalette.orange : StagePalette.accent,
          radius: 4,
        );
      }
    }
  } else if (slug.contains('lions') ||
      slug.contains('elephants') ||
      slug.contains('birds')) {
    canvas.drawOval(
      Rect.fromCenter(center: rect.center, width: unit * 5, height: unit * 3.2),
      Paint()..color = palette.water,
    );
    for (var i = 0; i < 5; i++) {
      canvas.drawCircle(
        Offset(
          rect.left + unit * 1.6 + (i % 3) * unit * 3.2,
          rect.top + unit * 1.8 + (i ~/ 3) * unit * 3.4,
        ),
        unit * 1.1,
        Paint()..color = const Color(0xFF8A8175),
      );
    }
    piece(
      Rect.fromLTWH(
        rect.left + unit,
        rect.bottom - unit * 2,
        unit * 3.2,
        unit * 1.1,
      ),
      StagePalette.orange,
      radius: 4,
    );
    plantPot(Offset(rect.right - unit * 1.6, rect.bottom - unit * 1.6));
  } else if (slug.contains('aquarium') || slug.contains('reptiles')) {
    final cols = fit(rect.width - unit * 1.4, unit * 3.4, unit * 0.7);
    final rows = fit(rect.height - unit * 1.4, unit * 2.6, unit * 0.8);
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        final tank = Rect.fromLTWH(
          rect.left + unit * 0.7 + col * (unit * 4.1),
          rect.top + unit * 0.7 + row * (unit * 3.4),
          unit * 3.4,
          unit * 2.6,
        );
        piece(tank, StagePalette.cream, radius: 5);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            tank.deflate(unit * 0.3),
            const Radius.circular(4),
          ),
          Paint()..color = palette.water,
        );
      }
    }
  } else if (slug.contains('concourse') ||
      slug.contains('platform') ||
      slug.contains('hall')) {
    if (slug.contains('platform')) {
      canvas.drawRect(
        Rect.fromLTWH(
          rect.left,
          rect.bottom - unit * 1.4,
          rect.width,
          unit * 0.35,
        ),
        Paint()..color = StagePalette.accent,
      );
    }
    final benches = fit(rect.width - unit * 2, unit * 3.6, unit * 1.2);
    for (var i = 0; i < benches; i++) {
      piece(
        Rect.fromLTWH(
          rect.left + unit + i * (unit * 4.8),
          rect.center.dy - unit * 0.5,
          unit * 3.6,
          unit * 1.1,
        ),
        StagePalette.orange,
        radius: 4,
      );
    }
    shelf(
      Rect.fromLTWH(
        rect.left + unit,
        rect.top + unit,
        math.min(rect.width * 0.36, unit * 5.2),
        unit * 1.2,
      ),
      items: 4,
    );
    plantPot(Offset(rect.right - unit * 1.5, rect.top + unit * 1.6));
    plantPot(Offset(rect.left + unit * 1.4, rect.bottom - unit * 1.6));
  } else if (slug.contains('roof')) {
    piece(
      Rect.fromLTWH(rect.left + unit, rect.top + unit, unit * 3.2, unit * 2.2),
      StagePalette.cream,
      radius: 4,
    );
    for (var i = 0; i < 3; i++) {
      chair(Offset(rect.center.dx - unit * 2 + i * unit * 2, rect.center.dy));
    }
    plantPot(Offset(rect.right - unit * 1.6, rect.bottom - unit * 1.6));
    plantPot(Offset(rect.left + unit * 1.6, rect.bottom - unit * 1.6));
  } else if (slug.contains('dance') || slug.contains('club')) {
    final floor = Rect.fromCenter(
      center: rect.center,
      width: rect.width * 0.62,
      height: rect.height * 0.52,
    );
    piece(
      floor,
      galactic
          ? const Color(0xFF4A6578)
          : fantasy
          ? const Color(0xFF8A5A32)
          : sandEmpire
          ? const Color(0xFFC4843A)
          : steampunk
          ? const Color(0xFF6B3E24)
          : const Color(0xFF2A2438),
      radius: 8,
    );
    piece(
      Rect.fromLTWH(
        rect.left + unit,
        rect.top + unit,
        rect.width - unit * 2,
        unit * 1.5,
      ),
      galactic
          ? const Color(0xFF4DE0F0)
          : steampunk
          ? const Color(0xFFC4A15A)
          : StagePalette.violet,
      radius: 4,
    );
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
        Offset(
          floor.left + floor.width * (0.2 + (i % 2) * 0.55),
          floor.top + floor.height * (0.28 + (i ~/ 2) * 0.42),
        ),
        unit * 0.38,
        Paint()
          ..color = galactic
              ? const Color(0xFFE24B8A)
              : const Color(0xFFF5B841),
      );
    }
  } else if (slug == 'bar' ||
      slug.startsWith('bar') && !slug.contains('bath')) {
    piece(
      Rect.fromLTWH(
        rect.left + unit,
        rect.top + unit * 1.2,
        rect.width - unit * 2,
        unit * 1.7,
      ),
      timber ? wood : StagePalette.orange,
      radius: 5,
    );
    final stools = fit(rect.width - unit * 3, unit, unit * 0.8);
    for (var i = 0; i < stools; i++) {
      chair(
        Offset(rect.left + unit * 1.8 + i * unit * 1.6, rect.top + unit * 3.6),
      );
    }
    shelf(
      Rect.fromLTWH(
        rect.left + unit,
        rect.bottom - unit * 2.4,
        math.min(rect.width * 0.42, unit * 5.4),
        unit * 1.2,
      ),
      items: 5,
    );
  } else if (slug.contains('tables') || slug.contains('casino')) {
    final tableCount = fit(rect.width - unit * 2, unit * 3.4, unit * 1.6);
    for (var i = 0; i < tableCount; i++) {
      final at = Offset(
        rect.left + unit * 2.4 + i * (unit * 4.2),
        rect.center.dy,
      );
      canvas.drawOval(
        Rect.fromCenter(center: at, width: unit * 3.2, height: unit * 2.2),
        Paint()
          ..color = fantasy || sandEmpire
              ? const Color(0xFF7A4A32)
              : const Color(0xFF2F6A48),
      );
      canvas.drawCircle(
        at + Offset(-unit * 0.4, 0),
        unit * 0.28,
        Paint()..color = const Color(0xFFF5B841),
      );
      canvas.drawCircle(
        at + Offset(unit * 0.45, unit * 0.15),
        unit * 0.28,
        Paint()..color = const Color(0xFFEB5B6B),
      );
      chair(at + Offset(0, unit * 1.8));
    }
  } else if (slug.contains('cage')) {
    piece(
      Rect.fromLTWH(
        rect.left + unit,
        rect.top + unit * 1.4,
        rect.width - unit * 2,
        unit * 2.2,
      ),
      metal,
      radius: 4,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        rect.left + unit * 1.3,
        rect.top + unit * 1.7,
        rect.width - unit * 2.6,
        unit * 1.5,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = _ink,
    );
    piece(
      Rect.fromCenter(
        center: rect.center + Offset(0, unit * 1.6),
        width: unit * 2.4,
        height: unit * 1.1,
      ),
      const Color(0xFFF5B841),
      radius: 3,
      shadow: false,
    );
  } else if (slug.contains('well')) {
    canvas.drawCircle(
      rect.center,
      unit * 2.2,
      Paint()..color = const Color(0xFF8A8175),
    );
    canvas.drawCircle(rect.center, unit * 1.4, Paint()..color = palette.water);
    piece(
      Rect.fromLTWH(
        rect.center.dx - unit * 0.3,
        rect.center.dy - unit * 3.2,
        unit * 0.6,
        unit * 2.2,
      ),
      StagePalette.orange,
      radius: 2,
    );
  } else {
    table(
      Rect.fromCenter(
        center: rect.center,
        width: unit * 4.2,
        height: unit * 2.2,
      ),
    );
    chair(rect.center + Offset(-unit * 1.4, unit * 2));
    chair(rect.center + Offset(unit * 1.4, unit * 2));
    chair(rect.center + Offset(-unit * 1.4, -unit * 2));
    chair(rect.center + Offset(unit * 1.4, -unit * 2));
    shelf(
      Rect.fromLTWH(
        rect.left + unit,
        rect.top + unit,
        math.min(rect.width * 0.4, unit * 5.2),
        unit * 1.2,
      ),
    );
    piece(
      Rect.fromLTWH(
        rect.right - unit * 2.6,
        rect.top + unit,
        unit * 1.6,
        unit * 3.4,
      ),
      StagePalette.violet,
      radius: 4,
    );
    plantPot(Offset(rect.right - unit * 1.5, rect.bottom - unit * 1.5));
  }

  if (galactic) {
    if (slug.contains('class') ||
        slug.contains('office') ||
        slug.contains('checkout') ||
        slug.contains('living')) {
      piece(
        Rect.fromLTWH(
          rect.left + unit * 0.6,
          rect.top + unit * 0.6,
          unit * 2.2,
          unit * 1.3,
        ),
        const Color(0xFF7A94A8),
        radius: 3,
      );
      canvas.drawCircle(
        Offset(rect.left + unit * 1.7, rect.top + unit * 1.25),
        unit * 0.28,
        Paint()..color = const Color(0xFFE24B8A),
      );
    }
    return;
  }
  if (sandEmpire) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(rect.left + unit * 1.5, rect.top + unit * 1.4),
        width: unit * 1.4,
        height: unit * 1.7,
      ),
      Paint()..color = const Color(0xFFC4843A),
    );
    if (slug.contains('aisle') || slug.contains('stock')) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(rect.right - unit * 1.6, rect.bottom - unit * 1.8),
          width: unit * 1.6,
          height: unit * 1.9,
        ),
        Paint()..color = const Color(0xFF8A6844),
      );
    }
    return;
  }
  if (steampunk) {
    canvas.drawCircle(
      Offset(rect.left + unit * 1.3, rect.top + unit * 1.3),
      unit * 0.42,
      Paint()..color = const Color(0xFFC4A15A),
    );
    canvas.drawCircle(
      Offset(rect.left + unit * 1.3, rect.top + unit * 1.3),
      unit * 0.18,
      Paint()..color = const Color(0xFF3A4148),
    );
    if (slug.contains('aisle') ||
        slug.contains('stock') ||
        slug.contains('basement')) {
      piece(
        Rect.fromLTWH(
          rect.right - unit * 2.6,
          rect.bottom - unit * 2.4,
          unit * 1.8,
          unit * 1.5,
        ),
        const Color(0xFF6B3E24),
        radius: 2,
      );
    }
    return;
  }
  if (!fantasy) return;
  piece(
    Rect.fromLTWH(
      rect.left + unit * 0.6,
      rect.top + unit * 0.6,
      unit * 1.8,
      unit * 1.4,
    ),
    const Color(0xFF8A5A32),
    radius: 2,
  );
  canvas.drawCircle(
    Offset(rect.left + unit * 1.5, rect.top + unit * 1.3),
    unit * 0.35,
    Paint()..color = const Color(0xFF3A2A22),
  );
  if (slug.contains('living') ||
      slug.contains('kitchen') ||
      slug.contains('hall')) {
    piece(
      Rect.fromLTWH(
        rect.right - unit * 2.8,
        rect.top + unit * 0.7,
        unit * 2.1,
        unit * 1.5,
      ),
      const Color(0xFF6B5344),
      radius: 2,
    );
    canvas.drawCircle(
      Offset(rect.right - unit * 1.75, rect.top + unit * 1.45),
      unit * 0.4,
      Paint()..color = const Color(0xFFE07A3D),
    );
  }
  if (slug.contains('stock') ||
      slug.contains('aisle') ||
      slug.contains('basement')) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(rect.right - unit * 1.6, rect.bottom - unit * 1.8),
        width: unit * 1.5,
        height: unit * 1.8,
      ),
      Paint()..color = const Color(0xFF8A5A32),
    );
  }
}

void paintInteriorLife(
  Canvas canvas,
  Rect rect,
  String slug, {
  required int seed,
  String eraStyle = 'modern',
}) {
  if (rect.width < 36 || rect.height < 36) return;
  final rng = math.Random(seed);
  final flowerColors = [
    StagePalette.coral,
    StagePalette.accent,
    StagePalette.violet,
    StagePalette.orange,
  ];

  void flower(Offset at, Color color) {
    canvas.drawCircle(
      at + const Offset(1, 1.5),
      3.2,
      Paint()..color = const Color(0x331A232C),
    );
    canvas.drawCircle(at, 2.4, Paint()..color = color);
    canvas.drawCircle(at, 1.1, Paint()..color = StagePalette.cream);
    canvas.drawLine(
      at + const Offset(0, 2),
      at + const Offset(0, 7),
      Paint()
        ..color = const Color(0xFF568E63)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );
  }

  void plant(Offset at) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: at + const Offset(0, 5), width: 8, height: 6),
        const Radius.circular(2),
      ),
      Paint()..color = StagePalette.orange,
    );
    canvas.drawCircle(at, 5.5, Paint()..color = const Color(0xFF568E63));
    canvas.drawCircle(
      at + const Offset(-3, -2),
      3.4,
      Paint()..color = const Color(0xFF79B37D),
    );
  }

  if (eraStyle == 'galactic') {
    canvas.drawCircle(
      Offset(rect.left + 12, rect.top + 14),
      4.2,
      Paint()..color = const Color(0xFF4DE0F0),
    );
    return;
  }
  plant(Offset(rect.left + 12, rect.top + 14));
  flower(
    Offset(rect.right - 14, rect.top + 16),
    flowerColors[rng.nextInt(flowerColors.length)],
  );
  flower(
    Offset(rect.right - 26, rect.top + 22),
    flowerColors[rng.nextInt(flowerColors.length)],
  );
  if (slug.contains('garden') ||
      slug.contains('yard') ||
      slug.contains('lawn') ||
      slug.contains('hall')) {
    for (var i = 0; i < 5; i++) {
      flower(
        Offset(rect.left + 16 + i * 12, rect.bottom - 18 - (i.isEven ? 0 : 6)),
        flowerColors[i % flowerColors.length],
      );
    }
  }
}
