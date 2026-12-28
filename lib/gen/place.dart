import 'dart:ui';

import '../data/monsters.dart';
import 'dice.dart';

enum PathKind { open, hidden, conditional }

enum SpotKind {
  // Forest
  monster('Monster'),
  ruins('Ruins'),
  shelter('Shelter'),
  hazard('Hazard'),
  // Dungeon (also uses monster)
  lore('Lore'),
  special('Special'),
  trap('Trap');

  const SpotKind(this.label);
  final String label;
}

/// A numbered point of interest or dungeon room.
class Spot {
  Spot({
    required this.number,
    required this.kind,
    required this.at,
    required this.title,
    required this.rolls,
    required this.text,
    this.tag = '',
    this.shape = 0,
    this.size = Size.zero,
  });

  final int number;
  final SpotKind kind;

  /// Map position, in map units. Maps are [mapSize] in size.
  final Offset at;
  final String title;

  /// The table results, as rolled.
  final String rolls;
  final String text;

  /// "entrance" or "exit".
  final String tag;

  /// Dungeon room shape: 0 rectangle, 1 round, 2 cut corners.
  final int shape;
  final Size size;
}

class PathLink {
  PathLink(this.a, this.b, this.kind);

  /// Indexes into the map's nodes.
  final int a, b;
  PathKind kind;
  String note = '';

  /// Index of the named trail this belongs to, or -1.
  int trail = -1;

  int other(int n) => n == a ? b : a;
}

/// Map area shared by forests and dungeons.
const mapSize = Size(900, 560);

/// Nodes that can be reached from [from] along links accepted by [allow].
Set<int> reachable(
  int from,
  List<PathLink> links,
  bool Function(PathLink) allow,
) {
  final seen = {from};
  final queue = [from];
  while (queue.isNotEmpty) {
    final n = queue.removeLast();
    for (final l in links) {
      if ((l.a == n || l.b == n) && allow(l) && seen.add(l.other(n))) {
        queue.add(l.other(n));
      }
    }
  }
  return seen;
}

/// Things a creature can only be doing in one fixed spot, or that read oddly
/// for one met on the move.
const _settled = {
  'Building', 'Haunting', 'Protecting', 'Sleeping', 'Trapped', 'Guarding', //
};

/// Encounter lines for [creatures], with no activity used twice.
List<String> wandering(
  Dice d,
  List<String> creatures,
  List<(String, String)> activities,
) {
  final deck = Deck(d, [
    for (final a in activities)
      if (!_settled.contains(a.$1)) a,
  ]);
  return [
    for (final m in creatures) '${monsters[m]!.subject} ${deck.draw().$2}.',
  ];
}

String sentence(String s) => s[0].toUpperCase() + s.substring(1);

/// Text of the map's hidden and conditional paths, for lists and copying.
String describeLink(PathLink l, String Function(int) nameOf) =>
    '${l.kind == PathKind.hidden ? 'Hidden' : 'Conditional'} '
    '${nameOf(l.a)} to ${nameOf(l.b)}: ${l.note}';
