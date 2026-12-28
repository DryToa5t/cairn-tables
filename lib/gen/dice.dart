import 'dart:math';

/// Dice and table helpers over one [Random], so any result can be repeated
/// from its seed.
class Dice {
  Dice([int? seed]) : rng = Random(seed);
  final Random rng;

  int d(int sides) => rng.nextInt(sides) + 1;
  int roll(int count, int sides) {
    var total = 0;
    for (var i = 0; i < count; i++) {
      total += d(sides);
    }
    return total;
  }

  bool chance(double p) => rng.nextDouble() < p;
  double range(double a, double b) => a + rng.nextDouble() * (b - a);
  T pick<T>(List<T> table) => table[rng.nextInt(table.length)];

  /// [n] different entries, in random order.
  List<T> sample<T>(List<T> table, int n) =>
      (List.of(table)..shuffle(rng)).take(n).toList();
}

/// Rolls on a table without repeating a result until every entry is used.
class Deck<T> {
  Deck(this.dice, this.table);
  final Dice dice;
  final List<T> table;
  final List<T> _left = [];

  T draw() {
    if (_left.isEmpty) _left.addAll(dice.sample(table, table.length));
    return _left.removeLast();
  }
}
