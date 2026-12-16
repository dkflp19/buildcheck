import 'game_data.dart';

/// What the enemy team looks like, counted from its champions.
class EnemyProfile {
  const EnemyProfile({
    required this.physical,
    required this.magic,
    required this.healers,
    required this.tanks,
  });

  factory EnemyProfile.of(List<Champion> enemies) => EnemyProfile(
    physical: enemies.where((c) => c.dealsPhysical).length,
    magic: enemies.where((c) => c.dealsMagic).length,
    healers: enemies.where((c) => c.heals).length,
    tanks: enemies.where((c) => c.tanky).length,
  );

  /// Enemies that deal physical damage. Mixed champions count here and in
  /// [magic].
  final int physical;
  final int magic;
  final int healers;
  final int tanks;

  bool get isEmpty => physical == 0 && magic == 0;
}

/// Short notes on how [item] fits an enemy team with this [profile].
///
/// The notes explain; they never tell the player what to buy. Riot's
/// developer policy allows highlighting decisions but not dictating them.
List<String> matchupNotes(Item item, EnemyProfile profile) {
  if (profile.isEmpty) return const [];
  final tags = item.tags;
  final notes = <String>[];

  if (tags.contains(ItemTag.antiHeal) && profile.healers > 0) {
    notes.add('Cuts healing: ${_count(profile.healers)} on the enemy team '
        'heal a lot.');
  }
  if (tags.contains(ItemTag.armor)) {
    if (profile.physical >= 3) {
      notes.add('Armor helps: ${_count(profile.physical)} deal physical '
          'damage.');
    } else if (profile.physical <= 1 && profile.magic >= 3) {
      notes.add('Armor helps less: most enemies deal magic damage.');
    }
  }
  if (tags.contains(ItemTag.magicResist)) {
    if (profile.magic >= 3) {
      notes.add('Magic resist helps: ${_count(profile.magic)} deal magic '
          'damage.');
    } else if (profile.magic <= 1 && profile.physical >= 3) {
      notes.add('Magic resist helps less: most enemies deal physical damage.');
    }
  }
  if (tags.contains(ItemTag.lethality) && profile.tanks >= 2) {
    notes.add('Weaker against tanks: ${_count(profile.tanks)} build health '
        'and resistances.');
  }
  return notes;
}

String _count(int n) => n == 1 ? '1 enemy' : '$n enemies';

/// One line of the side-by-side table: a stat and each item's value.
class ComparisonRow {
  const ComparisonRow(this.label, this.a, this.b);

  final String label;

  /// The value for each item, or '–' when the item does not have the stat.
  final String a;
  final String b;
}

/// The rows of the side-by-side comparison of [a] and [b]: cost first,
/// then every stat that either item has, in a stable order.
List<ComparisonRow> comparisonRows(Item a, Item b) {
  String value(Item item, String label) {
    for (final stat in item.stats) {
      if (stat.label == label) return stat.value;
    }
    return '–';
  }

  final labels = <String>{
    for (final s in a.stats) s.label,
    for (final s in b.stats) s.label,
  };
  return [
    ComparisonRow('Cost', '${a.cost} g', '${b.cost} g'),
    for (final label in labels)
      ComparisonRow(label, value(a, label), value(b, label)),
  ];
}
