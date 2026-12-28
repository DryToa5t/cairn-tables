// NPC tables: Cairn 2e Warden's Guide p. 186. Character traits and hirelings:
// Player's Guide pp. 10-11 and 16. Text CC BY-SA 4.0, Yochai Gal.
// Gear kits, hooks and twists are original additions to fit the rolls.

const npcNames = <String>[
  'Alaric', 'Carver', 'Cleaver', 'Darnel', 'Eoin', 'Evander', 'Glyph',
  'Hemlock', 'Herald', 'Lisbeth', 'Lucian', 'Luna', 'Lysander', 'Marius',
  'Mend', 'Milo', 'Neria', 'Pan', 'Quill', 'Seraphine', //
  'Ainsley', 'Azura', 'Brave', 'Callan', 'Cedric', 'Crow', 'Finch', 'Gunnar',
  'Harper', 'Liora', 'Lira', 'Lorelai', 'Lysandra', 'Marcellus', 'Shade',
  'Shroud', 'Spade', 'Spike', 'Tanner', 'Thyme', //
  'Alder', 'Alistair', 'Caius', 'Dain', 'Dax', 'Dorian', 'Godric', 'Harkin',
  'Hildred', 'Kael', 'Kavi', 'Mariner', 'Nazira', 'Onyx', 'Rolan', 'Rush',
  'Sky', 'Storm', 'Taros', 'Thaddeus',
];

const npcQuirks = <String>[
  'Alert',
  'Bald',
  'Bright eyes',
  'Broad face',
  'Crooked teeth',
  'Gaunt',
  'Good posture',
  'Grimy',
  'Harsh voice',
  'Heavy brow',
  'Limps',
  'Missing ear',
  'Muscular',
  'Notable hair',
  'Pleasant voice',
  'Squints',
  'Strong',
  'Thick eyebrows',
  'Tired',
  'Young',
];

const npcVirtues = <String>[
  'Cautious',
  'Compassionate',
  'Connected',
  'Courageous',
  'Disciplined',
  'Discreet',
  'Honest',
  'Intelligent',
  'Judicious',
  'Loyal',
  'Methodical',
  'Meticulous',
  'Polite',
  'Popular',
  'Pragmatic',
  'Resourceful',
  'Suave',
  'Shrewd',
  'Tenacious',
  'Witty',
];

/// Vice, then the complication it adds to a hook.
const npcVices = <(String, String)>[
  ('Aloof', 'Will not say why it matters, and seems bored by the question.'),
  ('Corrupt', 'Has already taken a bribe from the other side.'),
  ('Craven', 'Will bolt at the first sign of trouble.'),
  ('Cruel', 'Does not care who gets hurt, and says so.'),
  ('Cynical', 'Fully expects the party to fail or cheat.'),
  ('Deceptive', 'One important detail of the story is a lie.'),
  ('Greedy', 'Plans to keep everything found along the way.'),
  ('Impulsive', 'Has already started, without a plan.'),
  ('Incompetent', 'Has tried twice already and made it worse both times.'),
  ('Inflexible', 'It must be done one exact way, however foolish.'),
  ('Manipulative', 'Is telling a rival party the very same story.'),
  ('Mercurial', 'Jokes one minute and sulks the next.'),
  ('Naive', 'Trusts a friendly stranger who is clearly behind the trouble.'),
  ('Pedantic', 'Will correct every small mistake the party makes.'),
  ('Ruthless', 'Has left the last helpers behind to die.'),
  ('Sarcastic', 'Insults the very people whose help is needed.'),
  ('Selfish', 'Will take all the credit and most of the reward.'),
  ('Stubborn', 'Refuses to hear that the plan rests on a false rumor.'),
  ('Vain', 'Cares most about how the story will be told afterward.'),
  ('Xenophobic', 'Overcharges outsiders and watches them closely.'),
];

