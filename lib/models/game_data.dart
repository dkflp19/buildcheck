/// Pure Dart game data: champions and items. No Flutter imports.
///
/// In the prototype these come from sample data (lib/data). From sprint 3
/// they are built from Riot's Data Dragon files instead.
library;

/// The five positions a champion can play.
enum Role {
  top('Top'),
  jungle('Jungle'),
  mid('Mid'),
  bottom('Bottom'),
  support('Support');

  const Role(this.label);

  /// The name shown to the user.
  final String label;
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
  attackDamage,
  abilityPower,
  attackSpeed,
  lethality,
  health,
  armor,
  magicResist,
  antiHeal,
}

class Champion {
  const Champion({
    required this.id,
    required this.name,
    required this.roles,
    required this.damageType,
    this.heals = false,
    this.tanky = false,
  });

  /// A stable ID, for example 'garen'. Used in addresses: /champion/garen.
  final String id;
  final String name;
  final List<Role> roles;
  final DamageType damageType;

  /// Heals itself or allies a lot, so anti-heal items matter against it.
  final bool heals;

  /// Builds health and resistances, so it is hard to kill quickly.
  final bool tanky;

  bool get dealsPhysical =>
      damageType == DamageType.physical || damageType == DamageType.mixed;

  bool get dealsMagic =>
      damageType == DamageType.magic || damageType == DamageType.mixed;
}

class Item {
  const Item({
    required this.id,
    required this.name,
    required this.cost,
    required this.stats,
    required this.tags,
    required this.summary,
    required this.strength,
    required this.weakness,
    this.forDamage,
  });

  final String id;
  final String name;

  /// Total cost in gold.
  final int cost;

  /// Stat name -> value, for example {'Armor': 70}.
  final Map<String, num> stats;
  final Set<ItemTag> tags;

  /// One sentence: what the item is for.
  final String summary;
  final String strength;
  final String weakness;

  /// Which champions it suits: physical, magic, or any when null.
  final DamageType? forDamage;

  /// Whether this item fits a champion that deals [type] damage.
  bool suits(DamageType type) =>
      forDamage == null ||
      type == DamageType.mixed ||
      forDamage == type;
}

/// Finds a champion by [id], or null when there is none.
Champion? findChampion(List<Champion> champions, String id) {
  for (final champion in champions) {
    if (champion.id == id) return champion;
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
