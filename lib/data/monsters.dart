// Stat blocks from the Cairn 2e Warden's Guide bestiary, pp. 77 and 82-105
// (CC BY-SA 4.0, Yochai Gal). Notes are shortened.

class Monster {
  const Monster(this.name, this.stats, this.note, {this.subjectOverride});
  final String name;
  final String stats;
  final String note;
  final String? subjectOverride;

  /// Start of a sentence about one of these: "The ettin".
  String get subject => subjectOverride ?? 'The ${name.toLowerCase()}';
}

const _all = <Monster>[
  Monster(
    'Acolyte',
    '4 HP, 1 Armor, 8 STR, 11 DEX, 14 WIL, ceremonial dagger (d6)',
    'Carries a holy symbol (Ward once per day).',
  ),
  Monster(
    'Aranea',
    '6 HP, 13 STR, 12 DEX, 15 WIL, bite (d8)',
    'Spider that takes human form at will. Casts Charm and Command. Fire damage against it is enhanced.',
  ),
  Monster(
    'Bandit',
    '4 HP, 1 Armor, 12 STR, 12 DEX, 9 WIL, shortsword (d6) or short bow (d6)',
    'Four or more are a detachment, with a leader (2 Armor). If the leader dies, the others flee.',
  ),
  Monster(
    'Banshee',
    '8 HP, 6 STR, 12 DEX, 15 WIL, ghostly touch (d8)',
    'Wail: anyone in earshot makes a WIL save or falls unconscious. Iron damage is enhanced.',
  ),
  Monster(
    'Basilisk',
    '10 HP, 1 Armor, 12 STR, 13 DEX, 13 WIL, bite (d10)',
    'Attacks facing it are impaired. Its gaze turns a target to stone over three rounds.',
  ),
  Monster(
    'Blink Dog',
    '5 HP, 11 STR, 14 DEX, 5 WIL, bite (d6)',
    'Phases out of reality at will. Melee attacks against it are impaired.',
  ),
  Monster(
    'Blood Elk',
    '4 HP, 12 STR, 13 DEX, 5 WIL, horns (d8)',
    'Always hungry. Critical damage: gores the victim.',
  ),
  Monster(
    'Boggart',
    '3 HP, 4 STR, 17 DEX, 13 WIL',
    'Hairy trickster. Knowing its true name gives control over it.',
  ),
  Monster(
    'Bone Construct',
    '8 HP, 3 Armor, 15 STR, 5 DEX, 3 WIL, sharpened arms (d8+d8), detachment',
    'Mindless guardian. Attacks anyone but its creator.',
  ),
  Monster(
    'Bugbear',
    '8 HP, 1 Armor, 14 STR, 12 DEX, 11 WIL, club (d8)',
    'Prefers stealth and trickery. Often leads goblins.',
  ),
  Monster(
    'Burrowing Horror',
    '6 HP, 1 Armor, 16 STR, 11 DEX, 4 WIL, bite (d10), acid squirt (d8, blast)',
    'Ambushes from below. Critical damage: target loses a body part (d6: 1 head, 2-4 leg, 5-6 arm).',
  ),
  Monster(
    'Cave Locust',
    '2 HP, 6 STR, 12 DEX, 3 WIL, bite (d6)',
    'Blends in with stone. Shrieks loudly when threatened.',
  ),
  Monster(
    'Centaur',
    '6 HP, 1 Armor, 14 STR, 12 DEX, 14 WIL, spear (d8) or short bow (d6)',
    'Rarely found alone.',
  ),
  Monster(
    'Cobblehound',
    '12 HP, 2 Armor, 14 STR, 1 DEX, 8 WIL, bite (d10)',
    'Immobile stone guardian. Cannot be persuaded, but loves a good bone.',
  ),
  Monster(
    'Creeping Vines',
    '8 HP, 10 STR, 12 DEX, 2 WIL, vines (d4, blast)',
    'Look like normal vines. Critical damage: target is hauled up and strangled within minutes.',
    subjectOverride: 'A mass of creeping vines',
  ),
  Monster(
    'Crypt Guardian',
    '12 HP, 12 STR, 11 DEX, 14 WIL, ethereal claws (d8+d8)',
    'Leaves the undisturbing alone. Non-magical attacks are impaired. Can teleport a target to a nearby room.',
  ),
  Monster(
    'Dryad',
    '4 HP, 8 STR, 12 DEX, 14 WIL, knotted arms (d6)',
    'Bound to its tree. Befuddles: WIL save each round to break free.',
  ),
  Monster(
    'Ettin',
    '10 HP, 16 STR, 8 DEX, 6 WIL, club (d10)',
    'Two heads. Cannot be surprised.',
  ),
  Monster(
    'Eye of Terror',
    '15 HP, 9 STR, 8 DEX, 16 WIL, bite (d8)',
    'Casts Charm, Phobia, Telekinesis, Sleep, Shuffle and Vision at will. Magic against it needs a WIL save.',
  ),
  Monster(
    'Frost Elf',
    '14 HP, 1 Armor, 8 STR, 13 DEX, 14 WIL, icicle dagger (d6)',
    'Resists most magic. Casts Sleep, Teleport and Detect Magic at will.',
  ),
  Monster(
    'Gargoyle',
    '8 HP, 3 Armor, 14 STR, 4 DEX, 12 WIL, claws (d8+d8)',
    'Frozen in place by sunlight. Immune to charms and magical sleep.',
  ),
  Monster(
    'Gelatinous Ooze',
    '8 HP, 1 Armor, 15 STR, 6 DEX, 3 WIL, devouring touch (d8)',
    'Critical damage: target is engulfed, losing d6 STR per round.',
  ),
  Monster(
    'Ghost',
    '8 HP, 14 STR, 12 DEX, 15 WIL, life drain (d6)',
    'Harmed only by magic and certain rites. Critical damage: WIL save or be possessed.',
  ),
  Monster(
    'Ghoul',
    '6 HP, 14 STR, 8 DEX, 3 WIL, elongated claws (d6+d6)',
    'Critical damage: target is deprived and dies in d4 days unless treated.',
  ),
  Monster(
    'Giant Scorpion',
    '8 HP, 1 Armor, 11 STR, 12 DEX, 4 WIL, claws (d10+d10)',
    'Critical damage: poison deals d8 more STR damage, permanently.',
  ),
  Monster(
    'Goblin',
    '4 HP, 8 STR, 12 DEX, 8 WIL, dagger (d6) or sling (d6)',
    'Avoids fair fights. Hits and runs.',
  ),
  Monster(
    'Green Dragon',
    '12 HP, 2 Armor, 14 STR, 15 DEX, 18 WIL, bite (d12), detachment',
    'Chlorine gas: DEX save or lose 1d4 STR and become deprived.',
  ),
  Monster(
    'Griffon',
    '7 HP, 14 STR, 15 DEX, 12 WIL, claws (d6+d6), detachment',
    'Dives at great speed. Can be trained if taken young.',
  ),
  Monster(
    'Grizzly Bear',
    '6 HP, 15 STR, 13 DEX, 5 WIL, claws (d8+d8)',
    'Critical damage: a bite for d6 more STR damage.',
  ),
  Monster(
    'Harpy',
    '8 HP, 7 STR, 12 DEX, 14 WIL, claws (d6+d6)',
    'Song: WIL save or be charmed into defending it.',
  ),
  Monster(
    'Hellhound',
    '8 HP, 12 STR, 15 DEX, 9 WIL, bite (d8), fire breath (d6, blast)',
    'Immune to fire. Its bite melts iron.',
  ),
  Monster(
    'Hobgoblin',
    '6 HP, 2 Armor, 14 STR, 8 DEX, 11 WIL, mace (d8)',
    'Damage is enhanced when an ally is fighting the same foe.',
  ),
  Monster(
    'Hooded Men',
    '12 HP, 9 STR, 12 DEX, 14 WIL, leystaff (d8)',
    'Watchers of the Wood. Critical damage: 1d4 WIL damage. Each carries two spellbooks.',
    subjectOverride: 'One of the hooded men',
  ),
  Monster(
    'Hydra',
    '12 HP, 2 Armor, 13 STR, 7 DEX, 12 WIL, bite (d12, blast), detachment',
    'Loses one of nine heads on critical damage, and fights until none remain.',
  ),
  Monster(
    'Invisible Stalker',
    '8 HP, 12 STR, 12 DEX, 15 WIL, fists (d4+d4)',
    'Invisible and silent. Attacks deal direct STR damage (less Armor).',
  ),
  Monster(
    'Killer Bees',
    '6 HP, 6 STR, 14 DEX, 8 WIL, sting (d6), detachment',
    'Lodged stingers deal d4 each round until removed. Honey heals 1d6 STR (3 uses).',
    subjectOverride: 'A swarm of killer bees',
  ),
  Monster(
    'Kobold',
    '3 HP, 8 STR, 13 DEX, 4 WIL, bite (d6), spear (d8)',
    'Uses traps and ambushes. Harmed by direct sunlight.',
  ),
  Monster(
    'Lamia',
    '6 HP, 11 STR, 12 DEX, 16 WIL, toothy bite (d8)',
    'Creates illusions and charms at will. Critical damage: d6 WIL damage and enthralled.',
  ),
  Monster(
    'Lich',
    '14 HP, 1 Armor, 8 STR, 8 DEX, 18 WIL, soul dagger (d8)',
    'Bound to an artifact guarded by at least d6 undead. Carries up to six spellbooks.',
  ),
  Monster(
    'Manticore',
    '6 HP, 15 STR, 14 DEX, 12 WIL, claws (d6+d6), tail spike (d8)',
    'Throws its tail spikes. Each is worth 150gp to a collector.',
  ),
  Monster(
    'Mimic',
    '9 HP, 2 Armor, 13 STR, 6 DEX, 12 WIL, bite (d8)',
    'Disguised as an object. Surprises anyone who comes near. Its saliva is extremely sticky.',
  ),
  Monster(
    'Mind Lasher',
    '12 HP, 8 STR, 12 DEX, 18 WIL, tentacles (d6, blast)',
    'Mind blast: WIL save or lose 1d4 WIL and be paralyzed.',
  ),
  Monster(
    'Minotaur',
    '12 HP, 1 Armor, 16 STR, 12 DEX, 8 WIL, two-handed axe (d10), charge (d12)',
    'Superb tracker by scent. Never lost.',
  ),
  Monster(
    'Mummy',
    '6 HP, 12 STR, 8 DEX, 6 WIL, necrotic touch (d10)',
    'Critical damage: mummy rot. No STR recovery until cured.',
  ),
  Monster(
    'Naga',
    '6 HP, 1 Armor, 14 STR, 12 DEX, 14 WIL, sword (d6), bite (d10)',
    'Gaze hypnotizes those who face it, but cannot compel violence.',
  ),
  Monster(
    'Night Cat',
    '6 HP, 9 STR, 14 DEX, 5 WIL, claws (d6+d6)',
    'Hunts in packs at night. Critical damage: starts to eat the target (d4 STR).',
  ),
  Monster(
    'Nightmare',
    '8 HP, 15 STR, 12 DEX, 8 WIL, flaming hooves (d8+d8)',
    'Thick smoke impairs melee attacks against it.',
  ),
  Monster(
    'Ogre',
    '6 HP, 1 Armor, 16 STR, 8 DEX, 6 WIL, club (d10)',
    'Easily impressed by shiny things.',
  ),
  Monster(
    'Owlbear',
    '9 HP, 16 STR, 12 DEX, 5 WIL, beak (d10), claws (d8+d8)',
    'Critical damage: a piece of armor is destroyed.',
  ),
  Monster(
    'Phoenix',
    '4 HP, 15 STR, 13 DEX, 12 WIL, talons (d10+d10)',
    'Explodes when killed. Reborn from the ashes in 1d3 days.',
  ),
  Monster(
    'Pixie',
    '3 HP, 3 STR, 15 DEX, 13 WIL',
    'Naturally invisible. Casts Sleep and Masquerade at will.',
  ),
  Monster(
    'Purple Worm',
    '18 HP, 1 Armor, 18 STR, 8 DEX, 6 WIL, bite (d12), detachment',
    'Critical damage: target is devoured, taking d8 STR damage from acid.',
  ),
  Monster(
    'Red Cap',
    '6 HP, 6 STR, 12 DEX, 8 WIL, dual sickles (d6+d6)',
    'Ignores those with little to live for. Critical damage restores its own STR.',
  ),
  Monster(
    'Reptilian',
    '5 HP, 1 Armor, 14 STR, 12 DEX, 5 WIL, bone spear (d8)',
    'Lives in large tribes. Eats anything, including people.',
  ),
  Monster(
    'Root Goblin',
    '4 HP, 8 STR, 14 DEX, 8 WIL, spear (d6)',
    'Prizes spellbooks and is always willing to trade.',
  ),
  Monster(
    'Rust Monster',
    '5 HP, 16 STR, 13 DEX, 5 WIL, bite (d6)',
    'Its antennae turn mundane metal to rust at a touch.',
  ),
  Monster(
    'Shadow',
    '14 HP, 1 STR, 18 DEX, 14 WIL, draining touch (d6, ignores armor)',
    'Unharmed by mundane attacks. Critical damage: d4 STR. At 0 STR the target becomes a shadow.',
  ),
  Monster(
    'Shambling Mound',
    '9 HP, 15 STR, 6 DEX, 8 WIL, tendrils (d8+d8), detachment',
    'Critical damage: target is swallowed whole and dragged away.',
  ),
  Monster(
    'Skeleton',
    '5 HP, 1 Armor, 8 STR, 13 DEX, 0 WIL, rusty sword (d6) or bow (d6)',
    'Reforms unless its bones are scattered.',
  ),
  Monster(
    'Sky Giant',
    '12 HP, 1 Armor, 16 STR, 12 DEX, 14 WIL, mace (d10), detachment',
    'Wrapped in wind. Missile attacks against it are impaired.',
  ),
  Monster(
    'Sphinx',
    '18 HP, 12 STR, 13 DEX, 18 WIL, claws (d8+d8, blast), beak (d10)',
    'Immune to magic. Poses riddles. Roar: WIL save or flee.',
  ),
  Monster(
    'Swine Thing',
    '9 HP, 16 STR, 8 DEX, 13 WIL, gore (d6+d6)',
    'Looks human by day. Charm: WIL save each round to break free.',
  ),
  Monster(
    'Titan',
    '18 HP, 3 Armor, 16 STR, 15 DEX, 18 WIL, lightning sword (d12), detachment',
    'Can levitate, change shape and sculpt the elements.',
  ),
  Monster(
    'Treant',
    '10 HP, 3 Armor, 15 STR, 3 DEX, 12 WIL, roots (d8+d8, blast)',
    'Thousands of years old. Speaks slowly.',
  ),
  Monster(
    'Troll',
    '14 HP, 1 Armor, 14 STR, 12 DEX, 4 WIL, claw (d8), club (d10)',
    'Fights on until 0 STR. Regenerates unless its head is burned or bathed in acid.',
  ),
  Monster(
    'Unicorn',
    '6 HP, 14 STR, 12 DEX, 14 WIL, horn (d10, ignores armor)',
    'Timid but proud. Its hair heals and is worth a small fortune.',
  ),
  Monster(
    'Vampire',
    '12 HP, 1 Armor, 14 STR, 12 DEX, 16 WIL, bite (d10)',
    'Regains 6 HP when it bites. Truly killed only by sunlight or by destroying its coffin.',
  ),
  Monster(
    'Viper',
    '3 HP, 5 STR, 12 DEX, 3 WIL, bite (d6)',
    'Critical damage: poisoned, dying in 1d12 hours without a cure.',
  ),
  Monster(
    'Warp Panther',
    '8 HP, 13 STR, 16 DEX, 12 WIL, tentacles (d8+d8, blast), bite (d10)',
    'Teleports short distances. Hates Blink Dogs.',
  ),
  Monster(
    'Warrior Snail',
    '4 HP, 2 Armor, 14 STR, 6 DEX, 3 WIL, tentacles (d8+d8)',
    'Some shells reflect magical attacks.',
  ),
  Monster(
    'Water Elemental',
    '14 HP, 15 STR, 16 DEX, 4 WIL, spray (d8)',
    'Mundane attacks are impaired. Critical damage: target drowns in three rounds.',
  ),
  Monster(
    'Werewolf',
    '8 HP, 15 STR, 14 DEX, 6 WIL, claws (d6+d6), bite (d8)',
    'Mundane attacks are impaired. Silver is enhanced. Critical damage: lycanthropy.',
  ),
  Monster(
    'Wight',
    '12 HP, 3 Armor, 16 STR, 8 DEX, 12 WIL, longsword (d10)',
    'Leads lesser undead. Critical damage: STR loss is permanent on a failed save.',
  ),
  Monster(
    'Will-o-Wisp',
    '3 HP, 6 STR, 17 DEX, 12 WIL',
    'Cool flame that leads travelers astray, to a corpse, or home again.',
  ),
  Monster(
    'Wolf',
    '6 HP, 12 STR, 14 DEX, 8 WIL, bite (d8)',
    'Can be trained with effort if caught young.',
  ),
  Monster(
    'Wood Troll',
    '10 HP, 15 STR, 12 DEX, 7 WIL, bite (d8), club (d10)',
    'Regenerates unless burned or taken out of the forest.',
  ),
  Monster(
    'Zombie',
    '2 HP, 12 STR, 6 DEX, 3 WIL, jagged nails (d6)',
    'Rises again unless utterly destroyed. Critical damage: infected and deprived.',
  ),
];

