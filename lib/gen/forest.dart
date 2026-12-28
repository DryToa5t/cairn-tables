import 'dart:math';
import 'dart:ui';

import '../data/monsters.dart';
import '../data/name_tables.dart';
import '../data/place_tables.dart';
import 'dice.dart';
import 'place.dart';

class Trail {
  Trail(this.type, this.marker, this.points);
  final String type, marker;

  /// Indexes of the points it joins, in order.
  final List<int> points;
}

class Forest {
  Forest._({
    required this.name,
    required this.glance,
    required this.theme,
    required this.spots,
    required this.links,
    required this.trails,
    required this.encounters,
    required this.creatures,
    required this.artSeed,
  });

  final String name;

  /// The headline rolls, as (label, result).
  final List<(String, String)> glance;
  final String theme;
  final List<Spot> spots;
  final List<PathLink> links;
  final List<Trail> trails;
  final List<String> encounters;
  final List<Monster> creatures;
  final int artSeed;

  Iterable<PathLink> get secretLinks =>
      links.where((l) => l.kind != PathKind.open);
  String nodeName(int i) => '${spots[i].number}';

  String toText() => [
    name,
    '',
    for (final (a, b) in glance) '$a: $b',
    '',
    theme,
    '',
    'TRAILS',
    for (final t in trails)
      '${t.type}, ${t.marker.toLowerCase()}: ${t.points.map(nodeName).join(', ')}',
    for (final l in secretLinks) describeLink(l, nodeName),
    '',
    'POINTS OF INTEREST',
    for (final s in spots) ...[
      '${s.number}. ${s.title}${s.tag.isEmpty ? '' : ' (${s.tag})'}',
      '${s.kind.label}: ${s.rolls}. ${s.text}',
    ],
    '',
    'ENCOUNTERS (d6)',
    for (var i = 0; i < encounters.length; i++) '${i + 1}. ${encounters[i]}',
    '',
    'CREATURES',
    for (final m in creatures) '${m.name}: ${m.stats}. ${m.note}',
  ].join('\n');

  factory Forest.roll(Dice d) {
    final a = d.pick(forestDescriptionsA);
    var b = d.pick(forestDescriptionsB);
    while (b == a) {
      b = d.pick(forestDescriptionsB);
    }
    final virtue = d.pick(forestVirtues), vice = d.pick(forestVices);
    final (goal, goalText) = d.pick(forestGoals);
    final (obstacle, obstacleText) = d.pick(forestObstacles);

    final (points, links) = _layout(d);
    final n = points.length;

    // The die drop table: 1 monster, 2-3 ruins, 4 shelter, 5-6 hazard.
    final monsterDeck = Deck(d, forestMonsters);
    final activity = Deck(d, forestActivities);
    final ruin = Deck(d, forestRuins), ruinF = Deck(d, forestRuinFeatures);
    final shelter = Deck(d, forestShelters);
    final shelterF = Deck(d, forestShelterFeatures);
    final hazard = Deck(d, forestHazards),
        hazardF = Deck(d, forestHazardFeatures);
    final met = <String>{};
    final spots = <Spot>[];
    for (var i = 0; i < n; i++) {
      final kind = switch (d.d(6)) {
        1 => SpotKind.monster,
        2 || 3 => SpotKind.ruins,
        4 => SpotKind.shelter,
        _ => SpotKind.hazard,
      };
      final String title, rolls, text;
      if (kind == SpotKind.monster) {
        title = monsterDeck.draw();
        met.add(title);
        final (act, actText) = activity.draw();
        rolls = '${title.toLowerCase()}, ${act.toLowerCase()}';
        text = '${monsters[title]!.subject} $actText.';
      } else {
        final (Entry base, Entry feature) = switch (kind) {
          SpotKind.ruins => (ruin.draw(), ruinF.draw()),
          SpotKind.shelter => (shelter.draw(), shelterF.draw()),
          _ => (hazard.draw(), hazardF.draw()),
        };
        title = base.$1;
        rolls = '${base.$1.toLowerCase()}, ${_lowerFirst(feature.$1)}';
        text = '${base.$2} ${feature.$2}';
        // Stat blocks for creatures that a result names outright.
        for (final (word, creature) in const [
          ('basilisk', 'Basilisk'),
          ('troll', 'Wood Troll'),
          ('hooded men', 'Hooded Men'),
          ('will-o-wisps', 'Will-o-Wisp'),
        ]) {
          if (rolls.contains(word)) met.add(creature);
        }
      }
      spots.add(
        Spot(
          number: i + 1,
          kind: kind,
          at: points[i],
          title: title,
          rolls: rolls,
          text: text,
          tag: i == 0 ? 'entrance' : (i == n - 1 ? 'exit' : ''),
        ),
      );
    }

    _notePaths(d, links);
    final trails = _nameTrails(d, points, links);

    // Three encounters from this forest's creatures, three from the book.
    final roaming = <String>[...met];
    while (roaming.length < 3) {
      final m = monsterDeck.draw();
      if (!roaming.contains(m)) roaming.add(m);
    }
    final chosen = d.sample(roaming, 3);
    final encounters = [
      ...wandering(d, chosen, forestActivities),
      ...d.sample(wildEncounters, 3),
    ]..shuffle(d.rng);
    met.addAll(chosen);
    if (encounters.any((e) => e.contains('dryad'))) met.add('Dryad');
    if (encounters.any((e) => e.contains('wolves'))) met.add('Wolf');

    return Forest._(
      name: 'The ${d.pick(forestAdjectives)} ${d.pick(forestNouns)}',
      glance: [
        ('Description', '$a, ${b.toLowerCase()}'),
        ('Virtue / vice', '$virtue / ${vice.toLowerCase()}'),
        ('Goal', goal),
        ('Obstacle', obstacle),
      ],
      theme:
          'The Wood $goalText, but $obstacleText. Its creatures are '
          '${virtue.toLowerCase()}, and can also be ${vice.toLowerCase()}.',
      spots: spots,
      links: links,
      trails: trails,
      encounters: encounters,
      creatures: [for (final m in met.toList()..sort()) monsters[m]!],
      artSeed: d.rng.nextInt(1 << 30),
    );
  }
}

