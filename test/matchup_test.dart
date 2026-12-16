import 'package:buildcheck/models/game_data.dart';
import 'package:buildcheck/models/matchup.dart';
import 'package:flutter_test/flutter_test.dart';

Champion champ(DamageType type, {bool heals = false, bool tank = false}) =>
    Champion(
      id: 'x',
      name: 'X',
      title: '',
      classes: [if (tank) ChampionClass.tank],
      damageType: type,
      heals: heals,
    );

Item item(Set<ItemTag> tags, {List<ItemStat> stats = const []}) =>
    Item(id: 'i', name: 'I', cost: 1000, stats: stats, tags: tags, plaintext: '');

const physical = DamageType.physical;
const magic = DamageType.magic;

void main() {
  group('EnemyProfile', () {
    test('counts damage types, healers and tanks', () {
      final p = EnemyProfile.of([
        champ(physical, tank: true),
        champ(magic, heals: true),
        champ(DamageType.mixed),
      ]);
      expect(p.physical, 2); // mixed counts as both
      expect(p.magic, 2);
      expect(p.healers, 1);
      expect(p.tanks, 1);
    });

    test('an empty team is empty', () {
      expect(EnemyProfile.of(const []).isEmpty, isTrue);
    });
  });

  group('matchupNotes', () {
    test('no notes without an enemy team', () {
      expect(
        matchupNotes(item({ItemTag.armor}), EnemyProfile.of(const [])),
        isEmpty,
      );
    });

    test('anti-heal is noted when an enemy heals', () {
      final p = EnemyProfile.of([champ(magic, heals: true)]);
      expect(
        matchupNotes(item({ItemTag.antiHeal}), p),
        contains(startsWith('Cuts healing')),
      );
    });

    test('armor helps against three physical enemies', () {
      final p = EnemyProfile.of([champ(physical), champ(physical), champ(physical)]);
      expect(matchupNotes(item({ItemTag.armor}), p), contains(startsWith('Armor helps:')));
    });

    test('armor helps less against a magic team', () {
      final p = EnemyProfile.of([champ(magic), champ(magic), champ(magic)]);
      expect(
        matchupNotes(item({ItemTag.armor}), p),
        contains(startsWith('Armor helps less')),
      );
    });

    test('lethality is weaker against two tanks', () {
      final p = EnemyProfile.of([
        champ(physical, tank: true),
        champ(magic, tank: true),
      ]);
      expect(
        matchupNotes(item({ItemTag.lethality}), p),
        contains(startsWith('Weaker against tanks')),
      );
    });

    test('notes never tell the player what to buy', () {
      final p = EnemyProfile.of([champ(physical, heals: true, tank: true)]);
      final all = matchupNotes(item(ItemTag.values.toSet()), p).join(' ');
      expect(all.toLowerCase(), isNot(contains('buy')));
    });
  });

  test('comparisonRows lists cost and every stat of both items', () {
    final a = item({}, stats: const [ItemStat('Health', '150'), ItemStat('Armor', '75')]);
    final b = item({}, stats: const [ItemStat('Health', '400'), ItemStat('Magic Resist', '55')]);
    final rows = comparisonRows(a, b);
    expect(rows.map((r) => r.label), ['Cost', 'Health', 'Armor', 'Magic Resist']);
    expect(rows.last.a, '–');
    expect(rows.last.b, '55');
  });

  test('items suit the right damage type', () {
    const ad = Item(id: 'a', name: 'A', cost: 1, stats: [], tags: {},
        plaintext: '', forDamage: DamageType.physical);
    expect(ad.suits(physical), isTrue);
    expect(ad.suits(magic), isFalse);
    expect(ad.suits(DamageType.mixed), isTrue);
  });
}