final Map<String, Monster> monsters = {for (final m in _all) m.name: m};

/// Dungeon monster table (Warden's Guide p. 44), with bestiary creatures that
/// fit each group.
const dungeonMonsterGroups = <(String, List<String>)>[
  ('Avian', ['Griffon', 'Harpy', 'Phoenix']),
  ('Beast', ['Rust Monster', 'Warp Panther', 'Wolf', 'Viper']),
  ('Behemoth', ['Purple Worm', 'Hydra']),
  ('Construct', ['Bone Construct', 'Cobblehound', 'Gargoyle']),
  ('Demon', ['Hellhound', 'Nightmare']),
  ('Extraplanar', ['Mind Lasher', 'Titan', 'Blink Dog']),
  ('Fey', ['Red Cap', 'Boggart', 'Frost Elf', 'Pixie']),
  ('Giant', ['Ogre', 'Ettin', 'Troll', 'Sky Giant']),
  ('Goblinoid', ['Goblin', 'Hobgoblin', 'Bugbear', 'Root Goblin']),
  ('Humanoid', ['Acolyte', 'Bandit', 'Hooded Men', 'Kobold']),
  ('Hybrid', ['Minotaur', 'Manticore', 'Lamia', 'Owlbear']),
  ('Incorporeal', ['Ghost', 'Shadow', 'Banshee', 'Will-o-Wisp']),
  ('Insectoid', ['Burrowing Horror', 'Cave Locust', 'Giant Scorpion']),
  ('Lizard', ['Basilisk', 'Reptilian', 'Green Dragon']),
  ('Magical', ['Invisible Stalker', 'Water Elemental', 'Lich']),
  ('Mythical', ['Sphinx', 'Unicorn', 'Phoenix']),
  ('Plant', ['Creeping Vines', 'Shambling Mound', 'Treant']),
  ('Shape Shifter', ['Mimic', 'Werewolf', 'Swine Thing', 'Aranea']),
  (
    'Undead',
    [
      'Skeleton',
      'Zombie',
      'Ghoul',
      'Mummy',
      'Wight',
      'Vampire',
      'Crypt Guardian',
    ],
  ),
  ('Unusual', ['Gelatinous Ooze', 'Eye of Terror', 'Warrior Snail']),
];