/// Goal, then two possible hooks.
const npcGoals = <(String, List<String>)>[
  (
    'Ascension',
    [
      'Seeks a hidden stair said to lead up out of the mortal world.',
      'Needs three witnesses for a rite that will make a saint, or a corpse.',
    ],
  ),
  (
    'Cleansing',
    [
      'Wants a haunted manor cleared of its dead.',
      'Is looking for someone to burn out a rot spreading beneath the village.',
    ],
  ),
  (
    'Conservation',
    [
      'Wants poachers driven off before the last white stag is killed.',
      'Needs an ancient tree guarded until the loggers give up.',
    ],
  ),
  (
    'Defense',
    [
      'Needs hands to hold a bridge for one night.',
      'Says something is digging up into the graveyard, and wants it stopped.',
    ],
  ),
  (
    'Domination',
    [
      'Offers a generous split on a job that would leave one person in charge.',
      'Wants a rival humbled in public, before the next market day.',
    ],
  ),
  (
    'Enrichment',
    [
      'Knows where a tax wagon went into the river, and wants a crew.',
      'Is selling shares in a mine that nobody has come back from.',
    ],
  ),
  (
    'Expansion',
    [
      'Wants the land past the standing stones mapped and claimed.',
      'Is trying to widen a fairy ring, and needs help measuring it.',
    ],
  ),
  (
    'Freedom',
    [
      'Needs a friend broken out of a jail before the next hanging.',
      'Is bound by an old contract, and wants the only copy stolen.',
    ],
  ),
  (
    'Healing',
    [
      'Is following every rumor of a cure for a sick friend.',
      'Needs a rare moss that grows only where someone has drowned.',
    ],
  ),
  (
    'Integration',
    [
      'Wants the village to accept a family of goblins as neighbors.',
      'Needs a go-between to arrange a wedding with the folk of the Wood.',
    ],
  ),
  (
    'Justice',
    [
      'Is hunting whoever let an innocent person hang.',
      'Has proof of a crime, and needs it carried safely to a judge.',
    ],
  ),
  (
    'Peace',
    [
      'Is trying to get two feuding families to share one table.',
      'Needs a hostage exchanged at dawn, with no blood spilled.',
    ],
  ),
  (
    'Power',
    [
      'Has half of a Relic, and knows who carries the other half.',
      'Wants a name whispered in the ear of something buried.',
    ],
  ),
  (
    'Preservation',
    [
      'Is the only one who can save the old village bell, given the right metal.',
      'Wants a flooding library emptied, one armful at a time.',
    ],
  ),
  (
    'Purification',
    [
      'Seeks help purifying a fouled spring.',
      'Needs salt from a drowned chapel to wash a curse away.',
    ],
  ),
  (
    'Redemption',
    [
      'Was exiled for abandoning kin, and needs a deed big enough to go home.',
      'Wants to return a stolen relic without being seen.',
    ],
  ),
  (
    'Revenge',
    [
      'Has found the captain who burned the farm, and wants company.',
      'Will pay for the location of a former partner.',
    ],
  ),
  (
    'Survival',
    [
      'Has been marked for death, and must last until the new moon.',
      'Needs food carried to a camp that must not be found.',
    ],
  ),
  (
    'Unity',
    [
      'Is trying to get two gangs to share one territory.',
      'Wants the scattered pieces of a banner brought together again.',
    ],
  ),
  (
    'Wealth',
    [
      'Has a treasure map, and only just learned it is upside down.',
      'Is buying up every silver mirror in town, at twice the price.',
    ],
  ),
];

/// What a background or role wears and carries. [outfit], [hat] and [held]
/// also drive the drawing.
class Kit {
  const Kit(
    this.name,
    this.gear, {
    this.armor = 0,
    this.outfit = 'tunic',
    this.hat = '',
    this.held = '',
  });
  final String name;
  final String gear;
  final int armor;
  final String outfit;
  final String hat;
  final String held;
}

