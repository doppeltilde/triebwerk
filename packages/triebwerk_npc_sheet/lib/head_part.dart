import 'dart:typed_data';
import 'dart:ui' as ui;

import 'cel_part.dart';
import 'part_colors.dart';
import 'sheet_look.dart';

/// Face in 1024 local space. Placed so the eye line lands on master y = 235.
class HeadPart extends CelPart {
  const HeadPart();

  @override
  String get id => 'head';

  @override
  int get zOrder => 5;

  @override
  ui.Offset get anchor => const ui.Offset(512, 235);

  @override
  void paint(
    ui.Canvas canvas,
    PartColors colors, {
    double centerX = 512,
    double eyeY = 235,
    double headScale = 0.53,
    SheetAge age = SheetAge.young,
    bool male = false,
    SheetMood mood = SheetMood.neutral,
    SheetBeard beard = SheetBeard.none,
    bool showAgeLines = true,
    double ageValue = 0.5,
    bool talking = false,
  }) {
    canvas.save();
    canvas.translate(centerX, eyeY);
    canvas.scale(headScale);
    canvas.translate(-512, -530);
    if (!male && age == SheetAge.child) {
      canvas.translate(512, 530);
      canvas.scale(1.08, 0.96);
      canvas.translate(-512, -530);
    } else if (!male && age == SheetAge.senior) {
      canvas.translate(512, 530);
      canvas.scale(0.97, 1.04);
      canvas.translate(-512, -530);
    }
    if (male) {
      _paintMale(canvas, colors, beard, talking: talking);
      canvas.restore();
      return;
    }
    final face = _face();
    hardFill(canvas, face, colors.skin, colors);
    _blush(canvas, colors);
    _eyes(canvas, colors, mood);
    _nose(canvas, colors);
    _mouth(canvas, colors, mood, talking: talking);
    if (beard != SheetBeard.none) _beard(canvas, colors, beard);
    _years(canvas, colors, ageValue: ageValue, show: showAgeLines);
    canvas.restore();
  }

  void _beard(ui.Canvas canvas, PartColors colors, SheetBeard style) {
    if (style == SheetBeard.stubble) {
      final paint = ui.Paint()..color = colors.tone(colors.hair, 150);
      const spots = <ui.Offset>[
        ui.Offset(470, 720),
        ui.Offset(490, 735),
        ui.Offset(512, 748),
        ui.Offset(534, 735),
        ui.Offset(554, 720),
        ui.Offset(478, 755),
        ui.Offset(500, 770),
        ui.Offset(524, 770),
        ui.Offset(546, 755),
        ui.Offset(492, 700),
        ui.Offset(512, 696),
        ui.Offset(532, 700),
      ];
      for (final spot in spots) {
        canvas.drawCircle(spot, 3.2, paint);
      }
      return;
    }
    if (style == SheetBeard.mustache ||
        style == SheetBeard.goatee ||
        style == SheetBeard.short ||
        style == SheetBeard.full) {
      final lip = ui.Path()..moveTo(476, 698);
      cubic(lip, 492, 688, 532, 688, 548, 698);
      cubic(lip, 530, 712, 494, 712, 476, 698);
      hardFill(canvas, lip, colors.hair, colors, cool: true);
    }
    if (style == SheetBeard.goatee) {
      final chin = ui.Path()..moveTo(486, 730);
      cubic(chin, 492, 800, 532, 800, 538, 730);
      cubic(chin, 524, 748, 500, 748, 486, 730);
      hardFill(canvas, chin, colors.hair, colors, cool: true);
    }
    if (style == SheetBeard.short || style == SheetBeard.full) {
      final wide = style == SheetBeard.full;
      final jaw = ui.Path()..moveTo(wide ? 400 : 438, 710);
      cubic(
        jaw,
        wide ? 420 : 450,
        wide ? 880 : 830,
        wide ? 604 : 574,
        wide ? 880 : 830,
        wide ? 624 : 586,
        710,
      );
      cubic(
        jaw,
        wide ? 580 : 552,
        770,
        wide ? 444 : 472,
        770,
        wide ? 400 : 438,
        710,
      );
      hardFill(canvas, jaw, colors.hair, colors, cool: true);
    }
  }

