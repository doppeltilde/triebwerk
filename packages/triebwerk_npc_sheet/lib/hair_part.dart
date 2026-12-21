import 'dart:typed_data';
import 'dart:ui' as ui;

import 'cel_part.dart';
import 'head_part.dart';
import 'part_colors.dart';
import 'sheet_look.dart';

/// Back hair and front hair share one head transform.
class HairPart extends CelPart {
  const HairPart();

  @override
  String get id => 'hair';

  @override
  int get zOrder => 0;

  @override
  ui.Offset get anchor => const ui.Offset(512, 220);

  void paintBack(
    ui.Canvas canvas,
    PartColors colors,
    SheetLook look, {
    required double centerX,
    required double eyeY,
  }) {
    final back = _back(look.hair);
    if (back == null) return;
    _placed(canvas, look, centerX, eyeY, () {
      hardFill(canvas, back, colors.hair, colors, cool: true);
    });
  }

  void paintFront(
    ui.Canvas canvas,
    PartColors colors,
    SheetLook look, {
    required double centerX,
    required double eyeY,
  }) {
    final front = _front(look.hair);
    if (front.isEmpty) return;
    _placed(canvas, look, centerX, eyeY, () {
      canvas.save();
      if (look.hairClip) {
        canvas.clipPath(_faceClip());
      }
      _castOnFace(canvas, colors, look, front);
      var clip = ui.Path();
      for (final path in front) {
        hardFill(canvas, path, colors.hair, colors, cool: true);
        clip = ui.Path.combine(ui.PathOperation.union, clip, path);
      }
      if (look.showForeheadGloss) {
        final sheen = ui.Path.combine(
          ui.PathOperation.intersect,
          _sheen(),
          clip,
        );
        canvas.drawPath(
          sheen,
          ui.Paint()..color = colors.tone(colors.hairSheen),
        );
      }
      canvas.restore();
    });
  }

  /// Face, then these shadows, then the hair. Each shadow is the hair path
  /// shifted down-right, with the hair itself removed, so it stays on the edge.
  void _castOnFace(
    ui.Canvas canvas,
    PartColors colors,
    SheetLook look,
    List<ui.Path> front,
  ) {
    if (look.male || front.isEmpty) return;
    if (look.hair != SheetHair.long && look.hair != SheetHair.bob) return;
    canvas.save();
    canvas.clipPath(const HeadPart().outline(male: false));
    if (look.showBangsShadow) {
      _cast(canvas, front.first, colors, limitY: 434);
    }
    for (final lock in front.skip(1)) {
      _cast(canvas, lock, colors);
    }
    canvas.restore();
  }

  void _cast(
    ui.Canvas canvas,
    ui.Path parent,
    PartColors colors, {
    double? limitY,
  }) {
    var shift = const ui.Offset(18, 14);
    final reach = shift.distance;
    if (reach > 14) shift = shift * (14 / reach);
    if (limitY != null) {
      final room = limitY - parent.getBounds().bottom;
      if (room <= 0) return;
      if (shift.dy > room) shift = shift * (room / shift.dy);
    }
    final shadow = ui.Path.combine(
      ui.PathOperation.difference,
      parent.shift(shift),
      parent,
    );
    final darker = PartColors.mix(colors.skin, 0x000000, 0.20);
    final warmer = PartColors.mix(darker, 0xA24A32, 0.28);
    canvas.drawPath(shadow, ui.Paint()..color = colors.tone(warmer));
  }

  /// Optional debug clip. Off unless [SheetLook.hairClip] is set.
  ui.Path _faceClip() {
    final path = ui.Path()..moveTo(512, 250);
    cubic(path, 700, 270, 760, 420, 700, 620);
    cubic(path, 640, 820, 384, 820, 324, 620);
    cubic(path, 264, 420, 324, 270, 512, 250);
    return path;
  }

