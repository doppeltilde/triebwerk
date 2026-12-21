import 'flora_rng.dart';

/// One weighted rewrite. Weights are relative, not required to sum to 1.
class LProduction {
  const LProduction(this.rewrite, [this.weight = 1]);

  final String rewrite;
  final double weight;
}

/// Parallel rewriting grammar used to grow a plant string.
class LSystem {
  const LSystem({
    required this.axiom,
    required this.productions,
    required this.iterations,
  });

  final String axiom;
  final Map<String, List<LProduction>> productions;
  final int iterations;
}

const _maxSymbols = 6000;

/// Rewrite [system] for [system.iterations] generations.
///
/// Stochastic productions pick a rewrite from [seed]. The result is stable
/// for the same seed.
String rewriteLSystem(LSystem system, int seed) {
  var current = system.axiom;
  final rng = FloraRng(seed);
  for (var generation = 0; generation < system.iterations; generation++) {
    final next = StringBuffer();
    for (var i = 0; i < current.length; i++) {
      final symbol = current[i];
      final rules = system.productions[symbol];
      next.write(rules == null ? symbol : _pick(rules, rng));
      if (next.length >= _maxSymbols) {
        return next.toString();
      }
    }
    current = next.toString();
  }
  return current;
}

String _pick(List<LProduction> rules, FloraRng rng) {
  if (rules.length == 1) return rules.first.rewrite;
  var total = 0.0;
  for (final rule in rules) {
    total += rule.weight;
  }
  var ticket = rng.nextDouble() * total;
  for (final rule in rules) {
    ticket -= rule.weight;
    if (ticket <= 0) return rule.rewrite;
  }
  return rules.last.rewrite;
}
