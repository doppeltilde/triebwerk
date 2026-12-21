import 'dart:ui' as ui;

import 'body_frame.dart';
import 'part_colors.dart';
import 'sheet_look.dart';

/// Cloth in the same head units as the body.
/// Drawn after the skin so it covers what it should cover.
/// A male body never keeps a dress, gown, or ao dai.
void paintClothes(
  ui.Canvas canvas,
  BodyFrame frame,
  PartColors colors, {
  required SheetClothes clothes,
  SheetAge age = SheetAge.adult,
}) {
  switch (_resolve(frame, clothes, age)) {
    case SheetClothes.dress:
      _dress(canvas, frame, colors);
    case SheetClothes.gown:
      _gown(canvas, frame, colors);
    case SheetClothes.tunic:
      _tunic(canvas, frame, colors, age);
    case SheetClothes.smock:
      _smock(canvas, frame, colors);
    case SheetClothes.shirt:
      _shirt(canvas, frame, colors);
    case SheetClothes.jacket:
      _jacket(canvas, frame, colors);
    case SheetClothes.uniform:
      _uniform(canvas, frame, colors);
    case SheetClothes.robe:
      _robe(canvas, frame, colors);
    case SheetClothes.kimono:
      _kimono(canvas, frame, colors);
    case SheetClothes.dashiki:
      _dashiki(canvas, frame, colors);
    case SheetClothes.aoDai:
      _aoDai(canvas, frame, colors);
    case SheetClothes.poncho:
      _poncho(canvas, frame, colors);
  }
}

/// Women-only cuts become a tunic on a man. Children wear a smock.
SheetClothes _resolve(BodyFrame frame, SheetClothes clothes, SheetAge age) {
  if (age == SheetAge.child) return SheetClothes.smock;
  final male = frame.gender >= 0.5;
  if (!male) return clothes;
  return switch (clothes) {
    SheetClothes.dress ||
    SheetClothes.gown ||
    SheetClothes.aoDai => SheetClothes.tunic,
    _ => clothes,
  };
}

void _dress(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  final dress = _cloth(frame, _dressShape);
  _fill(canvas, dress, colors, colors.suit);
  _ink(canvas, dress, colors, 2.8);
  _ink(canvas, _cloth(frame, _dressFold), colors, 1.4, 160);
}

void _fill(ui.Canvas canvas, ui.Path path, PartColors colors, int rgb) {
  final bounds = path.getBounds();
  final light = PartColors.mix(rgb, 0xFFFFFF, 0.12);
  final shadow = PartColors.shade(rgb);
  canvas.drawPath(
    path,
    ui.Paint()
      ..shader = ui.Gradient.linear(
        ui.Offset(bounds.left, bounds.top),
        ui.Offset(bounds.right, bounds.bottom),
        [colors.tone(light), colors.tone(rgb), colors.tone(shadow)],
        const [0, 0.45, 1],
      ),
  );
}

void _ink(
  ui.Canvas canvas,
  ui.Path path,
  PartColors colors,
  double width, [
  int alpha = 255,
]) {
  canvas.drawPath(
    path,
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = ui.StrokeJoin.round
      ..strokeCap = ui.StrokeCap.round
      ..color = colors.tone(colors.outline, alpha),
  );
}

/// Men sit lower and a little wider. Women stay on the authored rows.
ui.Path _cloth(BodyFrame frame, List<List<double>> rows) {
  final dx = frame.g(1.0, 1.12);
  final dy = frame.g(0.0, 0.36);
  return segsOf(frame, [
    for (final row in rows)
      [
        for (var i = 0; i < row.length; i++)
          i.isEven ? row[i] * dx : row[i] + dy,
      ],
  ]);
}

