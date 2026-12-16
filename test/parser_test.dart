import 'dart:convert';

import 'package:buildcheck/data/data_dragon_parser.dart';
import 'package:buildcheck/models/game_data.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

void main() {
  test('the newest version comes first', () {
    expect(latestVersion(jsonDecode(versionsJson) as List<dynamic>), '16.24.1');
  });

  group('parseChampions', () {
    final champions = parseChampions(
      jsonDecode(championJson) as Map<String, dynamic>,
      '16.24.1',
    );

    test('reads every champion, sorted by name', () {
      expect(champions.map((c) => c.name), ['Ahri', 'Garen', 'Soraka']);
    });

    test('works out the damage type and classes', () {
      final garen = findChampion(champions, 'Garen')!;
      expect(garen.damageType, DamageType.physical);
      expect(garen.tanky, isTrue);
      expect(findChampion(champions, 'Ahri')!.damageType, DamageType.magic);
    });

    test('marks healers and builds the image address', () {
      final soraka = findChampion(champions, 'Soraka')!;
      expect(soraka.heals, isTrue);
      expect(
        soraka.imageUrl,
        'https://ddragon.leagueoflegends.com/cdn/16.24.1/img/champion/Soraka.png',
      );
    });
  });

  test('damageTypeFrom: a small gap means mixed', () {
    expect(damageTypeFrom(attack: 6, magic: 7), DamageType.mixed);
  });

  group('parseItems', () {
    final items = parseItems(jsonDecode(itemJson) as Map<String, dynamic>, '16.24.1');
    final names = items.map((i) => i.name).toList();

    test('keeps finished Rift items and anti-heal components', () {
      expect(names, [
        "Executioner's Calling",
        "Rabadon's Deathcap",
        'Thornmail',
        "Youmuu's Ghostblade",
      ]);
    });

    test('leaves out components, consumables and other modes', () {
      expect(names, isNot(contains('Long Sword')));
      expect(names, isNot(contains('Health Potion')));
      expect(items.where((i) => i.id == '223089'), isEmpty);
    });

    test('reads stats and tags from the description', () {
      final thornmail = items.firstWhere((i) => i.name == 'Thornmail');
      expect(thornmail.stats.map((s) => '${s.value} ${s.label}'),
          ['150 Health', '75 Armor']);
      expect(thornmail.tags, containsAll([ItemTag.armor, ItemTag.antiHeal]));
      expect(thornmail.forDamage, isNull);
      expect(thornmail.cost, 2450);
    });

    test('finds lethality and the damage type', () {
      final youmuus = items.firstWhere((i) => i.name == "Youmuu's Ghostblade");
      expect(youmuus.tags, contains(ItemTag.lethality));
      expect(youmuus.forDamage, DamageType.physical);
      final rabadon = items.firstWhere((i) => i.name == "Rabadon's Deathcap");
      expect(rabadon.forDamage, DamageType.magic);
    });
  });

  test('stat gold values come from single-stat basic items', () {
    final gold = parseStatGoldValues(jsonDecode(itemJson) as Map<String, dynamic>);
    expect(gold['Attack Damage'], 35); // Long Sword, cheaper than Executioner's
    expect(gold['Armor'], 20); // Cloth Armor: 300 g / 15
    expect(gold['Health'], closeTo(2.667, 0.001)); // Ruby Crystal: 400 g / 150
    expect(gold.containsKey('Lethality'), isFalse); // only on a two-stat item
  });

  test('parseRuneTrees reads trees, rows and plain-text descriptions', () {
    final trees = parseRuneTrees(jsonDecode(runesJson) as List<dynamic>);
    expect(trees.single.name, 'Domination');
    final electrocute = trees.single.slots[0][0];
    expect(electrocute.id, '8112');
    expect(electrocute.slot, 0);
    expect(electrocute.description,
        'Hitting a champion with 3 attacks deals bonus damage.');
  });

  test('htmlToText removes tags and extra spaces', () {
    expect(htmlToText('Deal <b>bonus</b><br>damage  now'), 'Deal bonus damage now');
  });
}