  void _years(
    ui.Canvas canvas,
    PartColors colors, {
    required double ageValue,
    required bool show,
  }) {
    if (!show || ageValue <= 0.6) return;
    final brow = ui.Path()..moveTo(430, 448);
    cubic(brow, 470, 456, 554, 456, 594, 448);
    detailLine(canvas, brow, colors);
    for (final side in const [-1.0, 1.0]) {
      final line = ui.Path()..moveTo(512 + side * 42, 640);
      cubic(
        line,
        512 + side * 28,
        670,
        512 + side * 22,
        690,
        512 + side * 18,
        710,
      );
      detailLine(canvas, line, colors);
    }
    if (ageValue < 0.95) return;
    final upper = ui.Path()..moveTo(440, 420);
    cubic(upper, 480, 428, 544, 428, 584, 420);
    detailLine(canvas, upper, colors);
  }

  /// Female or male outline in head-local space. Cast shadows use this clip.
  ui.Path outline({required bool male}) => male ? _maleFace() : _face();

  ui.Path _face() {
    final path = ui.Path()..moveTo(512, 280);
    cubic(path, 640, 300, 718, 390, 702, 480);
    cubic(path, 688, 640, 610, 760, 512, 790);
    cubic(path, 414, 760, 336, 640, 322, 480);
    cubic(path, 306, 390, 384, 300, 512, 280);
    return path;
  }

  void _blush(ui.Canvas canvas, PartColors colors) {
    final paint = ui.Paint()..color = colors.tone(0xE07080, 51);
    for (final center in const [ui.Offset(385, 600), ui.Offset(639, 600)]) {
      canvas.drawOval(
        ui.Rect.fromCenter(center: center, width: 68, height: 32),
        paint,
      );
    }
  }

  void _eyes(ui.Canvas canvas, PartColors colors, SheetMood mood) {
    _eye(canvas, colors, 412, false, mood);
    _eye(canvas, colors, 612, true, mood);
  }

  void _eye(
    ui.Canvas canvas,
    PartColors colors,
    double cx,
    bool right,
    SheetMood mood,
  ) {
    final inner = right ? cx - 55 : cx + 55;
    final outer = right ? cx + 55 : cx - 55;
    final eye = ui.Path()..moveTo(outer, 530);
    cubic(eye, _c(cx, right, -34), 490, _c(cx, right, 34), 490, inner, 530);
    cubic(eye, _c(cx, right, 34), 570, _c(cx, right, -34), 570, outer, 530);
    canvas.drawPath(eye, ui.Paint()..color = colors.tone(0xFCFAF7));
    canvas.save();
    canvas.clipPath(eye);
    canvas.drawPath(
      _lidShadow(cx, right),
      ui.Paint()..color = colors.tone(0xC9C0B6),
    );
    canvas.drawPath(
      _circle(ui.Offset(cx, 530), 28),
      ui.Paint()..color = colors.tone(colors.iris),
    );
    canvas.drawPath(
      ui.Path()..addOval(
        ui.Rect.fromCenter(center: ui.Offset(cx, 516), width: 56, height: 28),
      ),
      ui.Paint()..color = colors.tone(PartColors.shade(colors.iris)),
    );
    canvas.drawPath(
      _circle(ui.Offset(cx, 530), 11),
      ui.Paint()..color = colors.tone(0x140E10),
    );
    canvas.drawPath(
      _circle(ui.Offset(cx - 12, 514), 8),
      ui.Paint()..color = colors.tone(0xFFFFFF),
    );
    canvas.drawPath(
      _circle(ui.Offset(cx + 14, 544), 3.5),
      ui.Paint()..color = colors.tone(0xFFFFFF),
    );
    canvas.restore();
    canvas.drawPath(
      _lash(cx, right),
      ui.Paint()..color = colors.tone(colors.outline),
    );
    detailLine(canvas, _lowerLash(cx, right), colors);
    canvas.drawPath(
      _brow(cx, right, mood),
      ui.Paint()..color = colors.tone(colors.outline),
    );
  }

  ui.Path _lidShadow(double cx, bool right) {
    final inner = right ? cx - 55 : cx + 55;
    final outer = right ? cx + 55 : cx - 55;
    final path = ui.Path()..moveTo(outer, 530);
    cubic(path, _c(cx, right, -34), 492, _c(cx, right, 34), 492, inner, 530);
    cubic(path, _c(cx, right, 20), 510, _c(cx, right, -20), 510, outer, 530);
    return path;
  }

  double _c(double cx, bool right, double delta) =>
      right ? cx - delta : cx + delta;

