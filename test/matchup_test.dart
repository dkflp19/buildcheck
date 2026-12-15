import 'package:buildcheck/data/sample_game_data.dart';
import 'package:buildcheck/models/game_data.dart';
import 'package:buildcheck/models/matchup.dart';
import 'package:flutter_test/flutter_test.dart';

Champion champ(String id) => findChampion(sampleChampions, id)!;
Item item(String id) => findItem(sampleItems, id)!;

void main() {
  group('EnemyProfile', () {
    test('counts damage types, healers and tanks', () {
      final p = EnemyProfile.of([
        champ('garen'), // physical, tanky
        champ('soraka'), // magic, heals
        champ('vladimir'), // magic, heals
      ]);
      expect(p.physical, 1);
      expect(p.magic, 2);
      expect(p.healers, 2);
      expect(p.tanks, 1);
    });

    test('an empty team is empty', () {
      expect(EnemyProfile.of(const []).isEmpty, isTrue);
    });
  });

  group('matchupNotes', () {
    test('no notes without an enemy team', () {
      expect(matchupNotes(item('thornmail'), EnemyProfile.of(const [])), isEmpty);
    });

    test('anti-heal is noted when an enemy heals', () {
      final p = EnemyProfile.of([champ('soraka')]);
      expect(
        matchupNotes(item('executioners-calling'), p),
        contains(startsWith('Cuts healing')),
      );
    });

    test('armor helps against three physical enemies', () {
      final p = EnemyProfile.of([champ('garen'), champ('zed'), champ('jinx')]);
      expect(
        matchupNotes(item('randuins-omen'), p),
        contains(startsWith('Armor helps:')),
      );
    });

    test('armor helps less against a magic team', () {
      final p = EnemyProfile.of([champ('ahri'), champ('soraka'), champ('leona')]);
      expect(
        matchupNotes(item('randuins-omen'), p),
        contains(startsWith('Armor helps less')),
      );
    });

    test('lethality is weaker against two tanks', () {
      final p = EnemyProfile.of([champ('garen'), champ('amumu')]);
      expect(
        matchupNotes(item('youmuus-ghostblade'), p),
        contains(startsWith('Weaker against tanks')),
      );
    });
  });

  test('comparisonRows lists cost and every stat of both items', () {
    final rows = comparisonRows(item('thornmail'), item('force-of-nature'));
    expect(rows.map((r) => r.label), ['Cost', 'Health', 'Armor', 'Magic resist']);
    expect(rows.last.a, '–'); // Thornmail has no magic resist
    expect(rows.last.b, '55');
  });

  test('items suit the right damage type', () {
    expect(item('infinity-edge').suits(DamageType.physical), isTrue);
    expect(item('infinity-edge').suits(DamageType.magic), isFalse);
    expect(item('thornmail').suits(DamageType.magic), isTrue);
  });
}
