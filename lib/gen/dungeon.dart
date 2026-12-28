import 'dart:math';
import 'dart:ui';

import '../data/monsters.dart';
import '../data/name_tables.dart';
import '../data/place_tables.dart';
import 'dice.dart';
import 'place.dart';

class Faction {
  Faction(this.name, this.goal, this.obstacle, this.text);
  final String name, goal, obstacle, text;
}

class Dungeon {
  Dungeon._({
    required this.name,
    required this.glance,
    required this.theme,
    required this.denizens,
    required this.factions,
    required this.rooms,
    required this.junctions,
    required this.links,
    required this.encounters,
    required this.creatures,
    required this.artSeed,
  });

  final String name;
  final List<(String, String)> glance;
  final String theme;
  final List<(String, String)> denizens;
  final List<Faction> factions;
  final List<Spot> rooms;

  /// Crossings with no room. Link indexes past the last room point here.
  final List<Offset> junctions;
  final List<PathLink> links;
  final List<String> encounters;
  final List<Monster> creatures;
  final int artSeed;

  Offset nodeAt(int i) =>
      i < rooms.length ? rooms[i].at : junctions[i - rooms.length];
  String nodeName(int i) =>
      i < rooms.length ? '${rooms[i].number}' : 'the crossing';
  Iterable<PathLink> get secretLinks =>
      links.where((l) => l.kind != PathKind.open);

  String toText() => [
    name,
    '',
    for (final (a, b) in glance) '$a: $b',
    '',
    theme,
    '',
    for (final (a, b) in denizens) '$a: $b',
    '',
    'FACTIONS',
    for (final f in factions)
      '${f.name} (${f.goal} / ${f.obstacle.toLowerCase()}). ${f.text}',
    '',
    'PASSAGES',
    for (final l in secretLinks) describeLink(l, nodeName),
    '',
    'ROOMS',
    for (final r in rooms) ...[
      '${r.number}. ${r.title}${r.tag.isEmpty ? '' : ' (${r.tag})'}',
      '${r.kind.label}: ${r.rolls}. ${r.text}',
    ],
    '',
    'ENCOUNTERS (d6)',
    for (var i = 0; i < encounters.length; i++) '${i + 1}. ${encounters[i]}',
    '',
    'CREATURES',
    for (final m in creatures) '${m.name}: ${m.stats}. ${m.note}',
  ].join('\n');