  ui.Path _lash(double cx, bool right) {
    final inner = right ? cx - 55 : cx + 55;
    final outer = right ? cx + 55 : cx - 55;
    final flick = right ? outer + 22 : outer - 22;
    final path = ui.Path()..moveTo(inner, 532);
    cubic(path, _c(cx, right, -20), 482, _c(cx, right, 20), 482, outer, 526);
    cubic(
      path,
      right ? outer + 8 : outer - 8,
      516,
      right ? outer + 16 : outer - 16,
      506,
      flick,
      500,
    );
    cubic(
      path,
      right ? outer + 6 : outer - 6,
      522,
      _c(cx, right, 10),
      512,
      cx,
      503,
    );
    cubic(
      path,
      _c(cx, right, -16),
      508,
      right ? inner + 8 : inner - 8,
      522,
      inner,
      532,
    );
    return path;
  }

  ui.Path _lowerLash(double cx, bool right) {
    final outer = right ? cx + 55 : cx - 55;
    final path = ui.Path()..moveTo(cx, 552);
    cubic(path, _c(cx, right, 16), 562, _c(cx, right, 36), 556, outer, 534);
    return path;
  }

  ui.Path _brow(double cx, bool right, SheetMood mood) {
    final (innerDy, outerDy) = switch (mood) {
      SheetMood.happy => (0.0, -12.0),
      SheetMood.sad => (10.0, 6.0),
      SheetMood.angry => (12.0, -6.0),
      SheetMood.surprised => (-14.0, -14.0),
      SheetMood.tired => (4.0, 12.0),
      SheetMood.neutral => (0.0, 0.0),
    };
    final inner = right ? cx - 42 : cx + 42;
    final outer = right ? cx + 58 : cx - 58;
    final path = ui.Path()..moveTo(inner, 470 + innerDy);
    cubic(
      path,
      _c(cx, right, -10),
      456 + innerDy,
      _c(cx, right, 28),
      454 + outerDy,
      outer,
      466 + outerDy,
    );
    cubic(
      path,
      _c(cx, right, 24),
      474 + outerDy,
      _c(cx, right, -8),
      476 + innerDy,
      inner,
      476 + innerDy,
    );
    return path;
  }

  void _nose(ui.Canvas canvas, PartColors colors) {
    final tip = ui.Path()..moveTo(494, 628);
    cubic(tip, 500, 618, 524, 618, 530, 628);
    cubic(tip, 524, 642, 500, 642, 494, 628);
    canvas.drawPath(tip, ui.Paint()..color = colors.tone(colors.skin));
    final paint = ui.Paint()..color = colors.tone(colors.outline);
    canvas.drawPath(_nostril(502), paint);
    canvas.drawPath(_nostril(522), paint);
    canvas.drawPath(
      _circle(const ui.Offset(508, 624), 2.5),
      ui.Paint()..color = colors.tone(0xFFFFFF),
    );
  }

  ui.Path _nostril(double x) {
    final path = ui.Path()..moveTo(x - 4, 632);
    cubic(path, x - 6, 638, x + 2, 640, x + 4, 634);
    cubic(path, x + 2, 630, x - 2, 630, x - 4, 632);
    return path;
  }