const _dressShape = [
  [-0.12, 1.48, -0.04, 1.62, 0.04, 1.62, 0.12, 1.48],
  [0.12, 1.48, 0.28, 1.40, 0.48, 1.50, 0.52, 1.72],
  [0.52, 1.72, 0.50, 2.20, 0.54, 2.75, 0.66, 3.22],
  [0.66, 3.22, 0.70, 3.50, 0.62, 3.74, 0.42, 3.80],
  [0.42, 3.80, 0.14, 3.84, -0.14, 3.84, -0.42, 3.80],
  [-0.42, 3.80, -0.62, 3.74, -0.70, 3.50, -0.66, 3.22],
  [-0.66, 3.22, -0.54, 2.75, -0.50, 2.20, -0.52, 1.72],
  [-0.52, 1.72, -0.48, 1.50, -0.28, 1.40, -0.12, 1.48],
];

const _dressFold = [
  [0.00, 1.64, 0.02, 2.20, -0.02, 2.90, 0.00, 3.70],
];

void _gown(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  _sleeves(canvas, frame, colors, 1.42, 2.35, 0.20, 0.14);
  final gown = _rows(
    frame,
    _shell(neck: 0.14, shoulder: 0.52, hem: 0.78, top: 1.18, hemY: 5.55),
  );
  _fill(canvas, gown, colors, colors.suit);
  _ink(canvas, gown, colors, 2.6);
  _belt(canvas, frame, colors, 2.55);
}

void _tunic(
  ui.Canvas canvas,
  BodyFrame frame,
  PartColors colors,
  SheetAge age,
) {
  final hem = age == SheetAge.teen ? 3.35 : 3.75;
  if (frame.gender >= 0.5) _trousers(canvas, frame, colors);
  _sleeves(canvas, frame, colors, 1.40, 2.40, 0.24, 0.16);
  final body = _fittedTorso(frame, hemY: hem);
  _fill(canvas, body, colors, colors.suit);
  _ink(canvas, body, colors, 2.6);
  _belt(canvas, frame, colors, 2.45);
}

void _smock(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  if (frame.gender >= 0.5) _shorts(canvas, frame, colors);
  _sleeves(canvas, frame, colors, 1.38, 1.85, 0.16, 0.12);
  final body = _fittedTorso(frame, hemY: 3.05);
  _fill(canvas, body, colors, colors.suit);
  _ink(canvas, body, colors, 2.4);
}

void _shirt(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  if (frame.gender >= 0.5) {
    _trousers(canvas, frame, colors);
  } else {
    _skirt(canvas, frame, colors, 4.35);
  }
  _sleeves(canvas, frame, colors, 1.40, 2.55, 0.22, 0.15);
  final body = _fittedTorso(frame, hemY: 3.70);
  _fill(canvas, body, colors, colors.suit);
  _ink(canvas, body, colors, 2.4);
  _collar(canvas, frame, colors);
}

void _jacket(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  _trousers(canvas, frame, colors);
  _sleeves(canvas, frame, colors, 1.38, 2.70, 0.24, 0.16);
  final body = _fittedTorso(frame, hemY: 3.75);
  _fill(canvas, body, colors, colors.suit);
  _ink(canvas, body, colors, 2.6);
  _lapel(canvas, frame, colors);
}

void _uniform(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  _trousers(canvas, frame, colors);
  _sleeves(canvas, frame, colors, 1.36, 2.65, 0.18, 0.12);
  final body = _fittedTorso(frame, hemY: 3.75);
  _fill(canvas, body, colors, colors.suit);
  _ink(canvas, body, colors, 2.6);
  _belt(canvas, frame, colors, 2.50);
  _ink(canvas, _rows(frame, _stripe), colors, 2.2);
}

void _robe(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  _sleeves(canvas, frame, colors, 1.40, 2.85, 0.26, 0.18);
  final hem = frame.g(5.70, 6.35);
  final body = _fittedTorso(frame, hemY: hem, hemPad: 0.08);
  _fill(canvas, body, colors, colors.suit);
  _ink(canvas, body, colors, 2.6);
  _ink(canvas, _rows(frame, _robeFront), colors, 1.6, 180);
  _belt(canvas, frame, colors, 2.60);
}

