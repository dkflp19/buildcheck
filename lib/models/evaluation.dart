import 'dart:math' as math;

import 'game_data.dart';
import 'matchup.dart';

// How well an item fits one game: your champion, your allies and the enemy
// team. A rule-based estimate from the item's real stats and the teams, not
// from match results. It explains the trade-offs; the player decides.

/// A typical mid-game target, used to turn armor, magic resist and health
/// into "effective health". The same reference is used for every item, so
/// only the differences between items matter.
const referenceHealth = 2000.0;
const referenceArmor = 80.0;
const referenceMagicResist = 60.0;

/// Everything the evaluation needs to know about the game.
class GameContext {
  const GameContext({
    required this.champion,
    this.allies = const [],
    this.enemies = const [],
    this.statGold = const {},
  });

  final Champion champion;
  final List<Champion> allies;
  final List<Champion> enemies;

  /// Gold value of one point of each stat, from the patch's basic items.
  final Map<String, double> statGold;

  EnemyProfile get enemyProfile => EnemyProfile.of(enemies);

  /// The share of enemy damage that is physical, from 0 to 1. Without an
  /// enemy team, half and half.
  double get physicalShare {
    final p = enemyProfile;
    final total = p.physical + p.magic;
    return total == 0 ? 0.5 : p.physical / total;
  }
}

/// One reason behind a score: what was checked, the points it gives and a
/// sentence a player understands.
class ScoreFactor {
  const ScoreFactor(this.name, this.points, this.explanation);

  final String name;
  final double points;
  final String explanation;
}

class ItemEvaluation {
  const ItemEvaluation({
    required this.item,
    required this.factors,
    required this.statValue,
    required this.effectiveHealthGain,
  });

  final Item item;
  final List<ScoreFactor> factors;

  /// What the item's stats would cost as basic items, in gold.
  final double statValue;

  /// How much more damage you can take from this enemy team, for example
  /// 0.25 for +25 %.
  final double effectiveHealthGain;

  double get score =>
      factors.fold(0.0, (sum, f) => sum + f.points).clamp(0, 100).toDouble();

  /// Stat value divided by cost: 1.0 means the stats are worth the price.
  double get goldEfficiency => item.cost == 0 ? 0 : statValue / item.cost;
}

/// The comparison of two items for one game.
class ItemComparison {
  const ItemComparison(this.a, this.b);

  final ItemEvaluation a;
  final ItemEvaluation b;

  /// Scores closer than this count as a tie.
  static const closeMargin = 5.0;

  /// The item that fits this game better, or null when they are close.
  ItemEvaluation? get better {
    final diff = a.score - b.score;
    if (diff.abs() < closeMargin) return null;
    return diff > 0 ? a : b;
  }

  String get verdict {
    final winner = better;
    if (winner == null) {
      return 'Close call: both fit this game about equally. '
          'Pick the one that suits your play style.';
    }
    final loser = identical(winner, a) ? b : a;
    final reasons = [
      for (final f in winner.factors)
        if (f.points > _pointsOf(loser, f.name) + 2) f.name.toLowerCase(),
    ];
    final why = reasons.isEmpty ? '' : ', mainly on ${_join(reasons)}';
    return '${winner.item.name} fits this game better '
        '(${winner.score.round()} vs ${loser.score.round()} points$why).';
  }

  static double _pointsOf(ItemEvaluation e, String name) {
    for (final f in e.factors) {
      if (f.name == name) return f.points;
    }
    return 0;
  }

  static String _join(List<String> parts) => parts.length == 1
      ? parts.single
      : '${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}';
}

ItemComparison compareItems(Item a, Item b, GameContext context) =>
    ItemComparison(evaluateItem(a, context), evaluateItem(b, context));

ItemEvaluation evaluateItem(Item item, GameContext context) {
  final champion = context.champion;
  final profile = context.enemyProfile;
  final statValue = itemStatValue(item, context.statGold);
  final efficiency = item.cost == 0 ? 0.0 : statValue / item.cost;
  final ehpGain = effectiveHealthGain(item, context.physicalShare);
  final factors = <ScoreFactor>[];

  // 1. Gold efficiency: are the stats worth the price?
  if (context.statGold.isNotEmpty && statValue > 0) {
    final points = ((efficiency - 0.7) * 40).clamp(0, 20).toDouble();
    factors.add(ScoreFactor(
      'Gold value',
      points,
      'Its stats are worth ${statValue.round()} g as basic items, '
      '${(efficiency * 100).round()} % of its ${item.cost} g cost'
      '${efficiency >= 1 ? '' : '; part of the price pays for its passive'}.',
    ));
  }

  // 2. Survival against this enemy team.
  if (ehpGain > 0) {
    final weight = _defenceWeight(champion);
    final points = (ehpGain * 100 * 0.6 * weight).clamp(0, 30).toDouble();
    final against = profile.isEmpty
        ? 'mixed damage'
        : context.physicalShare >= 0.67
        ? 'this mostly physical team'
        : context.physicalShare <= 0.33
        ? 'this mostly magic team'
        : 'this mixed team';
    factors.add(ScoreFactor(
      'Survival',
      points,
      '+${(ehpGain * 100).round()} % effective health against $against'
      '${weight < 1 ? ' (counts less: ${champion.name} is not a frontliner)' : ''}.',
    ));
  }

  // 3. Damage, if the item suits the champion's damage type.
  final offence = offensiveValue(item, context.statGold, profile.tanks);
  if (offence > 0) {
    final suits = item.suits(champion.damageType);
    final weight = suits ? _damageWeight(champion) : 0.0;
    final points = (offence / 100 * weight).clamp(0, 30).toDouble();
    factors.add(ScoreFactor(
      'Damage',
      points,
      suits
          ? '${offence.round()} g of damage stats'
                '${_penetrationNote(item, profile.tanks)}.'
          : 'Its damage type does not match ${champion.name} '
                '(${champion.damageType.label.toLowerCase()} damage).',
    ));
  }

  // 4. Anti-heal, worth more the more enemies heal.
  if (item.tags.contains(ItemTag.antiHeal)) {
    final points = math.min(profile.healers * 8.0, 24.0);
    factors.add(ScoreFactor(
      'Anti-heal',
      points,
      profile.healers == 0
          ? 'Cuts healing, but no enemy heals a lot.'
          : 'Cuts healing: ${profile.healers} '
                '${profile.healers == 1 ? 'enemy heals' : 'enemies heal'} a lot.',
    ));
  }

  // 5. Your own team: who else can stand in front?
  final defensive = item.tags.contains(ItemTag.armor) ||
      item.tags.contains(ItemTag.magicResist) ||
      item.tags.contains(ItemTag.health);
  if (defensive && context.allies.isNotEmpty && !champion.tanky) {
    final allyTanks = context.allies.where((c) => c.tanky).length;
    if (allyTanks == 0) {
      factors.add(const ScoreFactor(
        'Your team',
        6,
        'Your team has no tank, so extra durability on you matters more.',
      ));
    } else if (allyTanks >= 2) {
      factors.add(ScoreFactor(
        'Your team',
        -6,
        'Your team already has $allyTanks tanks to stand in front.',
      ));
    }
  }

  return ItemEvaluation(
    item: item,
    factors: factors,
    statValue: statValue,
    effectiveHealthGain: ehpGain,
  );
}

