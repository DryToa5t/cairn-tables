import '../data/people_tables.dart';
import 'dice.dart';

/// Everything the drawing needs to know about a character.
class Look {
  const Look({
    required this.seed,
    required this.hair,
    required this.face,
    required this.physique,
    required this.skin,
    required this.outfit,
    required this.hat,
    required this.held,
    required this.age,
    this.quirk = '',
    this.clothing = '',
  });

  final int seed;
  final String hair, face, physique, skin, outfit, hat, held, quirk, clothing;
  final int age;

  Map<String, Object> toJson() => {
    'seed': seed, 'hair': hair, 'face': face, 'physique': physique,
    'skin': skin, 'outfit': outfit, 'hat': hat, 'held': held, 'age': age,
    'quirk': quirk, 'clothing': clothing, //
  };

  factory Look.fromJson(Map<String, dynamic> j) => Look(
    seed: j['seed'] as int,
    hair: j['hair'] as String,
    face: j['face'] as String,
    physique: j['physique'] as String,
    skin: j['skin'] as String,
    outfit: j['outfit'] as String,
    hat: j['hat'] as String,
    held: j['held'] as String,
    age: j['age'] as int,
    quirk: j['quirk'] as String,
    clothing: j['clothing'] as String,
  );
}

class Person {
  const Person({
    required this.name,
    required this.role,
    required this.stats,
    required this.details,
    required this.hook,
    required this.look,
    this.rate,
  });

  final String name;
  final String role;

  /// Full stat line, gear included.
  final String stats;
  final List<(String, String)> details;
  final String hook;
  final Look look;

  /// Daily rate in gp. Hirelings only.
  final int? rate;

  bool get isHireling => rate != null;

  String toText() => [
    '$name, ${role.toLowerCase()}${rate == null ? '' : ' ($rate gp per day)'}',
    stats,
    for (final (label, value) in details) '$label: $value',
    '${isHireling ? 'For hire' : 'Hook'}: $hook',
  ].join('\n');

  Map<String, Object?> toJson() => {
    'name': name,
    'role': role,
    'stats': stats,
    'details': [
      for (final (a, b) in details) [a, b],
    ],
    'hook': hook,
    'look': look.toJson(),
    'rate': rate,
  };

  factory Person.fromJson(Map<String, dynamic> j) => Person(
    name: j['name'] as String,
    role: j['role'] as String,
    stats: j['stats'] as String,
    details: [
      for (final d in j['details'] as List)
        ((d as List)[0] as String, d[1] as String),
    ],
    hook: j['hook'] as String,
    look: Look.fromJson(j['look'] as Map<String, dynamic>),
    rate: j['rate'] as int?,
  );
}

/// 2d6 reaction table, Player's Guide p. 63.
String reaction(int total) => switch (total) {
  2 => 'Hostile',
  <= 5 => 'Wary',
  <= 8 => 'Curious',
  <= 11 => 'Kind',
  _ => 'Helpful',
};

String _stats(Dice d, Kit kit) => [
  '${d.d(6)} HP',
  if (kit.armor > 0) '${kit.armor} Armor',
  '${d.roll(3, 6)} STR',
  '${d.roll(3, 6)} DEX',
  '${d.roll(3, 6)} WIL',
  kit.gear,
].join(', ');

/// Rolls [count] NPCs on the NPC Tables (Warden's Guide p. 186), with no
/// repeated name, background, quirk or goal in the set.
List<Person> rollNpcs(Dice d, {int count = 5}) {
  final names = d.sample(npcNames, count);
  final kits = d.sample(npcBackgrounds, count);
  final quirks = d.sample(npcQuirks, count);
  final goals = d.sample(npcGoals, count);
  final vices = d.sample(npcVices, count);
  final virtues = d.sample(npcVirtues, count);
  return [
    for (var i = 0; i < count; i++)
      () {
        final kit = kits[i];
        final quirk = quirks[i];
        final total = d.roll(2, 6);
        return Person(
          name: names[i],
          role: kit.name,
          stats: _stats(d, kit),
          details: [
            ('Quirk', quirk),
            ('Goal', goals[i].$1),
            ('Virtue / vice', '${virtues[i]} / ${vices[i].$1.toLowerCase()}'),
            ('Attitude', '${reaction(total)} ($total)'),
          ],
          hook: '${d.pick(goals[i].$2)} ${vices[i].$2}',
          look: Look(
            seed: d.rng.nextInt(1 << 30),
            hair: quirk == 'Bald'
                ? 'Bald'
                : d.pick(hairs.where((h) => h != 'Bald').toList()),
            face: d.pick(faces),
            physique: switch (quirk) {
              'Muscular' || 'Strong' => 'Brawny',
              'Gaunt' => 'Scrawny',
              _ => d.pick(physiques),
            },
            skin: d.pick(const ['Soft', 'Weathered', 'Tanned', 'Rosy']),
            outfit: kit.outfit,
            hat: _hatFor(kit, quirk),
            held: kit.held,
            age: quirk == 'Young' ? 17 : 22 + d.rng.nextInt(45),
            quirk: quirk,
          ),
        );
      }(),
  ];
}

/// A hat would hide some quirks, so those characters go without.
String _hatFor(Kit kit, String quirk) =>
    const {'Bald', 'Missing ear', 'Notable hair'}.contains(quirk)
    ? ''
    : kit.hat;

/// Rolls [count] hirelings: a role from the Marketplace, 3d6 for each
/// attribute, 1d6 HP and the Character Traits tables (Player's Guide p. 63).
List<Person> rollHirelings(Dice d, {int count = 5}) {
  final names = d.sample(npcNames, count);
  final roles = d.sample(hirelingRoles, count);
  final reasons = d.sample(hirelingReasons, count);
  return [
    for (var i = 0; i < count; i++)
      () {
        final HirelingRole(:kit, :rate, :skill) = roles[i];
        final physique = d.pick(physiques), skin = d.pick(skins);
        final hair = d.pick(hairs), face = d.pick(faces);
        final speech = d.pick(speeches), clothing = d.pick(clothings);
        final virtue = d.pick(traitVirtues), vice = d.pick(traitVices);
        final age = d.roll(2, 20) + 10;
        return Person(
          name: names[i],
          role: kit.name,
          rate: rate,
          stats: _stats(d, kit),
          details: [
            ('Skill', skill),
            (
              'Looks',
              '$physique build, ${skin.toLowerCase()} skin, '
                  '${hair == 'Bald' ? 'bald' : '${hair.toLowerCase()} hair'}, '
                  '${face.toLowerCase()} face, age $age',
            ),
            ('Manner', '$speech speech, ${clothing.toLowerCase()} clothes'),
            ('Virtue / vice', '$virtue / ${vice.toLowerCase()}'),
          ],
          hook: reasons[i],
          look: Look(
            seed: d.rng.nextInt(1 << 30),
            hair: hair,
            face: face,
            physique: physique,
            skin: skin,
            outfit: kit.outfit,
            hat: hair == 'Bald' && !kit.hat.startsWith('helmet') ? '' : kit.hat,
            held: kit.held,
            age: age,
            clothing: clothing,
          ),
        );
      }(),
  ];
}