void _kimono(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  final hem = frame.g(5.60, 6.20);
  _wideSleeves(canvas, frame, colors);
  final body = _rows(
    frame,
    _shell(
      neck: 0.13,
      shoulder: 0.50,
      hem: 0.62,
      top: 1.20,
      hemY: hem,
      neckDrop: 0.10,
    ),
  );
  _fill(canvas, body, colors, colors.suit);
  _ink(canvas, body, colors, 2.6);
  _ink(canvas, _rows(frame, _wrap), colors, 2.0);
  _obi(canvas, frame, colors);
}

void _dashiki(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  if (frame.gender >= 0.5) _trousers(canvas, frame, colors);
  _sleeves(canvas, frame, colors, 1.38, 1.95, 0.22, 0.16);
  final body = _rows(
    frame,
    _shell(
      neck: 0.12,
      shoulder: 0.64,
      hem: 0.58,
      top: 1.18,
      hemY: 3.70,
      neckDrop: 0.04,
    ),
  );
  _fill(canvas, body, colors, colors.suit);
  _ink(canvas, body, colors, 2.6);
  _neckring(canvas, frame, colors);
}

void _aoDai(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  _trousers(
    canvas,
    frame,
    colors,
    rgb: PartColors.mix(colors.suit, 0xFFFFFF, 0.35),
  );
  _sleeves(canvas, frame, colors, 1.40, 2.40, 0.14, 0.10);
  final body = _rows(
    frame,
    _shell(
      neck: 0.13,
      shoulder: 0.46,
      hem: 0.28,
      top: 1.16,
      hemY: 5.35,
      neckDrop: 0.04,
    ),
  );
  _fill(canvas, body, colors, colors.suit);
  _ink(canvas, body, colors, 2.4);
  _ink(canvas, _rows(frame, _sideSlit), colors, 1.5, 170);
}

void _poncho(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  _trousers(canvas, frame, colors);
  final body = _rows(
    frame,
    _shell(
      neck: 0.10,
      shoulder: 0.78,
      hem: 0.86,
      top: 1.22,
      hemY: 3.85,
      neckDrop: 0.02,
    ),
  );
  _fill(canvas, body, colors, colors.suit);
  _ink(canvas, body, colors, 2.6);
  _neckring(canvas, frame, colors);
}

void _trousers(
  ui.Canvas canvas,
  BodyFrame frame,
  PartColors colors, {
  int? rgb,
}) {
  final cloth = rgb ?? PartColors.shade(colors.suit);
  // Same centers as the leg, a little wider so skin does not show beside the cloth.
  const marks = <(double, double, double, double, double, double)>[
    (0.36, 3.05, 0.38, 3.40, 0.78, 0.82),
    (0.335, 4.06, 0.355, 4.53, 0.58, 0.66),
    (0.31, 4.97, 0.33, 5.50, 0.38, 0.46),
    (0.298, 5.43, 0.318, 6.01, 0.36, 0.46),
    (0.27, 6.35, 0.29, 6.95, 0.22, 0.28),
  ];
  for (final side in const [1.0, -1.0]) {
    final leg = limbPath(
      [
        for (final row in marks)
          frame.pt(frame.g(row.$1, row.$3) * side, frame.g(row.$2, row.$4)),
      ],
      [
        for (final row in marks)
          frame.g(row.$5, row.$6) * frame.hpx * frame.limbScale,
      ],
    );
    _fill(canvas, leg, colors, cloth);
    _ink(canvas, leg, colors, 2.2);
  }
}

void _shorts(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  final shorts = _rows(
    frame,
    _shell(
      neck: 0.30,
      shoulder: 0.36,
      hem: 0.34,
      top: 2.92,
      hemY: 3.55,
      neckDrop: 0,
    ),
  );
  _fill(canvas, shorts, colors, PartColors.shade(colors.suit));
  _ink(canvas, shorts, colors, 2.0);
}

void _skirt(ui.Canvas canvas, BodyFrame frame, PartColors colors, double hem) {
  final skirt = _rows(
    frame,
    _shell(
      neck: 0.28,
      shoulder: 0.36,
      hem: 0.62,
      top: 2.85,
      hemY: hem,
      neckDrop: 0.0,
    ),
  );
  _fill(canvas, skirt, colors, colors.suit);
  _ink(canvas, skirt, colors, 2.4);
}