String _lowerFirst(String s) => s[0].toLowerCase() + s.substring(1);

/// Scatters 8-12 points and joins neighbors so that no two paths cross, every
/// point can be reached and none has more than four paths.
(List<Offset>, List<PathLink>) _layout(Dice d) {
  while (true) {
    final n = 7 + d.d(5);
    final points = _scatter(d, n);
    if (points == null) continue;
    // West to east: the entrance and exit end up on opposite edges.
    points.sort((a, b) => a.dx.compareTo(b.dx));

    // Gabriel graph: join two points when no other lies in the circle between.
    final pairs = <(int, int)>[];
    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        final mid = (points[i] + points[j]) / 2;
        final r = (points[i] - points[j]).distance / 2;
        final clear = [
          for (var k = 0; k < n; k++)
            if (k != i && k != j) (points[k] - mid).distance,
        ].every((x) => x > r + 14);
        if (clear) pairs.add((i, j));
      }
    }
    pairs.sort(
      (x, y) => (points[x.$1] - points[x.$2]).distance.compareTo(
        (points[y.$1] - points[y.$2]).distance,
      ),
    );

    // Shortest links first form a tree, which keeps the forest connected.
    final group = List.generate(n, (i) => i);
    final links = <PathLink>[], extras = <(int, int)>[];
    for (final (i, j) in pairs) {
      if (group[i] == group[j]) {
        extras.add((i, j));
        continue;
      }
      final from = group[j], to = group[i];
      for (var k = 0; k < n; k++) {
        if (group[k] == from) group[k] = to;
      }
      links.add(PathLink(i, j, PathKind.open));
    }
    if (group.toSet().length > 1) continue;

    int degree(int p) => links.where((l) => l.a == p || l.b == p).length;
    if (List.generate(n, degree).any((x) => x > 4)) continue;
    for (final (i, j) in extras) {
      if (degree(i) > 3 || degree(j) > 3 || d.chance(.12)) continue;
      links.add(
        PathLink(i, j, switch (d.d(10)) {
          <= 5 => PathKind.open,
          <= 7 => PathKind.conditional,
          _ => PathKind.hidden,
        }),
      );
    }
    if (!links.any((l) => l.kind == PathKind.hidden) ||
        !links.any((l) => l.kind == PathKind.conditional)) {
      continue;
    }
    return (points, links);
  }
}