const npcBackgrounds = <Kit>[
  Kit(
    'Academic',
    'staff (d6), ink-stained notes',
    outfit: 'robe',
    hat: 'cap',
    held: 'book',
  ),
  Kit(
    'Assassin',
    'two daggers (d6+d6), vial of poison',
    outfit: 'cloak',
    hat: 'hood',
    held: 'dagger',
  ),
  Kit(
    'Blacksmith',
    'hammer (d6), leather apron',
    outfit: 'apron',
    held: 'hammer',
  ),
  Kit(
    'Farmer',
    'sickle (d6), sack of turnips',
    outfit: 'tunic',
    hat: 'straw',
    held: 'sickle',
  ),
  Kit(
    'General',
    'long sword (d10, bulky), chainmail',
    armor: 2,
    outfit: 'mail',
    hat: 'plume',
    held: 'sword',
  ),
  Kit(
    'Gravedigger',
    'shovel (d6), lantern',
    outfit: 'coat',
    hat: 'brim',
    held: 'shovel',
  ),
  Kit(
    'Guard',
    'halberd (d10, bulky), brigandine',
    armor: 1,
    outfit: 'brigandine',
    hat: 'helmet',
    held: 'halberd',
  ),
  Kit(
    'Healer',
    'staff (d6), bandages (3 uses)',
    outfit: 'robe',
    hat: 'kerchief',
    held: 'staff',
  ),
  Kit('Jailer', 'cudgel (d6), ring of keys', outfit: 'vest', held: 'keys'),
  Kit('Laborer', 'pickaxe (d8, bulky)', outfit: 'tunic', held: 'pickaxe'),
  Kit(
    'Lord',
    'sword (d8), signet ring',
    outfit: 'noble',
    hat: 'circlet',
    held: 'sword',
  ),
  Kit(
    'Merchant',
    'dagger (d6), locked coin box',
    outfit: 'noble',
    hat: 'cap',
    held: 'pouch',
  ),
  Kit(
    'Monk',
    'walking staff (d6), prayer beads',
    outfit: 'habit',
    hat: 'cowl',
    held: 'staff',
  ),
  Kit(
    'Mystic',
    'ritual knife (d6), a water-stained spellbook',
    outfit: 'robe',
    hat: 'hood',
    held: 'book',
  ),
  Kit('Outlander', 'spear (d8), fur cloak', outfit: 'fur', held: 'spear'),
  Kit(
    'Peddler',
    'cudgel (d6), pack full of oddments',
    outfit: 'pack',
    hat: 'brim',
    held: 'pouch',
  ),
  Kit(
    'Politician',
    'dagger (d6), sealed letters',
    outfit: 'noble',
    hat: 'cap',
    held: 'scroll',
  ),
  Kit(
    'Spy',
    'dagger (d6), costume gear',
    outfit: 'cloak',
    hat: 'brim',
    held: 'scroll',
  ),
  Kit(
    'Thief',
    'two daggers (d6+d6), lockpicks',
    outfit: 'cloak',
    hat: 'hood',
    held: 'dagger',
  ),
  Kit('Thug', 'cudgel (d6)', outfit: 'vest', held: 'club'),
];

class HirelingRole {
  const HirelingRole(this.kit, this.rate, this.skill);
  final Kit kit;

  /// Daily rate in gold pieces.
  final int rate;
  final String skill;
}

const hirelingRoles = <HirelingRole>[
  HirelingRole(
    Kit(
      'Alchemist',
      'dagger (d6), antitoxin, common agents',
      outfit: 'apron',
      hat: 'goggles',
      held: 'flask',
    ),
    30,
    'Can name most potions by smell, and brew a few.',
  ),
  HirelingRole(
    Kit(
      'Animal Handler',
      'staff (d6), rope, animal feed',
      outfit: 'vest',
      hat: 'straw',
      held: 'staff',
    ),
    5,
    'Calms beasts and keeps mounts moving.',
  ),
  HirelingRole(
    Kit(
      'Blacksmith',
      'hammer (d6), leather apron, tongs',
      outfit: 'apron',
      held: 'hammer',
    ),
    15,
    'Mends arms and armor given a fire and a night.',
  ),
  HirelingRole(
    Kit(
      'Bodyguard',
      'sword (d8), shield',
      armor: 1,
      outfit: 'vest',
      hat: '',
      held: 'swordshield',
    ),
    10,
    'Stands between you and whatever is coming.',
  ),
  HirelingRole(
    Kit(
      'Local Guide',
      'staff (d6), torches, hand-drawn map',
      outfit: 'cloak',
      hat: 'brim',
      held: 'map',
    ),
    5,
    'Knows the paths, the people and the gossip.',
  ),
  HirelingRole(
    Kit(
      'Lockpick',
      'dagger (d6), lockpicks',
      outfit: 'cloak',
      hat: 'hood',
      held: 'keys',
    ),
    10,
    'Opens doors, chests and the odd window.',
  ),
  HirelingRole(
    Kit(
      'Navigator',
      'dagger (d6), compass, star chart',
      outfit: 'coat',
      hat: 'tricorn',
      held: 'map',
    ),
    10,
    'Finds the way by star, shore or stone.',
  ),
  HirelingRole(
    Kit(
      'Sailor',
      'boathook (d6), rope',
      outfit: 'striped',
      hat: 'kerchief',
      held: 'hook',
    ),
    5,
    'Handles boats, knots and bad weather.',
  ),
  HirelingRole(
    Kit(
      'Scholar',
      'staff (d6), book, ink',
      outfit: 'robe',
      hat: 'cap',
      held: 'book',
    ),
    20,
    'Reads dead languages and remembers dead kings.',
  ),
  HirelingRole(
    Kit(
      'Tracker',
      'bow (d6, bulky), hunting knife (d6)',
      outfit: 'cloak',
      hat: 'hood',
      held: 'bow',
    ),
    5,
    'Reads prints, broken stems and old campfires.',
  ),
  HirelingRole(
    Kit(
      'Trapper',
      'hatchet (d6), two snares',
      outfit: 'fur',
      hat: 'furhat',
      held: 'axe',
    ),
    5,
    'Sets snares, and spots those set by others.',
  ),
  HirelingRole(
    Kit(
      'Veteran Bodyguard',
      'long sword (d10, bulky), chainmail, helmet',
      armor: 3,
      outfit: 'mail',
      hat: 'helmet',
      held: 'sword',
    ),
    20,
    'Has done this before, and has the scars to show it.',
  ),
];