void _sleeves(
  ui.Canvas canvas,
  BodyFrame frame,
  PartColors colors,
  double y0,
  double y1,
  double w0,
  double w1,
) {
  final long = y1 - y0 > 0.7;
  final bulk = ((w0 + w1) / 0.36).clamp(0.85, 1.4);
  // Shoulder, elbow, wrist — the same landmarks the arm uses.
  final marks = long
      ? const <(double, double, double, double, double, double)>[
          (0.69, 1.40, 0.89, 1.45, 0.36, 0.52),
          (0.795, 2.60, 1.017, 2.90, 0.30, 0.42),
          (0.856, 3.30, 1.087, 3.70, 0.20, 0.28),
        ]
      : const <(double, double, double, double, double, double)>[
          (0.69, 1.40, 0.89, 1.45, 0.36, 0.52),
          (0.78, 2.00, 0.98, 2.18, 0.28, 0.40),
        ];
  for (final side in const [1.0, -1.0]) {
    final sleeve = limbPath(
      [
        for (final row in marks)
          frame.pt(frame.g(row.$1, row.$3) * side, frame.g(row.$2, row.$4)),
      ],
      [
        for (final row in marks)
          frame.g(row.$5, row.$6) * frame.hpx * frame.limbScale * bulk,
      ],
    );
    _fill(canvas, sleeve, colors, colors.suit);
    _ink(canvas, sleeve, colors, 2.0);
  }
}

void _wideSleeves(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  for (final side in const [1.0, -1.0]) {
    final sleeve = limbPath(
      [
        frame.pt(frame.g(0.48, 0.62) * side, 1.40),
        frame.pt(frame.g(0.92, 1.05) * side, 1.90),
        frame.pt(frame.g(1.02, 1.12) * side, 2.70),
      ],
      [0.26 * frame.hpx, 0.48 * frame.hpx, 0.40 * frame.hpx],
    );
    _fill(canvas, sleeve, colors, colors.suit);
    _ink(canvas, sleeve, colors, 2.0);
  }
}

void _belt(ui.Canvas canvas, BodyFrame frame, PartColors colors, double y) {
  final half = frame.g(0.58, 0.74);
  const h = 0.08;
  final band = segsOf(frame, [
    [-half, y, -half, y, half, y, half, y],
    [half, y, half, y, half, y + h, half, y + h],
    [half, y + h, half, y + h, -half, y + h, -half, y + h],
    [-half, y + h, -half, y + h, -half, y, -half, y],
  ]);
  _fill(canvas, band, colors, colors.accent);
  _ink(canvas, band, colors, 1.3);
}

/// Torso cloth on the body landmarks, so the garment meets the shoulders
/// and follows the waist instead of sitting as a rectangle.
ui.Path _fittedTorso(
  BodyFrame frame, {
  required double hemY,
  double hemPad = 0.02,
}) {
  final male = frame.gender >= 0.5;
  final marks = male
      ? <(double, double)>[
          (0.20, 1.08),
          (0.34, 1.16),
          (0.92, 1.24),
          (0.90, 1.76),
          (0.76, 2.42),
          (0.70, 2.90),
          (0.78, 3.48),
          (0.66, 3.80),
          if (hemY > 4.2) (0.80, 4.70),
          if (hemY > 4.2) (0.86, 5.60),
          if (hemY > 4.2) (0.82, 6.40),
        ]
      : <(double, double)>[
          (0.16, 1.12),
          (0.28, 1.18),
          (0.70, 1.26),
          (0.70, 1.72),
          (0.58, 2.20),
          (0.56, 2.62),
          (0.78, 3.12),
          (0.66, 3.44),
          if (hemY > 4.2) (0.82, 4.50),
          if (hemY > 4.2) (0.90, 5.40),
          if (hemY > 4.2) (0.86, 6.20),
        ];
  final right = <(double, double)>[];
  for (final point in marks) {
    if (point.$2 >= hemY) break;
    right.add(point);
  }
  if (right.isEmpty) right.add(marks.first);
  final prev = right.last;
  (double, double)? next;
  for (final point in marks) {
    if (point.$2 >= hemY) {
      next = point;
      break;
    }
  }
  final hemX = next == null || next.$2 == prev.$2
      ? prev.$1 + hemPad
      : prev.$1 +
            (next.$1 - prev.$1) * ((hemY - prev.$2) / (next.$2 - prev.$2)) +
            hemPad;
  right.add((hemX, hemY));

  final rows = <List<double>>[];
  void line(double x0, double y0, double x1, double y1) {
    rows.add([x0, y0, x0, y0, x1, y1, x1, y1]);
  }

  final neck = right.first;
  line(-neck.$1, neck.$2, neck.$1, neck.$2);
  for (var i = 0; i < right.length - 1; i++) {
    line(right[i].$1, right[i].$2, right[i + 1].$1, right[i + 1].$2);
  }
  final hem = right.last;
  line(hem.$1, hem.$2, -hem.$1, hem.$2);
  for (var i = right.length - 1; i > 0; i--) {
    line(-right[i].$1, right[i].$2, -right[i - 1].$1, right[i - 1].$2);
  }
  return segsOf(frame, rows);
}

