import 'package:buildcheck/models/evaluation.dart';
import 'package:buildcheck/models/game_data.dart';
import 'package:flutter_test/flutter_test.dart';

const statGold = {
  'Attack Damage': 35.0,
  'Ability Power': 20.0,
  'Armor': 20.0,
  'Magic Resist': 18.0,
  'Health': 400 / 150,
  'Critical Strike Chance': 40.0,
};

Champion champ(
  String name,
  DamageType type, {
  List<ChampionClass> classes = const [ChampionClass.fighter],
  bool heals = false,
}) => Champion(
  id: name,
  name: name,
  title: '',
  classes: classes,
  damageType: type,
  heals: heals,
);

const thornmail = Item(
  id: '3075', name: 'Thornmail', cost: 2450,
  stats: [ItemStat('Health', '150'), ItemStat('Armor', '75')],
  tags: {ItemTag.health, ItemTag.armor, ItemTag.antiHeal}, plaintext: '',
);
const forceOfNature = Item(
  id: '4401', name: 'Force of Nature', cost: 2800,
  stats: [ItemStat('Health', '400'), ItemStat('Magic Resist', '55')],
  tags: {ItemTag.health, ItemTag.magicResist}, plaintext: '',
);
const infinityEdge = Item(
  id: '3031', name: 'Infinity Edge', cost: 3450,
  stats: [ItemStat('Attack Damage', '65'), ItemStat('Critical Strike Chance', '25%')],
  tags: {ItemTag.attackDamage}, plaintext: '', forDamage: DamageType.physical,
);
const ghostblade = Item(
  id: '3142', name: "Youmuu's Ghostblade", cost: 2800,
  stats: [ItemStat('Attack Damage', '55'), ItemStat('Lethality', '18')],
  tags: {ItemTag.attackDamage, ItemTag.lethality}, plaintext: '',
  forDamage: DamageType.physical,
);

final garen = champ('Garen', DamageType.physical,
    classes: const [ChampionClass.fighter, ChampionClass.tank]);
final physicalHealers = [
  champ('Darius', DamageType.physical, heals: true),
  champ('Olaf', DamageType.physical, heals: true),
  champ('Jinx', DamageType.physical, classes: const [ChampionClass.marksman]),
];
final mages = [
  champ('Ahri', DamageType.magic, classes: const [ChampionClass.mage]),
  champ('Lux', DamageType.magic, classes: const [ChampionClass.mage]),
  champ('Brand', DamageType.magic, classes: const [ChampionClass.mage]),
];

void main() {
  test('stat value prices stats like basic items', () {
    // 150 health * 2.667 + 75 armor * 20 = 400 + 1500
    expect(itemStatValue(thornmail, statGold), closeTo(1900, 0.5));
    expect(statAmount('25%'), 25);
  });

  test('armor adds more effective health against a physical team', () {
    final vsPhysical = effectiveHealthGain(thornmail, 1.0);
    final vsMagic = effectiveHealthGain(thornmail, 0.0);
    expect(vsPhysical, greaterThan(vsMagic));
    expect(vsPhysical, closeTo(0.523, 0.01)); // 2150*2.55 / 2000*1.8 - 1
  });

  test('against physical healers, Thornmail beats Force of Nature', () {
    final c = compareItems(thornmail, forceOfNature,
        GameContext(champion: garen, enemies: physicalHealers, statGold: statGold));
    expect(c.better?.item.name, 'Thornmail');
    expect(c.verdict, startsWith('Thornmail fits this game better'));
  });

  test('against mages, Force of Nature beats Thornmail', () {
    final c = compareItems(thornmail, forceOfNature,
        GameContext(champion: garen, enemies: mages, statGold: statGold));
    expect(c.better?.item.name, 'Force of Nature');
  });

  test('anti-heal counts only when enemies heal', () {
    double antiHeal(List<Champion> enemies) => evaluateItem(
      thornmail,
      GameContext(champion: garen, enemies: enemies, statGold: statGold),
    ).factors.firstWhere((f) => f.name == 'Anti-heal').points;
    expect(antiHeal(mages), 0);
    expect(antiHeal(physicalHealers), 16); // 2 healers * 8
  });

  test('lethality loses value against tanks', () {
    final tanks = [
      champ('Malphite', DamageType.physical, classes: const [ChampionClass.tank]),
      champ('Ornn', DamageType.physical, classes: const [ChampionClass.tank]),
    ];
    final noTanks = offensiveValue(ghostblade, statGold, 0);
    final twoTanks = offensiveValue(ghostblade, statGold, tanks.length);
    expect(twoTanks, lessThan(noTanks));
  });

  test('a damage item of the wrong type scores no damage points', () {
    final ahri = champ('Ahri', DamageType.magic, classes: const [ChampionClass.mage]);
    final e = evaluateItem(infinityEdge, GameContext(champion: ahri, statGold: statGold));
    expect(e.factors.firstWhere((f) => f.name == 'Damage').points, 0);
  });

  test('allies with no tank make defence count more', () {
    final jinx = champ('Jinx', DamageType.physical, classes: const [ChampionClass.marksman]);
    final squishyAllies = mages.take(2).toList();
    final e = evaluateItem(thornmail,
        GameContext(champion: jinx, allies: squishyAllies, statGold: statGold));
    expect(e.factors.any((f) => f.name == 'Your team' && f.points > 0), isTrue);
  });

  test('close scores are a close call, not a winner', () {
    final c = compareItems(thornmail, thornmail,
        GameContext(champion: garen, statGold: statGold));
    expect(c.better, isNull);
    expect(c.verdict, startsWith('Close call'));
  });

  test('the verdict never tells the player to buy', () {
    final c = compareItems(thornmail, forceOfNature,
        GameContext(champion: garen, enemies: physicalHealers, statGold: statGold));
    expect(c.verdict.toLowerCase(), isNot(contains('buy')));
  });
}
