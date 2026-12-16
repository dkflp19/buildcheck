/// Pure Dart game data: champions, items and runes. No Flutter imports.
///
/// Built from Riot's Data Dragon files by lib/data/data_dragon_parser.dart.
library;

/// Riot's champion classes (Data Dragon "tags").
enum ChampionClass {
  fighter('Fighter'),
  tank('Tank'),
  mage('Mage'),
  assassin('Assassin'),
  marksman('Marksman'),
  support('Support');

  const ChampionClass(this.label);

  final String label;

  /// The class for a Data Dragon tag such as "Mage", or null if unknown.
  static ChampionClass? fromTag(String tag) {
    for (final c in values) {
      if (c.label == tag) return c;
    }
    return null;
  }
}

/// The kind of damage a champion mostly deals.
enum DamageType {
  physical('Physical'),
  magic('Magic'),
  mixed('Mixed');

  const DamageType(this.label);

  final String label;
}

/// What an item is good for. Used to explain an item against an enemy team.
enum ItemTag {
  attackDamage('Attack damage'),
  abilityPower('Ability power'),
  attackSpeed('Attack speed'),
  lethality('Lethality'),
  health('Health'),
  armor('Armor'),
  magicResist('Magic resist'),
  antiHeal('Anti-heal');

  const ItemTag(this.label);

  final String label;
}

class Champion {
  const Champion({
    required this.id,
    required this.name,
    required this.title,
    required this.classes,
    required this.damageType,
    this.key = 0,
    this.heals = false,
    this.imageUrl = '',
  });

  /// Riot's numeric champion ID, for example 103 for Ahri. The live game
  /// names champions by this number.
  final int key;

  /// Data Dragon's ID, for example 'MissFortune'. Used in addresses.
  final String id;
  final String name;
  final String title;
  final List<ChampionClass> classes;
  final DamageType damageType;

  /// Heals itself or allies a lot, so anti-heal items matter against it.
  final bool heals;

  /// Square portrait; empty when there is none (tests).
  final String imageUrl;

  bool get tanky => classes.contains(ChampionClass.tank);

  bool get dealsPhysical =>
      damageType == DamageType.physical || damageType == DamageType.mixed;

  bool get dealsMagic =>
      damageType == DamageType.magic || damageType == DamageType.mixed;
}

/// One line of an item's stats, as the game shows it: '75' and 'Armor'.
class ItemStat {
  const ItemStat(this.label, this.value);

  final String label;
  final String value;
}

class Item {
  const Item({
    required this.id,
    required this.name,
    required this.cost,
    required this.stats,
    required this.tags,
    required this.plaintext,
    this.forDamage,
    this.imageUrl = '',
  });

  final String id;
  final String name;

  /// Total cost in gold.
  final int cost;
  final List<ItemStat> stats;
  final Set<ItemTag> tags;

  /// Riot's one-line description, for example 'Prevents enemies from...'.
  final String plaintext;

  /// Which champions it suits: physical, magic, or any when null.
  final DamageType? forDamage;
  final String imageUrl;

  /// Whether this item fits a champion that deals [type] damage.
  bool suits(DamageType type) =>
      forDamage == null || type == DamageType.mixed || forDamage == type;
}

class Rune {
  const Rune({
    required this.id,
    required this.name,
    required this.treeName,
    required this.slot,
    required this.description,
    this.iconUrl = '',
  });

  final String id;
  final String name;
  final String treeName;

  /// 0 is the keystone row; 1 to 3 are the other rows of the tree.
  final int slot;

  /// The short description as plain text.
  final String description;
  final String iconUrl;
}

class RuneTree {
  const RuneTree({required this.name, required this.slots, this.iconUrl = ''});

  final String name;
  final List<List<Rune>> slots;
  final String iconUrl;
}

/// Everything the app shows, for one game version.
class GameData {
  const GameData({
    required this.version,
    required this.champions,
    required this.items,
    required this.runeTrees,
    this.statGold = const {},
    this.fromCache = false,
  });

  /// The patch, for example '16.24.1'.
  final String version;
  final List<Champion> champions;
  final List<Item> items;
  final List<RuneTree> runeTrees;

  /// Gold value of one point of each stat, for example 'Armor': 20.0.
  final Map<String, double> statGold;

  /// True when the data was loaded from the device because the network failed.
  final bool fromCache;

  List<Rune> get runes => [
    for (final tree in runeTrees)
      for (final slot in tree.slots) ...slot,
  ];

  String get label => fromCache
      ? 'Patch $version · saved copy (offline)'
      : 'Patch $version · Riot Data Dragon';
}

/// Finds a champion by [id], or null when there is none.
Champion? findChampion(List<Champion> champions, String id) {
  for (final champion in champions) {
    if (champion.id == id) return champion;
  }
  return null;
}

/// Finds a champion by Riot's numeric [key], or null when there is none.
Champion? findChampionByKey(List<Champion> champions, int key) {
  for (final champion in champions) {
    if (champion.key == key) return champion;
  }
  return null;
}

/// Finds an item by [id], or null when there is none.
Item? findItem(List<Item> items, String id) {
  for (final item in items) {
    if (item.id == id) return item;
  }
  return null;
}

/// Finds a rune by [id], or null when there is none.
Rune? findRune(List<Rune> runes, String id) {
  for (final rune in runes) {
    if (rune.id == id) return rune;
  }
  return null;
}