void _obi(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  final band = _rows(frame, _band(2.55, 0.40, 0.16));
  _fill(canvas, band, colors, colors.accent);
  _ink(canvas, band, colors, 1.5);
}

void _collar(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  _ink(canvas, _rows(frame, _collarRows), colors, 1.8);
}

void _lapel(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  _ink(canvas, _rows(frame, _lapelRight), colors, 1.8);
  _ink(canvas, _rows(frame, _lapelLeft), colors, 1.8);
}

void _neckring(ui.Canvas canvas, BodyFrame frame, PartColors colors) {
  _ink(canvas, _rows(frame, _neckHole), colors, 1.8);
}

List<List<double>> _shell({
  required double neck,
  required double shoulder,
  required double hem,
  required double top,
  required double hemY,
  double neckDrop = 0.06,
}) {
  final neckY = top + neckDrop;
  final mid = (top + hemY) / 2;
  return [
    [-neck, neckY, -neck * 0.25, top, neck * 0.25, top, neck, neckY],
    [
      neck,
      neckY,
      neck + (shoulder - neck) * 0.45,
      top + 0.02,
      shoulder - 0.04,
      top + 0.10,
      shoulder,
      top + 0.24,
    ],
    [
      shoulder,
      top + 0.24,
      shoulder + (hem - shoulder) * 0.2,
      mid,
      hem + 0.02,
      hemY - 0.16,
      hem,
      hemY,
    ],
    [hem, hemY, hem * 0.35, hemY + 0.03, -hem * 0.35, hemY + 0.03, -hem, hemY],
    [
      -hem,
      hemY,
      -hem - 0.02,
      hemY - 0.16,
      -shoulder - (hem - shoulder) * 0.2,
      mid,
      -shoulder,
      top + 0.24,
    ],
    [
      -shoulder,
      top + 0.24,
      -shoulder + 0.04,
      top + 0.10,
      -neck - (shoulder - neck) * 0.45,
      top + 0.02,
      -neck,
      neckY,
    ],
  ];
}

List<List<double>> _band(double y, double half, double h) => [
  [-half, y, -half * 0.3, y - 0.008, half * 0.3, y - 0.008, half, y],
  [half, y, half + 0.01, y + h * 0.4, half - 0.01, y + h, half * 0.7, y + h],
  [half * 0.7, y + h, 0.0, y + h + 0.01, -half * 0.7, y + h, -half, y + h],
  [-half, y + h, -half - 0.01, y + h * 0.4, -half + 0.01, y, -half, y],
];

const _stripe = [
  [0.10, 1.30, 0.12, 2.00, 0.08, 2.70, 0.10, 3.20],
];

const _robeFront = [
  [0.04, 1.30, 0.08, 2.40, -0.02, 4.20, 0.04, 5.50],
];

