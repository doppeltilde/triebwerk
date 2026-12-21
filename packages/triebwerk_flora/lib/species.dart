import 'lsystem.dart';

/// Plant kinds grown by this package.
enum FloraKind {
  broadleaf,
  pine,
  palm,
  cactus,
  savanna,
  fern,
  bush,
  grass,
  flower,
  reed,
  potted,
}

/// Turtle and grammar settings for one plant kind.
class FloraSpecies {
  const FloraSpecies({
    required this.kind,
    required this.system,
    required this.angle,
    required this.step,
    required this.width,
    required this.leafSize,
    required this.bloomSize,
    required this.needleLeaves,
    required this.leafy,
  });

  final FloraKind kind;
  final LSystem system;
  final double angle;
  final double step;
  final double width;
  final double leafSize;
  final double bloomSize;
  final bool needleLeaves;
  final bool leafy;
}

/// Grammar, angle, and stroke for [kind].
FloraSpecies floraSpecies(FloraKind kind) {
  return switch (kind) {
    FloraKind.broadleaf => const FloraSpecies(
      kind: FloraKind.broadleaf,
      system: LSystem(
        axiom: 'X',
        iterations: 4,
        productions: {
          'X': [
            LProduction('F[+XL]F[-XL]+XL', 3),
            LProduction('F[+XL]-XL', 1),
            LProduction('F[-XL]+XL', 1),
          ],
          'F': [LProduction('FF')],
        },
      ),
      angle: 24,
      step: 3.4,
      width: 2.6,
      leafSize: 2.6,
      bloomSize: 2,
      needleLeaves: false,
      leafy: true,
    ),
    FloraKind.pine => const FloraSpecies(
      kind: FloraKind.pine,
      system: LSystem(
        axiom: 'X',
        iterations: 6,
        productions: {
          'X': [LProduction('F[+L][-L][++L][--L]X')],
        },
      ),
      angle: 36,
      step: 2.5,
      width: 2.3,
      leafSize: 2.8,
      bloomSize: 1.4,
      needleLeaves: true,
      leafy: true,
    ),
    FloraKind.palm => const FloraSpecies(
      kind: FloraKind.palm,
      system: LSystem(
        axiom: 'FFFFA',
        iterations: 2,
        productions: {
          'A': [LProduction('[+FFLL][-FFLL][++FFLL][--FFLL][+FLL][-FLL]L')],
          'L': [LProduction('[+FL]')],
          'F': [LProduction('FF')],
        },
      ),
      angle: 22,
      step: 3.4,
      width: 2.5,
      leafSize: 3.4,
      bloomSize: 1.6,
      needleLeaves: false,
      leafy: true,
    ),
    FloraKind.cactus => const FloraSpecies(
      kind: FloraKind.cactus,
      system: LSystem(
        axiom: 'FF[+A]F[-A]FB',
        iterations: 2,
        productions: {
          'F': [LProduction('FF')],
          'A': [LProduction('F[+F][-F]F')],
        },
      ),
      angle: 42,
      step: 4.4,
      width: 4.6,
      leafSize: 1.2,
      bloomSize: 2.4,
      needleLeaves: false,
      leafy: false,
    ),
    FloraKind.savanna => const FloraSpecies(
      kind: FloraKind.savanna,
      system: LSystem(
        axiom: 'FFFFX',
        iterations: 3,
        productions: {
          'X': [
            LProduction('[+FXLL][-FXLL][++FLL][--FLL]', 2),
            LProduction('[+FXLL][-FXLL]+FLL', 1),
          ],
          'F': [LProduction('FF')],
        },
      ),
      angle: 42,
      step: 3.2,
      width: 2.3,
      leafSize: 2.8,
      bloomSize: 1.6,
      needleLeaves: false,
      leafy: true,
    ),
    FloraKind.fern => const FloraSpecies(
      kind: FloraKind.fern,
      system: LSystem(
        axiom: 'X',
        iterations: 4,
        productions: {
          'X': [LProduction('F[+XL]F[-XL]+XL')],
          'F': [LProduction('FF')],
        },
      ),
      angle: 22,
      step: 3,
      width: 1.5,
      leafSize: 2.3,
      bloomSize: 1.4,
      needleLeaves: false,
      leafy: true,
    ),
    FloraKind.bush => const FloraSpecies(
      kind: FloraKind.bush,
      system: LSystem(
        axiom: 'X',
        iterations: 3,
        productions: {
          'X': [
            LProduction('F[+XL][-XL]FXL', 2),
            LProduction('F[+XL]F[-XL]+L', 1),
          ],
          'F': [LProduction('F')],
        },
      ),
      angle: 30,
      step: 3.2,
      width: 1.8,
      leafSize: 2.5,
      bloomSize: 1.6,
      needleLeaves: false,
      leafy: true,
    ),
    FloraKind.grass => const FloraSpecies(
      kind: FloraKind.grass,
      system: LSystem(
        axiom: '[+G]G[-G][++G][--G]',
        iterations: 2,
        productions: {
          'G': [
            LProduction('F[+G]F[-G]', 2),
            LProduction('F[+G]', 1),
            LProduction('F[-G]', 1),
          ],
        },
      ),
      angle: 16,
      step: 3,
      width: 0.9,
      leafSize: 1.3,
      bloomSize: 1.1,
      needleLeaves: true,
      leafy: true,
    ),
    FloraKind.flower => const FloraSpecies(
      kind: FloraKind.flower,
      system: LSystem(
        axiom: 'F[+L]F[-L]F[+L]B',
        iterations: 2,
        productions: {
          'F': [LProduction('FF')],
          'L': [LProduction('[+F-FL]')],
        },
      ),
      angle: 26,
      step: 2.8,
      width: 1.1,
      leafSize: 2.1,
      bloomSize: 2.4,
      needleLeaves: false,
      leafy: true,
    ),
    FloraKind.reed => const FloraSpecies(
      kind: FloraKind.reed,
      system: LSystem(
        axiom: '[+R]R[-R]',
        iterations: 3,
        productions: {
          'R': [LProduction('F[+L]F[-L]FR')],
          'F': [LProduction('F')],
        },
      ),
      angle: 12,
      step: 3.2,
      width: 1.05,
      leafSize: 2.1,
      bloomSize: 1.3,
      needleLeaves: true,
      leafy: true,
    ),
    FloraKind.potted => const FloraSpecies(
      kind: FloraKind.potted,
      system: LSystem(
        axiom: 'X',
        iterations: 3,
        productions: {
          'X': [LProduction('F[+XL][-XL]FXL')],
          'F': [LProduction('F')],
        },
      ),
      angle: 28,
      step: 3.1,
      width: 1.7,
      leafSize: 2.7,
      bloomSize: 1.8,
      needleLeaves: false,
      leafy: true,
    ),
  };
}

/// Add leaves on branch tips when a grammar did not emit `L`.
String ensureLeafTips(String word, {bool leafy = true}) {
  if (!leafy || word.contains('L') || word.contains('B')) return word;
  return word.replaceAll(']', 'L]');
}