  void _placed(
    ui.Canvas canvas,
    SheetLook look,
    double centerX,
    double eyeY,
    void Function() draw,
  ) {
    canvas.save();
    canvas.translate(centerX, eyeY);
    canvas.scale(look.headScale);
    canvas.translate(-512, -530);
    draw();
    canvas.restore();
  }

  @override
  void paint(ui.Canvas canvas, PartColors colors) {}

  ui.Path? _back(SheetHair style) => switch (style) {
    SheetHair.long => _rows(_long),
    SheetHair.bob => _rows(_bob),
    SheetHair.crop => _rows(_crop),
    SheetHair.sideSwept || SheetHair.buzz || SheetHair.balding => null,
  };

  List<ui.Path> _front(SheetHair style) => switch (style) {
    SheetHair.long ||
    SheetHair.bob => [_rows(_bangs), _rows(_lock), _mirror(_rows(_lock))],
    SheetHair.crop => [_cropFront()],
    SheetHair.sideSwept => [_rows(_sideSwept)],
    SheetHair.buzz => [_rows(_buzz)],
    SheetHair.balding => [
      _rows(_temple),
      _mirror(_rows(_temple)),
      _rows(_tuft),
    ],
  };

  ui.Path _cropFront() {
    var path = _rows(_cropFringe);
    path = ui.Path.combine(ui.PathOperation.union, path, _rows(_cropSide));
    path = ui.Path.combine(
      ui.PathOperation.union,
      path,
      _mirror(_rows(_cropSide)),
    );
    return path;
  }

  ui.Path _rows(List<List<double>> rows) {
    final path = ui.Path()..moveTo(rows.first[0], rows.first[1]);
    for (final row in rows) {
      cubic(path, row[2], row[3], row[4], row[5], row[6], row[7]);
    }
    return path;
  }

  ui.Path _mirror(ui.Path path) {
    final matrix = Float64List(16);
    matrix[0] = -1;
    matrix[5] = 1;
    matrix[10] = 1;
    matrix[15] = 1;
    matrix[12] = 1024;
    return path.transform(matrix);
  }

  ui.Path _sheen() {
    final path = ui.Path()..moveTo(430, 248);
    cubic(path, 470, 214, 560, 206, 650, 250);
    cubic(path, 560, 276, 480, 286, 420, 268);
    cubic(path, 450, 258, 440, 252, 430, 248);
    return path;
  }
}

const _long = [
  [512.0, 220.0, 630.0, 200.0, 730.0, 300.0, 770.0, 460.0],
  [770.0, 460.0, 810.0, 660.0, 890.0, 820.0, 861.0, 973.0],
  [861.0, 973.0, 868.0, 1060.0, 868.0, 1160.0, 864.0, 1240.0],
  [864.0, 1240.0, 862.0, 1340.0, 858.0, 1440.0, 850.0, 1520.0],
  [850.0, 1520.0, 846.0, 1600.0, 700.0, 1671.0, 512.0, 1671.0],
  [512.0, 1671.0, 324.0, 1671.0, 178.0, 1600.0, 174.0, 1520.0],
  [174.0, 1520.0, 166.0, 1440.0, 162.0, 1340.0, 160.0, 1240.0],
  [160.0, 1240.0, 156.0, 1160.0, 156.0, 1060.0, 163.0, 973.0],
  [163.0, 973.0, 134.0, 820.0, 214.0, 660.0, 254.0, 460.0],
  [254.0, 460.0, 294.0, 300.0, 394.0, 200.0, 512.0, 220.0],
];

const _bob = [
  [512.0, 220.0, 630.0, 200.0, 730.0, 300.0, 770.0, 460.0],
  [770.0, 460.0, 820.0, 640.0, 860.0, 780.0, 845.0, 893.0],
  [845.0, 893.0, 760.0, 914.0, 620.0, 922.0, 512.0, 922.0],
  [512.0, 922.0, 404.0, 922.0, 264.0, 914.0, 179.0, 893.0],
  [179.0, 893.0, 164.0, 780.0, 204.0, 640.0, 254.0, 460.0],
  [254.0, 460.0, 294.0, 300.0, 394.0, 200.0, 512.0, 220.0],
];