  factory Dungeon.roll(Dice d) {
    final type = d.pick(dungeonTypes), feature = d.pick(dungeonFeatures);
    final (use, useText) = d.pick(dungeonUses);
    final builder = d.pick(dungeonBuilders);
    final (entrance, entranceText) = d.pick(dungeonEntrances);
    final material = d.pick(dungeonMaterials);
    final (condition, conditionText) = d.pick(dungeonConditions);
    final (cause, causeText) = d.pick(dungeonCauses);

    final layout = _Layout.roll(d);
    final n = layout.roomCount;

    // The die drop table: 1 monster, 2-3 lore, 4 special, 5-6 trap.
    final groups = Deck(d, dungeonMonsterGroups);
    final activity = Deck(d, dungeonActivities);
    final lore = Deck(d, loreRooms), clue = Deck(d, loreClues);
    final object = Deck(d, specialObjects), effect = Deck(d, specialFeatures);
    final trap = Deck(d, trapEffects), trigger = Deck(d, trapTriggers);
    final met = <String>{};
    final rooms = <Spot>[];
    for (var i = 0; i < n; i++) {
      final kind = switch (d.d(6)) {
        1 => SpotKind.monster,
        2 || 3 => SpotKind.lore,
        4 => SpotKind.special,
        _ => SpotKind.trap,
      };
      final String title, rolls, text;
      if (kind == SpotKind.monster) {
        final (group, options) = groups.draw();
        final fresh = options.where((m) => !met.contains(m)).toList();
        final name = d.pick(fresh.isEmpty ? options : fresh);
        met.add(name);
        final (act, actText) = activity.draw();
        title = name;
        rolls = '${group.toLowerCase()}, ${act.toLowerCase()}';
        text = '${monsters[name]!.subject} $actText.';
      } else {
        final (Entry base, Entry extra) = switch (kind) {
          SpotKind.lore => (lore.draw(), clue.draw()),
          SpotKind.special => (object.draw(), effect.draw()),
          _ => (trap.draw(), trigger.draw()),
        };
        title = kind == SpotKind.trap ? '${base.$1} trap' : base.$1;
        rolls = '${base.$1.toLowerCase()}, ${extra.$1.toLowerCase()}';
        text = '${base.$2} ${extra.$2}';
      }
      rooms.add(
        Spot(
          number: i + 1,
          kind: kind,
          at: layout.centers[i],
          title: kind == SpotKind.trap ? _trapTitles[title] ?? title : title,
          rolls: rolls,
          text: text,
          tag: i == 0 ? 'entrance' : '',
          shape: layout.shapes[i],
          size: layout.sizes[i],
        ),
      );
    }

    final roaming = <String>[...met];
    while (roaming.length < 6) {
      final m = d.pick(groups.draw().$2);
      if (!roaming.contains(m)) roaming.add(m);
    }
    // Half the wanderers are creatures already keyed to a room.
    final wanderers = [...d.sample(met.toList(), min(3, met.length))];
    for (final m in d.sample(roaming, 6)) {
      if (wanderers.length < 4 && !wanderers.contains(m)) wanderers.add(m);
    }

    final names = <String>{};
    while (names.length < 2) {
      names.add(_factionName(d));
    }
    final goals = d.sample(factionGoals, 2);
    final obstacles = d.sample(factionObstacles, 2);
    final factions = [
      for (final (i, name) in names.indexed)
        Faction(
          name,
          goals[i].$1,
          obstacles[i].$1,
          '$name ${goals[i].$2}, but ${obstacles[i].$2}.',
        ),
    ];
    final encounters = [
      ...wandering(d, wanderers, dungeonActivities),
      for (final f in factions)
        '${d.roll(1, 4) + 1} members of ${_lowerThe(f.name)}. Reaction: '
            '${d.pick(const ['wary', 'curious', 'hostile', 'kind'])}.',
    ]..shuffle(d.rng);
    met.addAll(wanderers);

    String trait() =>
        '${d.pick(dungeonVirtues)} / ${d.pick(dungeonVices).toLowerCase()}';

    return Dungeon._(
      name: 'The $feature $type',
      glance: [
        ('Original use', use),
        ('Built by', builder),
        ('Entrance', entrance),
        ('Composition', material),
        ('Condition', condition),
        ('Cause', cause),
      ],
      theme:
          '$builder built it $useText. The way in is $entranceText, and '
          'the walls are made of ${material.toLowerCase()}. Today it is '
          '$conditionText because of $causeText.',
      denizens: [
        ('Denizens', trait()),
        ('One who stands out', '${d.pick(npcNamesForDungeons)}: ${trait()}'),
      ],
      factions: factions,
      rooms: rooms,
      junctions: layout.centers.sublist(n),
      links: layout.links,
      encounters: encounters,
      creatures: [for (final m in met.toList()..sort()) monsters[m]!],
      artSeed: d.rng.nextInt(1 << 30),
    );
  }
}

const _trapTitles = {
  'Ages trap': 'Aging trap', 'Burns trap': 'Burning trap',
  'Captures trap': 'Cage trap', 'Carries trap': 'Sliding floor',
  'Confuses trap': 'Confusing gas', 'Crushes trap': 'Crushing ceiling',
  'Curses trap': 'Curse trap', 'Cuts trap': 'Cutting wires',
  'Deafens trap': 'Deafening bell', 'Drops trap': 'Drop shaft',
  'Drowns trap': 'Drowning room', 'Freezes trap': 'Freezing trap',
  'Glues trap': 'Glue trap', 'Hypnotizes trap': 'Hypnotic light',
  'Impales trap': 'Spike floor', 'Infects trap': 'Fever dust',
  'Lifts trap': 'Lifting snare', 'Poisons trap': 'Poison mist',
  'Shocks trap': 'Lightning trap', 'Shoots trap': 'Dart trap', //
};

const npcNamesForDungeons = <String>[
  'Glyph',
  'Hemlock',
  'Crow',
  'Shade',
  'Shroud',
  'Spade',
  'Spike',
  'Thyme',
  'Onyx',
  'Pan',
  'Mend',
  'Quill',
  'Cleaver',
  'Rush',
  'Finch',
  'Storm',
];