const _wrap = [
  [0.10, 1.28, -0.16, 2.10, 0.18, 3.40, -0.06, 4.60],
];

const _sideSlit = [
  [0.16, 3.40, 0.20, 4.00, 0.14, 4.70, 0.18, 5.30],
  [-0.16, 3.40, -0.20, 4.00, -0.14, 4.70, -0.18, 5.30],
];

const _collarRows = [
  [-0.10, 1.22, -0.16, 1.40, -0.06, 1.58, 0.00, 1.66],
  [0.10, 1.22, 0.16, 1.40, 0.06, 1.58, 0.00, 1.66],
];

const _lapelRight = [
  [0.04, 1.24, 0.16, 1.40, 0.18, 1.85, 0.06, 2.20],
];

const _lapelLeft = [
  [-0.04, 1.24, -0.16, 1.40, -0.18, 1.85, -0.06, 2.20],
];

const _neckHole = [
  [0.00, 1.20, 0.10, 1.16, 0.14, 1.28, 0.00, 1.36],
  [0.00, 1.36, -0.14, 1.28, -0.10, 1.16, 0.00, 1.20],
];

/// Men sit a little wider. Rows stay on the body landmarks.
ui.Path _rows(BodyFrame frame, List<List<double>> rows) {
  final dx = frame.g(1.0, 1.08);
  return segsOf(frame, [
    for (final row in rows)
      [for (var i = 0; i < row.length; i++) i.isEven ? row[i] * dx : row[i]],
  ]);
}

/// Hats live in head-local pixels, on the same transform as the hair.
void paintHat(
  ui.Canvas canvas,
  PartColors colors,
  SheetHat hat, {
  required double centerX,
  required double eyeY,
  required double headScale,
}) {
  if (hat == SheetHat.none) return;
  canvas.save();
  canvas.translate(centerX, eyeY);
  canvas.scale(headScale);
  canvas.translate(-512, -530);
  final path = _local(_hatRows(hat));
  final cloth = hat == SheetHat.fedora
      ? PartColors.shade(colors.suit)
      : colors.suit;
  _fill(canvas, path, colors, cloth);
  _ink(canvas, path, colors, 6);
  if (hat == SheetHat.hood || hat == SheetHat.coif) {
    final flap = _local(hat == SheetHat.hood ? _hoodFlap : _coifFlap);
    _fill(canvas, flap, colors, cloth);
    _ink(canvas, flap, colors, 6);
    canvas.save();
    canvas.translate(1024, 0);
    canvas.scale(-1, 1);
    _fill(canvas, flap, colors, cloth);
    _ink(canvas, flap, colors, 6);
    canvas.restore();
  }
  canvas.restore();
}

List<List<double>> _hatRows(SheetHat hat) => switch (hat) {
  SheetHat.none => const [],
  SheetHat.cap => _capHat,
  SheetHat.hood => _hood,
  SheetHat.coif => _coif,
  SheetHat.turban => _turban,
  SheetHat.futou => _futou,
  SheetHat.kasa => _kasa,
  SheetHat.conical => _conical,
  SheetHat.fedora => _fedora,
  SheetHat.wrap => _wrapHat,
  SheetHat.chullo => _chullo,
};

ui.Path _local(List<List<double>> rows) {
  final path = ui.Path();
  if (rows.isEmpty) return path;
  path.moveTo(rows.first[0], rows.first[1]);
  for (final row in rows) {
    path.cubicTo(row[2], row[3], row[4], row[5], row[6], row[7]);
  }
  return path;
}

const _capHat = [
  [380.0, 300.0, 420.0, 168.0, 604.0, 168.0, 644.0, 300.0],
  [644.0, 300.0, 700.0, 318.0, 760.0, 348.0, 744.0, 368.0],
  [744.0, 368.0, 640.0, 390.0, 384.0, 390.0, 280.0, 368.0],
  [280.0, 368.0, 264.0, 348.0, 324.0, 318.0, 380.0, 300.0],
];