List<Offset>? _scatter(Dice d, int n) {
  const minGap = 140.0;
  final points = <Offset>[
    Offset(80, d.range(150, mapSize.height - 170)),
    Offset(mapSize.width - 80, d.range(150, mapSize.height - 170)),
  ];
  for (var tries = 0; tries < 4000 && points.length < n; tries++) {
    final p = Offset(
      d.range(150, mapSize.width - 150),
      d.range(35, mapSize.height - 75),
    );
    // Labels sit under the points, so leave more room below than beside.
    if (points.every((q) => (p - q).distance > minGap)) points.add(p);
  }
  return points.length == n ? points : null;
}

const _hidden = <String>[
  'found by climbing a tree and spotting the gap.',
  'shown on a scrap of map at {k}.',
  'opens at dusk, when the mushrooms along it light up.',
  'follow the only birds that sing.',
  'behind a curtain of ivy. Finding it takes a Wilderness Action.',
  'known to whoever lives nearest {k}, for a favor.',
  'a crawl under roots. Each PC adds a Fatigue.',
];
const _conditional = <String>[
  'a gorge. Needs rope or another way across.',
  'deep water. Needs a boat, or something that floats.',
  'a sheer bank. Needs climbing gear.',
  'a wall of roots. Opens to a word carved at {k}.',
  'guarded by a toll-keeper who wants something from {k}.',
  'choking spores. Needs covered faces.',
  'blocked by a fallen giant of a tree. Needs axes and time.',
];

void _notePaths(Dice d, List<PathLink> links) {
  // A clue must be somewhere the party can get to without a special path.
  final open = reachable(0, links, (l) => l.kind == PathKind.open).toList();
  final hidden = Deck(d, _hidden), conditional = Deck(d, _conditional);
  for (final l in links) {
    if (l.kind == PathKind.open) continue;
    l.note = (l.kind == PathKind.hidden ? hidden : conditional)
        .draw()
        .replaceAll('{k}', '${d.pick(open) + 1}');
  }
}

/// Runs named trails of 3-4 points along the open paths.
List<Trail> _nameTrails(Dice d, List<Offset> points, List<PathLink> links) {
  final types = Deck(d, trailTypes), markers = Deck(d, trailMarkers);
  final trails = <Trail>[];
  double turn(int a, int b, int c) {
    final u = points[b] - points[a], v = points[c] - points[b];
    var x = (atan2(v.dy, v.dx) - atan2(u.dy, u.dx)).abs();
    return x > pi ? 2 * pi - x : x;
  }

  final order = List.of(links)
    ..sort((x, y) => min(x.a, x.b).compareTo(min(y.a, y.b)));
  for (final start in order) {
    if (start.kind != PathKind.open || start.trail != -1) continue;
    final path = [start.a, start.b];
    final used = [start];
    // Carry on along the straightest unused path, from either end.
    while (path.length < 4) {
      PathLink? best;
      var bestTurn = 2.2, atEnd = true;
      for (final l in links) {
        if (l.kind != PathKind.open || l.trail != -1 || used.contains(l)) {
          continue;
        }
        for (final end in [true, false]) {
          final tip = end ? path.last : path.first;
          final prev = end ? path[path.length - 2] : path[1];
          if (l.a != tip && l.b != tip) continue;
          final next = l.other(tip);
          if (path.contains(next)) continue;
          final t = turn(prev, tip, next);
          if (t < bestTurn) (best, bestTurn, atEnd) = (l, t, end);
        }
      }
      if (best == null) break;
      used.add(best);
      atEnd
          ? path.add(best.other(path.last))
          : path.insert(0, best.other(path.first));
    }
    // Short, isolated routes are not trails.
    if (path.length < 3) continue;
    for (final l in used) {
      l.trail = trails.length;
    }
    trails.add(
      Trail(
        types.draw(),
        markers.draw(),
        path.first <= path.last ? path : path.reversed.toList(),
      ),
    );
  }
  return trails;
}