/// Why this hireling is for hire. Original d20 table.
const hirelingReasons = <String>[
  'Owes money to someone patient.',
  'Was cheated by the last party, and wants half the pay up front.',
  'Is saving to buy back the family farm.',
  'Left the last job in the night, and will not say why.',
  'Is looking for a sibling who went into the Wood.',
  'Sends every coin to a child in another town.',
  'Wants a good story to tell before winter.',
  'Was told by a fortune teller to follow the next stranger.',
  'Is wanted two villages over, for something minor.',
  'Outlived a whole crew, and hates being called lucky.',
  'Needs to be out of town by tomorrow.',
  'Lost a wager, and must serve the next party that asks.',
  'Carries a sealed letter that must not be opened.',
  'Wants to learn the trade of someone in the party.',
  'Has a map to somewhere, and will trade it for loyalty.',
  'Is quietly reporting to a local faction.',
  'Refuses to work on Resting Day, whatever the danger.',
  'Has dreamed of the place you are going.',
  'Is far too good at this to be so cheap.',
  'Simply needs the work, and is honest about it.',
];

const physiques = <String>[
  'Athletic',
  'Brawny',
  'Flabby',
  'Lanky',
  'Rugged',
  'Scrawny',
  'Short',
  'Statuesque',
  'Stout',
  'Towering',
];
const skins = <String>[
  'Birthmarked',
  'Marked',
  'Oily',
  'Rosy',
  'Scarred',
  'Soft',
  'Tanned',
  'Tattooed',
  'Weathered',
  'Webbed',
];
const hairs = <String>[
  'Bald',
  'Braided',
  'Curly',
  'Filthy',
  'Frizzy',
  'Long',
  'Luxurious',
  'Oily',
  'Wavy',
  'Wispy',
];
const faces = <String>[
  'Bony',
  'Broken',
  'Chiseled',
  'Elongated',
  'Pale',
  'Perfect',
  'Rakish',
  'Sharp',
  'Square',
  'Sunken',
];
const speeches = <String>[
  'Blunt',
  'Booming',
  'Cryptic',
  'Droning',
  'Formal',
  'Gravelly',
  'Precise',
  'Squeaky',
  'Stuttering',
  'Whispery',
];
const clothings = <String>[
  'Antique',
  'Bloody',
  'Elegant',
  'Filthy',
  'Foreign',
  'Frayed',
  'Frumpy',
  'Livery',
  'Rancid',
  'Soiled',
];
const traitVirtues = <String>[
  'Ambitious',
  'Cautious',
  'Courageous',
  'Disciplined',
  'Gregarious',
  'Honorable',
  'Humble',
  'Merciful',
  'Serene',
  'Tolerant',
];
const traitVices = <String>[
  'Aggressive',
  'Bitter',
  'Craven',
  'Deceitful',
  'Greedy',
  'Lazy',
  'Nervous',
  'Rude',
  'Vain',
  'Vengeful',
];