String _lowerThe(String s) =>
    s.startsWith('The ') ? 'the ${s.substring(4)}' : s;

/// Faction Names Formula, Warden's Guide p. 120.
String _factionName(Dice d) {
  final noun = d.pick(nameNouns), group = d.pick(factionGroups);
  final adjective = d.pick(nameAdjectives.where((a) => a != noun).toList());
  return switch (d.d(6)) {
    1 => 'The $noun $group',
    2 => 'The $adjective $group',
    3 => 'The $group of $noun',
    4 => 'The $adjective $group of $noun',
    5 => 'The $noun $adjective $group',
    _ => 'The $group of the $adjective $noun',
  };
}

const _hidden = <String>[
  'a cold draft gives away the seam in the wall.',
  'behind a tapestry with fresh dust marks.',
  'opens when a sconce is turned. The matching sconce is in {k}.',
  'a crawlspace under loose flagstones.',
  'shown on a scratched map in {k}.',
  'the wall is an illusion. Dust drifts straight through it.',
];
const _conditional = <String>[
  'locked. The key is in {k}.',
  'collapsed. Needs tools and one dungeon cycle to clear.',
  'flooded. Needs a held breath or a pump.',
  'a broken stair. Needs rope.',
  'barred from the far side.',
  'sealed by a word written in {k}.',
  'a door that opens only for someone carrying no light.',
];

/// Rooms and crossings on a loose grid. Passages only ever join neighboring
/// cells, so they never run through a room.
class _Layout {
  _Layout(this.roomCount, this.centers, this.sizes, this.shapes, this.links);
  final int roomCount;
  final List<Offset> centers;
  final List<Size> sizes;
  final List<int> shapes;
  final List<PathLink> links;

  static _Layout roll(Dice d) {
    while (true) {
      final l = _try(d);
      if (l != null) return l;
    }
  }