/// The gold value of an item's stats, priced like the basic items that
/// give the same stats. Stats without a known price count as 0.
double itemStatValue(Item item, Map<String, double> statGold) {
  var total = 0.0;
  for (final stat in item.stats) {
    final price = statGold[stat.label];
    final amount = statAmount(stat.value);
    if (price != null && amount != null) total += price * amount;
  }
  return total;
}

/// The number in a stat value such as '75', '+25%' or '18'.
double? statAmount(String value) {
  final match = RegExp(r'-?\d+(\.\d+)?').firstMatch(value);
  return match == null ? null : double.parse(match.group(0)!);
}

/// How much more damage the reference target survives with [item], against
/// a team that deals [physicalShare] of its damage as physical damage.
double effectiveHealthGain(Item item, double physicalShare) {
  double amount(String label) {
    for (final s in item.stats) {
      if (s.label == label) return statAmount(s.value) ?? 0;
    }
    return 0;
  }

  double ehp(double health, double armor, double mr) {
    final physical = health * (1 + armor / 100);
    final magic = health * (1 + mr / 100);
    // Harmonic mix: the damage is split between the two types.
    return 1 / (physicalShare / physical + (1 - physicalShare) / magic);
  }

  final before = ehp(referenceHealth, referenceArmor, referenceMagicResist);
  final after = ehp(
    referenceHealth + amount('Health'),
    referenceArmor + amount('Armor'),
    referenceMagicResist + amount('Magic Resist'),
  );
  return after / before - 1;
}

const _offensiveStats = {
  'Attack Damage',
  'Ability Power',
  'Attack Speed',
  'Critical Strike Chance',
  'Lethality',
  'Armor Penetration',
  'Magic Penetration',
};

/// No basic item sells only lethality or penetration, so the patch data
/// gives them no price. Each point counts as this many gold.
const unpricedPenetrationGold = 30.0;

/// The gold value of an item's damage stats. Lethality is worth less and
/// percentage penetration more against each tank on the enemy team.
double offensiveValue(Item item, Map<String, double> statGold, int enemyTanks) {
  var total = 0.0;
  for (final stat in item.stats) {
    if (!_offensiveStats.contains(stat.label)) continue;
    final penetration =
        stat.label == 'Lethality' || stat.label.endsWith('Penetration');
    final price =
        statGold[stat.label] ?? (penetration ? unpricedPenetrationGold : 0);
    var value = price * (statAmount(stat.value) ?? 0);
    if (stat.label == 'Lethality') {
      value *= math.max(0.4, 1 - 0.15 * enemyTanks);
    } else if (stat.label.endsWith('Penetration')) {
      value *= 1 + 0.15 * enemyTanks;
    }
    total += value;
  }
  return total;
}

String _penetrationNote(Item item, int tanks) {
  final labels = item.stats.map((s) => s.label).toSet();
  if (labels.contains('Lethality') && tanks >= 2) {
    return ', but lethality loses value against $tanks tanks';
  }
  if (labels.any((l) => l.endsWith('Penetration')) && tanks >= 1) {
    return ', and penetration gains value against $tanks '
        '${tanks == 1 ? 'tank' : 'tanks'}';
  }
  return '';
}

/// How much survival is worth to this champion.
double _defenceWeight(Champion c) {
  if (c.classes.contains(ChampionClass.tank) ||
      c.classes.contains(ChampionClass.fighter)) {
    return 1.0;
  }
  if (c.classes.contains(ChampionClass.support)) return 0.8;
  return 0.6;
}

/// How much damage is worth to this champion.
double _damageWeight(Champion c) {
  final classes = c.classes;
  if (classes.contains(ChampionClass.marksman) ||
      classes.contains(ChampionClass.mage) ||
      classes.contains(ChampionClass.assassin)) {
    return 1.0;
  }
  if (classes.contains(ChampionClass.fighter)) return 0.8;
  if (classes.contains(ChampionClass.support)) return 0.5;
  return 0.4; // tanks
}