const _crop = [
  [512.0, 214.0, 620.0, 196.0, 730.0, 280.0, 768.0, 400.0],
  [768.0, 400.0, 786.0, 500.0, 750.0, 620.0, 690.0, 700.0],
  [690.0, 700.0, 630.0, 736.0, 570.0, 748.0, 512.0, 748.0],
  [512.0, 748.0, 454.0, 748.0, 394.0, 736.0, 334.0, 700.0],
  [334.0, 700.0, 274.0, 620.0, 238.0, 500.0, 256.0, 400.0],
  [256.0, 400.0, 294.0, 280.0, 404.0, 196.0, 512.0, 214.0],
];

const _cropSide = [
  [640.0, 250.0, 720.0, 270.0, 790.0, 340.0, 760.0, 430.0],
  [760.0, 430.0, 740.0, 470.0, 690.0, 460.0, 660.0, 400.0],
  [660.0, 400.0, 640.0, 340.0, 620.0, 280.0, 640.0, 250.0],
];

const _bangs = [
  [470.0, 262.0, 530.0, 228.0, 590.0, 230.0, 640.0, 248.0],
  [640.0, 248.0, 676.0, 286.0, 708.0, 324.0, 696.0, 352.0],
  [696.0, 352.0, 650.0, 392.0, 540.0, 418.0, 420.0, 400.0],
  [420.0, 400.0, 370.0, 392.0, 330.0, 372.0, 338.0, 360.0],
  [338.0, 360.0, 352.0, 348.0, 390.0, 320.0, 430.0, 300.0],
  [430.0, 300.0, 448.0, 284.0, 460.0, 270.0, 470.0, 262.0],
];

const _lock = [
  [332.0, 400.0, 300.0, 470.0, 286.0, 560.0, 304.0, 660.0],
  [304.0, 660.0, 316.0, 720.0, 340.0, 750.0, 360.0, 700.0],
  [360.0, 700.0, 372.0, 600.0, 360.0, 480.0, 332.0, 400.0],
];

const _cropFringe = [
  [400.0, 300.0, 450.0, 250.0, 580.0, 248.0, 640.0, 300.0],
  [640.0, 300.0, 670.0, 360.0, 660.0, 420.0, 600.0, 448.0],
  [600.0, 448.0, 540.0, 460.0, 480.0, 458.0, 420.0, 440.0],
  [420.0, 440.0, 380.0, 400.0, 370.0, 340.0, 400.0, 300.0],
];

const _sideSwept = [
  [400.0, 320.0, 430.0, 230.0, 620.0, 210.0, 700.0, 300.0],
  [700.0, 300.0, 760.0, 380.0, 740.0, 470.0, 680.0, 510.0],
  [680.0, 510.0, 620.0, 470.0, 520.0, 430.0, 460.0, 400.0],
  [460.0, 400.0, 400.0, 380.0, 370.0, 350.0, 400.0, 320.0],
];

const _buzz = [
  [512.0, 230.0, 620.0, 220.0, 700.0, 280.0, 710.0, 380.0],
  [710.0, 380.0, 690.0, 420.0, 640.0, 400.0, 512.0, 390.0],
  [512.0, 390.0, 384.0, 400.0, 334.0, 420.0, 314.0, 380.0],
  [314.0, 380.0, 324.0, 280.0, 404.0, 220.0, 512.0, 230.0],
];

const _temple = [
  [690.0, 340.0, 730.0, 380.0, 740.0, 460.0, 700.0, 540.0],
  [700.0, 540.0, 670.0, 500.0, 660.0, 420.0, 690.0, 340.0],
];

const _tuft = [
  [512.0, 250.0, 560.0, 240.0, 580.0, 280.0, 560.0, 320.0],
  [560.0, 320.0, 540.0, 340.0, 490.0, 330.0, 470.0, 300.0],
  [470.0, 300.0, 460.0, 270.0, 470.0, 248.0, 512.0, 250.0],
];