const _hood = [
  [370.0, 300.0, 400.0, 145.0, 624.0, 145.0, 654.0, 300.0],
  [654.0, 300.0, 620.0, 335.0, 404.0, 335.0, 370.0, 300.0],
];

const _hoodFlap = [
  [300.0, 250.0, 270.0, 420.0, 290.0, 620.0, 350.0, 680.0],
  [350.0, 680.0, 400.0, 620.0, 370.0, 400.0, 360.0, 270.0],
  [360.0, 270.0, 340.0, 240.0, 320.0, 230.0, 300.0, 250.0],
];

const _coif = [
  [390.0, 300.0, 430.0, 165.0, 594.0, 165.0, 634.0, 300.0],
  [634.0, 300.0, 600.0, 330.0, 424.0, 330.0, 390.0, 300.0],
];

const _coifFlap = [
  [340.0, 280.0, 325.0, 400.0, 340.0, 500.0, 390.0, 520.0],
  [390.0, 520.0, 410.0, 460.0, 400.0, 360.0, 380.0, 300.0],
  [380.0, 300.0, 360.0, 270.0, 350.0, 270.0, 340.0, 280.0],
];

const _turban = [
  [340.0, 310.0, 360.0, 150.0, 664.0, 150.0, 684.0, 310.0],
  [684.0, 310.0, 700.0, 250.0, 760.0, 230.0, 770.0, 270.0],
  [770.0, 270.0, 740.0, 330.0, 360.0, 345.0, 250.0, 280.0],
  [250.0, 280.0, 240.0, 230.0, 310.0, 250.0, 340.0, 310.0],
];

const _futou = [
  [390.0, 250.0, 430.0, 150.0, 594.0, 150.0, 634.0, 250.0],
  [634.0, 250.0, 760.0, 230.0, 780.0, 200.0, 790.0, 230.0],
  [790.0, 230.0, 760.0, 280.0, 280.0, 280.0, 234.0, 230.0],
  [234.0, 230.0, 244.0, 200.0, 280.0, 230.0, 390.0, 250.0],
];

const _kasa = [
  [512.0, 150.0, 700.0, 175.0, 860.0, 250.0, 900.0, 310.0],
  [900.0, 310.0, 820.0, 345.0, 204.0, 345.0, 124.0, 310.0],
  [124.0, 310.0, 164.0, 250.0, 324.0, 175.0, 512.0, 150.0],
];

const _conical = [
  [512.0, 120.0, 620.0, 200.0, 760.0, 300.0, 800.0, 340.0],
  [800.0, 340.0, 700.0, 365.0, 324.0, 365.0, 224.0, 340.0],
  [224.0, 340.0, 264.0, 300.0, 404.0, 200.0, 512.0, 120.0],
];

const _fedora = [
  [400.0, 280.0, 430.0, 150.0, 594.0, 145.0, 630.0, 270.0],
  [630.0, 270.0, 720.0, 285.0, 800.0, 320.0, 790.0, 348.0],
  [790.0, 348.0, 660.0, 372.0, 364.0, 372.0, 234.0, 348.0],
  [234.0, 348.0, 220.0, 320.0, 310.0, 290.0, 400.0, 280.0],
];

const _wrapHat = [
  [340.0, 340.0, 300.0, 200.0, 400.0, 140.0, 512.0, 155.0],
  [512.0, 155.0, 640.0, 145.0, 740.0, 230.0, 700.0, 360.0],
  [700.0, 360.0, 680.0, 430.0, 360.0, 440.0, 320.0, 360.0],
  [320.0, 360.0, 300.0, 300.0, 330.0, 250.0, 340.0, 340.0],
];

const _chullo = [
  [370.0, 300.0, 400.0, 155.0, 624.0, 155.0, 654.0, 300.0],
  [654.0, 300.0, 700.0, 360.0, 690.0, 480.0, 640.0, 500.0],
  [640.0, 500.0, 620.0, 360.0, 404.0, 360.0, 384.0, 500.0],
  [384.0, 500.0, 334.0, 480.0, 324.0, 360.0, 370.0, 300.0],
];