  void _mouth(
    ui.Canvas canvas,
    PartColors colors,
    SheetMood mood, {
    bool talking = false,
  }) {
    final lift = switch (mood) {
      SheetMood.happy => -16.0,
      SheetMood.sad => 12.0,
      SheetMood.angry => 8.0,
      SheetMood.tired => 6.0,
      _ => 0.0,
    };
    final open = talking || mood == SheetMood.surprised;
    final upper = ui.Path()..moveTo(466, 705 + lift);
    cubic(upper, 492, 692, 532, 692, 558, 705 + lift);
    cubic(upper, 532, 712, 492, 712, 466, 705 + lift);
    final lower = ui.Path()..moveTo(466, 708 + lift);
    cubic(lower, 492, open ? 760 : 734, 532, open ? 760 : 734, 558, 708 + lift);
    cubic(lower, 532, 716 + lift * 0.3, 492, 716 + lift * 0.3, 466, 708 + lift);
    hardFill(canvas, upper, PartColors.shade(colors.skin, warm: true), colors);
    hardFill(
      canvas,
      lower,
      PartColors.mix(colors.skin, 0xFFFFFF, 0.18),
      colors,
    );
    final gloss = ui.Path()..moveTo(486, 718);
    cubic(gloss, 500, 712, 524, 712, 534, 720);
    cubic(gloss, 518, 724, 498, 724, 486, 718);
    canvas.drawPath(gloss, ui.Paint()..color = colors.tone(0xFFFFFF));
    final part = ui.Path()..moveTo(466, 707);
    cubic(part, 492, 714, 532, 714, 558, 707);
    if (!open) {
      canvas.drawPath(
        part,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = ui.StrokeCap.round
          ..color = colors.tone(colors.outline),
      );
      return;
    }
    final cavity = ui.Path()..moveTo(486, 712);
    cubic(cavity, 498, 704, 526, 704, 538, 712);
    cubic(cavity, 526, 752, 498, 752, 486, 712);
    canvas.drawPath(cavity, ui.Paint()..color = colors.tone(0x3A141C));
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromCenter(
          center: const ui.Offset(512, 718),
          width: 36,
          height: 8,
        ),
        const ui.Radius.circular(2),
      ),
      ui.Paint()..color = colors.tone(0xF3EEE8),
    );
  }

  ui.Path _circle(ui.Offset center, double radius) {
    const k = 0.5522847498;
    final c = radius * k;
    final path = ui.Path()..moveTo(center.dx, center.dy - radius);
    cubic(
      path,
      center.dx + c,
      center.dy - radius,
      center.dx + radius,
      center.dy - c,
      center.dx + radius,
      center.dy,
    );
    cubic(
      path,
      center.dx + radius,
      center.dy + c,
      center.dx + c,
      center.dy + radius,
      center.dx,
      center.dy + radius,
    );
    cubic(
      path,
      center.dx - c,
      center.dy + radius,
      center.dx - radius,
      center.dy + c,
      center.dx - radius,
      center.dy,
    );
    cubic(
      path,
      center.dx - radius,
      center.dy - c,
      center.dx - c,
      center.dy - radius,
      center.dx,
      center.dy - radius,
    );
    return path;
  }

  void _paintMale(
    ui.Canvas canvas,
    PartColors colors,
    SheetBeard beard, {
    bool talking = false,
  }) {
    final face = _maleFace();
    hardFill(canvas, _maleEar(false), colors.skin, colors);
    hardFill(canvas, _maleEar(true), colors.skin, colors);
    hardFill(canvas, face, colors.skin, colors);
    canvas.save();
    canvas.clipPath(face);
    canvas.drawPath(
      _maleJaw(),
      ui.Paint()..color = colors.tone(colors.skinShadow),
    );
    canvas.drawPath(
      _mirrorLocal(_maleJaw()),
      ui.Paint()..color = colors.tone(colors.skinShadow),
    );
    canvas.drawPath(
      _maleHollow(),
      ui.Paint()..color = colors.tone(colors.skinShadow),
    );
    canvas.drawPath(
      _mirrorLocal(_maleHollow()),
      ui.Paint()..color = colors.tone(colors.skinShadow),
    );
    canvas.drawPath(
      _maleRidge(false),
      ui.Paint()..color = colors.tone(colors.skinShadow),
    );
    canvas.drawPath(
      _maleRidge(true),
      ui.Paint()..color = colors.tone(colors.skinShadow),
    );
    canvas.restore();
    _maleEye(canvas, colors, 408, false);
    _maleEye(canvas, colors, 616, true);
    _maleNose(canvas, colors);
    _maleMouth(canvas, colors, open: talking);
    if (beard == SheetBeard.stubble) {
      _stubble(canvas, colors);
    } else if (beard != SheetBeard.none) {
      hardFill(canvas, _maleBeard(), colors.hair, colors, cool: true);
    }
  }

  ui.Path _maleFace() {
    final path = ui.Path()..moveTo(512, 275);
    cubic(path, 650, 292, 728, 380, 724, 470);
    cubic(path, 722, 580, 716, 670, 690, 730);
    cubic(path, 672, 772, 610, 812, 540, 812);
    cubic(path, 528, 813, 496, 813, 484, 812);
    cubic(path, 414, 812, 352, 772, 334, 730);
    cubic(path, 308, 670, 302, 580, 300, 470);
    cubic(path, 296, 380, 374, 292, 512, 275);
    return path;
  }

  ui.Path _maleEar(bool right) {
    final path = ui.Path()..moveTo(718, 482);
    cubic(path, 734, 462, 768, 478, 772, 546);
    cubic(path, 776, 598, 752, 646, 724, 658);
    cubic(path, 706, 644, 700, 576, 706, 518);
    cubic(path, 702, 496, 706, 484, 718, 482);
    return right ? _mirrorLocal(path) : path;
  }

  ui.Path _maleJaw() {
    final path = ui.Path()..moveTo(674, 742);
    cubic(path, 656, 778, 600, 806, 548, 804);
    cubic(path, 592, 790, 644, 760, 662, 734);
    cubic(path, 668, 736, 670, 744, 674, 742);
    return path;
  }

  ui.Path _maleHollow() {
    final path = ui.Path()..moveTo(700, 560);
    cubic(path, 716, 620, 704, 690, 668, 728);
    cubic(path, 684, 680, 690, 610, 684, 552);
    cubic(path, 690, 554, 694, 556, 700, 560);
    return path;
  }

  ui.Path _maleRidge(bool right) {
    final path = right
        ? (ui.Path()..moveTo(570, 490))
        : (ui.Path()..moveTo(454, 490));
    if (right) {
      cubic(path, 604, 498, 640, 500, 672, 496);
      cubic(path, 638, 516, 602, 512, 570, 502);
      cubic(path, 572, 496, 570, 492, 570, 490);
    } else {
      cubic(path, 420, 498, 384, 500, 352, 496);
      cubic(path, 386, 516, 422, 512, 454, 502);
      cubic(path, 452, 496, 454, 492, 454, 490);
    }
    return path;
  }

  void _maleEye(ui.Canvas canvas, PartColors colors, double cx, bool right) {
    final outer = right ? cx + 50 : cx - 50;
    final inner = right ? cx - 50 : cx + 50;
    final eye = ui.Path()..moveTo(outer, 530);
    cubic(eye, _c(cx, right, -32), 498, _c(cx, right, 32), 498, inner, 530);
    cubic(eye, _c(cx, right, 32), 562, _c(cx, right, -32), 562, outer, 530);
    canvas.drawPath(eye, ui.Paint()..color = colors.tone(0xFCFAF7));
    canvas.save();
    canvas.clipPath(eye);
    canvas.drawPath(
      _circle(ui.Offset(cx, 530), 26),
      ui.Paint()..color = colors.tone(colors.iris),
    );
    canvas.drawPath(
      _circle(ui.Offset(cx, 530), 11),
      ui.Paint()..color = colors.tone(0x140E10),
    );
    canvas.restore();
    detailLine(canvas, _maleCrease(right), colors);
    canvas.drawPath(
      _maleLash(cx, right),
      ui.Paint()..color = colors.tone(colors.outline),
    );
    canvas.drawPath(
      _maleBrow(right),
      ui.Paint()..color = colors.tone(colors.outline),
    );
  }

  ui.Path _maleCrease(bool right) {
    final path = right
        ? (ui.Path()..moveTo(656, 516))
        : (ui.Path()..moveTo(368, 516));
    if (right) {
      cubic(path, 634, 490, 594, 490, 574, 514);
    } else {
      cubic(path, 390, 490, 430, 490, 450, 514);
    }
    return path;
  }

  ui.Path _maleLash(double cx, bool right) {
    final outer = right ? cx + 50 : cx - 50;
    final inner = right ? cx - 50 : cx + 50;
    final path = ui.Path()..moveTo(outer, 528);
    cubic(path, _c(cx, right, -32), 496, _c(cx, right, 32), 496, inner, 528);
    cubic(path, _c(cx, right, 32), 500, _c(cx, right, -32), 500, outer, 532);
    cubic(path, _c(cx, right, -20), 530, _c(cx, right, 20), 530, outer, 528);
    return path;
  }

  ui.Path _maleBrow(bool right) {
    final path = right
        ? (ui.Path()..moveTo(566, 477))
        : (ui.Path()..moveTo(458, 477));
    if (right) {
      cubic(path, 604, 473, 644, 472, 678, 480);
      cubic(path, 644, 482, 604, 488, 566, 491);
      cubic(path, 566, 484, 566, 478, 566, 477);
    } else {
      cubic(path, 420, 473, 380, 472, 346, 480);
      cubic(path, 380, 482, 420, 488, 458, 491);
      cubic(path, 458, 484, 458, 478, 458, 477);
    }
    return path;
  }

  void _maleNose(ui.Canvas canvas, PartColors colors) {
    final ball = ui.Path()..moveTo(486, 626);
    cubic(ball, 492, 612, 532, 612, 538, 626);
    cubic(ball, 546, 644, 534, 660, 520, 662);
    cubic(ball, 512, 664, 504, 664, 496, 662);
    cubic(ball, 482, 660, 478, 644, 486, 626);
    hardFill(canvas, ball, colors.skin, colors);
    for (final row in const [
      [498.0, 500.0, 494.0, 548.0, 490.0, 592.0, 486.0, 628.0],
      [526.0, 500.0, 530.0, 548.0, 534.0, 592.0, 538.0, 628.0],
    ]) {
      final line = ui.Path()..moveTo(row[0], row[1]);
      cubic(line, row[2], row[3], row[4], row[5], row[6], row[7]);
      detailLine(canvas, line, colors);
    }
    canvas.drawPath(
      _nostrilWing(false),
      ui.Paint()..color = colors.tone(colors.outline),
    );
    canvas.drawPath(
      _nostrilWing(true),
      ui.Paint()..color = colors.tone(colors.outline),
    );
  }

  ui.Path _nostrilWing(bool right) {
    final path = right
        ? (ui.Path()..moveTo(528, 644))
        : (ui.Path()..moveTo(496, 644));
    if (right) {
      cubic(path, 540, 648, 542, 658, 528, 660);
      cubic(path, 524, 654, 524, 648, 528, 644);
    } else {
      cubic(path, 484, 648, 482, 658, 496, 660);
      cubic(path, 500, 654, 500, 648, 496, 644);
    }
    return path;
  }

  void _maleMouth(ui.Canvas canvas, PartColors colors, {bool open = false}) {
    final upper = ui.Path()..moveTo(464, 722);
    cubic(upper, 488, 714, 536, 714, 560, 722);
    cubic(upper, 536, 724, 488, 724, 464, 722);
    final lower = ui.Path()..moveTo(464, 722);
    cubic(lower, 488, open ? 758 : 728, 536, open ? 758 : 728, 560, 722);
    cubic(lower, 536, open ? 748 : 736, 488, open ? 748 : 736, 464, 722);
    hardFill(canvas, upper, PartColors.shade(colors.skin, warm: true), colors);
    hardFill(canvas, lower, colors.skin, colors);
    if (open) {
      final cavity = ui.Path()..moveTo(484, 726);
      cubic(cavity, 498, 718, 526, 718, 540, 726);
      cubic(cavity, 526, 750, 498, 750, 484, 726);
      canvas.drawPath(cavity, ui.Paint()..color = colors.tone(0x3A141C));
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromCenter(
            center: const ui.Offset(512, 732),
            width: 34,
            height: 8,
          ),
          const ui.Radius.circular(2),
        ),
        ui.Paint()..color = colors.tone(0xF3EEE8),
      );
    } else {
      final part = ui.Path()..moveTo(468, 723);
      cubic(part, 496, 726, 528, 726, 556, 723);
      canvas.drawPath(
        part,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = ui.StrokeCap.round
          ..color = colors.tone(colors.outline),
      );
    }
    detailLine(canvas, _corner(false), colors);
    detailLine(canvas, _corner(true), colors);
  }

  ui.Path _corner(bool right) {
    final path = right
        ? (ui.Path()..moveTo(564, 718))
        : (ui.Path()..moveTo(460, 718));
    if (right) {
      cubic(path, 568, 722, 568, 726, 560, 730);
    } else {
      cubic(path, 456, 722, 456, 726, 464, 730);
    }
    return path;
  }

  ui.Path _maleBeard() {
    final path = ui.Path()..moveTo(688, 650);
    cubic(path, 706, 720, 680, 800, 600, 836);
    cubic(path, 556, 862, 468, 862, 424, 836);
    cubic(path, 344, 800, 318, 720, 336, 650);
    cubic(path, 390, 710, 450, 748, 512, 752);
    cubic(path, 574, 748, 634, 710, 688, 650);
    return path;
  }

  void _stubble(ui.Canvas canvas, PartColors colors) {
    final paint = ui.Paint()..color = colors.tone(colors.hair);
    const spots = <ui.Offset>[
      ui.Offset(430, 730),
      ui.Offset(470, 760),
      ui.Offset(512, 790),
      ui.Offset(554, 760),
      ui.Offset(594, 730),
      ui.Offset(450, 800),
      ui.Offset(512, 820),
      ui.Offset(574, 800),
    ];
    for (final spot in spots) {
      canvas.drawCircle(spot, 3, paint);
    }
  }

  ui.Path _mirrorLocal(ui.Path path) {
    final matrix = Float64List(16);
    matrix[0] = -1;
    matrix[5] = 1;
    matrix[10] = 1;
    matrix[15] = 1;
    matrix[12] = 1024;
    return path.transform(matrix);
  }
}