  static _Layout? _try(Dice d) {
    // The book asks for 6-20 dice. Taking the lower of two rolls favors
    // dungeons that fit in one session.
    final n = 6 + min<int>(d.rng.nextInt(15), d.rng.nextInt(15));
    final rows = n <= 7 ? 3 : (n <= 13 ? 4 : 5);
    final cols = max(4, ((n + 2) / rows * 1.4).ceil());

    // Grow one connected patch of cells.
    final cells = <Point<int>>[Point(d.rng.nextInt(cols), d.rng.nextInt(rows))];
    Iterable<Point<int>> around(Point<int> p) => [
      Point(p.x + 1, p.y), Point(p.x - 1, p.y), //
      Point(p.x, p.y + 1), Point(p.x, p.y - 1),
    ].where((q) => q.x >= 0 && q.y >= 0 && q.x < cols && q.y < rows);
    var guard = 0;
    while (cells.length < n + 2) {
      if (guard++ > 2000) return null;
      final q = d.pick(around(d.pick(cells)).toList());
      if (cells.contains(q)) continue;
      // Avoid solid blocks, for a more ragged shape.
      if (around(q).where(cells.contains).length > 2 && d.chance(.7)) continue;
      cells.add(q);
    }

    // Two crossings, chosen where at least three passages can meet.
    final busy =
        cells.where((c) => around(c).where(cells.contains).length >= 3).toList()
          ..shuffle(d.rng);
    Point<int>? j1, j2;
    for (final a in busy) {
      for (final b in busy) {
        if ((a.x - b.x).abs() + (a.y - b.y).abs() > 1) (j1, j2) = (a, b);
      }
    }
    if (j1 == null || j2 == null) return null;
    final junctions = [j1, j2];
    final roomCells = cells.where((c) => !junctions.contains(c)).toList();

    // The entrance is the room nearest the edge of the page.
    int edge(Point<int> c) =>
        [c.x, c.y, cols - 1 - c.x, rows - 1 - c.y].reduce(min);
    roomCells.shuffle(d.rng);
    roomCells.sort((a, b) => edge(a).compareTo(edge(b)));
    final first = roomCells.first;

    final pairs = <(Point<int>, Point<int>)>[
      for (final a in cells)
        for (final b in [Point(a.x + 1, a.y), Point(a.x, a.y + 1)])
          if (cells.contains(b)) (a, b),
    ]..shuffle(d.rng);
    // Crossing passages first, so that every crossing keeps them all.
    bool touchesJunction((Point<int>, Point<int>) p) =>
        junctions.contains(p.$1) || junctions.contains(p.$2);
    final ordered = [
      ...pairs.where(touchesJunction),
      ...pairs.where((p) => !touchesJunction(p)),
    ];

    // Number the rooms outward from the entrance.
    final group = {for (final c in cells) c: c};
    final kept = <(Point<int>, Point<int>, bool)>[];
    for (final (a, b) in ordered) {
      final joins = group[a] != group[b];
      if (joins) {
        final from = group[b]!, to = group[a]!;
        for (final c in cells) {
          if (group[c] == from) group[c] = to;
        }
      }
      if (joins || touchesJunction((a, b)) || d.chance(.5)) {
        kept.add((a, b, joins));
      }
    }
    final order = <Point<int>>[first];
    for (var i = 0; i < order.length; i++) {
      for (final (a, b, _) in kept) {
        if (a == order[i] && !order.contains(b)) order.add(b);
        if (b == order[i] && !order.contains(a)) order.add(a);
      }
    }
    final index = <Point<int>, int>{};
    for (final c in order.where((c) => !junctions.contains(c))) {
      index[c] = index.length;
    }
    for (final c in junctions) {
      index[c] = index.length;
    }

    final links = [
      for (final (a, b, joins) in kept)
        PathLink(
          index[a]!,
          index[b]!,
          joins || touchesJunction((a, b))
              ? PathKind.open
              : switch (d.d(10)) {
                  <= 4 => PathKind.open,
                  <= 7 => PathKind.conditional,
                  _ => PathKind.hidden,
                },
        ),
    ];
    // Some dead ends become secret or blocked rooms.
    int degree(int i) => links.where((l) => l.a == i || l.b == i).length;
    final ends = [
      for (var i = 1; i < n; i++)
        if (degree(i) == 1) i,
    ]..shuffle(d.rng);
    for (final (k, e) in ends.take(2).indexed) {
      links.firstWhere((l) => l.a == e || l.b == e).kind = k == 0
          ? PathKind.hidden
          : PathKind.conditional;
    }
    if (!links.any((l) => l.kind == PathKind.hidden) ||
        !links.any((l) => l.kind == PathKind.conditional)) {
      return null;
    }

    // A key or clue must be somewhere the party can already reach.
    final open = reachable(
      0,
      links,
      (l) => l.kind == PathKind.open,
    ).where((i) => i < n).toList();
    final hidden = Deck(d, _hidden), conditional = Deck(d, _conditional);
    for (final l in links) {
      if (l.kind == PathKind.open) continue;
      l.note = (l.kind == PathKind.hidden ? hidden : conditional)
          .draw()
          .replaceAll('{k}', 'room ${d.pick(open) + 1}');
    }

    // Grid to map units, trimmed to the rows and columns in use.
    final minX = cells.map((c) => c.x).reduce(min);
    final maxX = cells.map((c) => c.x).reduce(max);
    final minY = cells.map((c) => c.y).reduce(min);
    final maxY = cells.map((c) => c.y).reduce(max);
    final w = min(190.0, (mapSize.width - 40) / (maxX - minX + 1));
    final h = min(140.0, (mapSize.height - 40) / (maxY - minY + 1));
    final left = (mapSize.width - w * (maxX - minX + 1)) / 2;
    final top = (mapSize.height - h * (maxY - minY + 1)) / 2;
    final byIndex = index.keys.toList();
    final sizes = <Size>[], shapes = <int>[];
    for (final _ in byIndex) {
      final shape = switch (d.d(6)) {
        1 => 1,
        2 => 2,
        _ => 0,
      };
      final rh = h * d.range(.56, .68);
      sizes.add(
        shape == 1 ? Size(rh * 1.1, rh * 1.1) : Size(w * d.range(.58, .74), rh),
      );
      shapes.add(shape);
    }
    return _Layout(
      n,
      [
        for (final c in byIndex)
          Offset(left + (c.x - minX + .5) * w, top + (c.y - minY + .5) * h),
      ],
      sizes,
      shapes,
      links,
    );
  }
}
