import '../models/game_data.dart';

/// Turns Riot's Data Dragon JSON into the app's models. Pure functions, so
/// they are tested without a network.

const dataDragonBase = 'https://ddragon.leagueoflegends.com';

/// Champions that heal themselves or allies a lot. Data Dragon has no such
/// field, so this list is curated by hand and checked each season.
const healingChampionIds = {
  'Aatrox', 'Briar', 'Darius', 'DrMundo', 'Fiddlesticks', 'Illaoi', 'Milio',
  'Nami', 'Olaf', 'Sona', 'Soraka', 'Swain', 'Sylas', 'Trundle', 'Vladimir',
  'Warwick', 'Yuumi',
};

/// The newest version in versions.json (the list is newest first).
String latestVersion(List<dynamic> versions) {
  if (versions.isEmpty) throw const FormatException('No versions');
  return versions.first as String;
}

List<Champion> parseChampions(Map<String, dynamic> json, String version) {
  final data = json['data'] as Map<String, dynamic>;
  final champions = [
    for (final raw in data.values)
      _champion(raw as Map<String, dynamic>, version),
  ]..sort((a, b) => a.name.compareTo(b.name));
  return champions;
}

Champion _champion(Map<String, dynamic> c, String version) {
  final info = c['info'] as Map<String, dynamic>;
  final attack = (info['attack'] as num).toInt();
  final magic = (info['magic'] as num).toInt();
  final id = c['id'] as String;
  final image = (c['image'] as Map<String, dynamic>)['full'] as String;
  return Champion(
    id: id,
    name: c['name'] as String,
    title: c['title'] as String,
    classes: [
      for (final tag in c['tags'] as List<dynamic>)
        ?ChampionClass.fromTag(tag as String),
    ],
    damageType: damageTypeFrom(attack: attack, magic: magic),
    key: int.tryParse('${c['key']}') ?? 0,
    heals: healingChampionIds.contains(id),
    imageUrl: '$dataDragonBase/cdn/$version/img/champion/$image',
  );
}

/// Riot rates each champion's attack and magic from 0 to 10. A clear gap
/// decides the damage type; otherwise the champion is mixed.
DamageType damageTypeFrom({required int attack, required int magic}) {
  if (magic - attack >= 3) return DamageType.magic;
  if (attack - magic >= 3) return DamageType.physical;
  return DamageType.mixed;
}

/// The finished Summoner's Rift items a player buys, plus cheaper anti-heal
/// components. Consumables, trinkets, champion-only items and items of other
/// modes are left out. Sorted by name.
List<Item> parseItems(Map<String, dynamic> json, String version) {
  final data = json['data'] as Map<String, dynamic>;
  final byName = <String, Item>{};
  for (final entry in data.entries) {
    final item = _item(entry.key, entry.value as Map<String, dynamic>, version);
    if (item != null) byName.putIfAbsent(item.name, () => item);
  }
  return byName.values.toList()..sort((a, b) => a.name.compareTo(b.name));
}

Item? _item(String id, Map<String, dynamic> raw, String version) {
  final maps = raw['maps'] as Map<String, dynamic>?;
  final gold = raw['gold'] as Map<String, dynamic>?;
  if (maps?['11'] != true || gold?['purchasable'] != true) return null;
  if (raw['inStore'] == false || raw['hideFromAll'] == true) return null;
  if (raw.containsKey('requiredChampion') || raw.containsKey('requiredAlly')) {
    return null;
  }
  final ddTags = [for (final t in raw['tags'] as List<dynamic>? ?? []) t as String];
  if (ddTags.contains('Consumable') || ddTags.contains('Trinket')) return null;

  final description = raw['description'] as String? ?? '';
  final antiHeal = description.contains('Wounds');
  final cost = (gold!['total'] as num).toInt();
  final into = raw['into'] as List<dynamic>? ?? const [];
  final finished = into.isEmpty && cost >= 1000;
  if (!finished && !antiHeal) return null;

  final stats = parseStats(description);
  final tags = <ItemTag>{
    if (ddTags.contains('Damage')) ItemTag.attackDamage,
    if (ddTags.contains('SpellDamage')) ItemTag.abilityPower,
    if (ddTags.contains('AttackSpeed')) ItemTag.attackSpeed,
    if (ddTags.contains('Health')) ItemTag.health,
    if (ddTags.contains('Armor')) ItemTag.armor,
    if (ddTags.contains('SpellBlock')) ItemTag.magicResist,
    if (stats.any((s) => s.label == 'Lethality')) ItemTag.lethality,
    if (antiHeal) ItemTag.antiHeal,
  };
  final image = (raw['image'] as Map<String, dynamic>?)?['full'] as String?;

  return Item(
    id: id,
    name: raw['name'] as String,
    cost: cost,
    stats: stats,
    tags: tags,
    plaintext: htmlToText(raw['plaintext'] as String? ?? ''),
    forDamage: tags.contains(ItemTag.abilityPower)
        ? DamageType.magic
        : tags.contains(ItemTag.attackDamage) ||
              tags.contains(ItemTag.attackSpeed) ||
              tags.contains(ItemTag.lethality)
        ? DamageType.physical
        : null,
    imageUrl: image == null ? '' : '$dataDragonBase/cdn/$version/img/item/$image',
  );
}

/// The gold value of one point of each stat on this patch, worked out from
/// the basic items that give a single stat (Long Sword: 350 g for 10 Attack
/// Damage, so 35 g per point). When several items give the same stat, the
/// cheapest price wins, because some basic items also have a passive.
Map<String, double> parseStatGoldValues(Map<String, dynamic> json) {
  final data = json['data'] as Map<String, dynamic>;
  final prices = <String, double>{};
  for (final raw in data.values) {
    final item = raw as Map<String, dynamic>;
    final maps = item['maps'] as Map<String, dynamic>?;
    final gold = item['gold'] as Map<String, dynamic>?;
    final from = item['from'] as List<dynamic>? ?? const [];
    if (maps?['11'] != true || gold?['purchasable'] != true || from.isNotEmpty) {
      continue;
    }
    final stats = parseStats(item['description'] as String? ?? '');
    if (stats.length != 1) continue;
    final amount = double.tryParse(
      RegExp(r'\d+(\.\d+)?').firstMatch(stats.single.value)?.group(0) ?? '',
    );
    final cost = (gold!['total'] as num).toDouble();
    if (amount == null || amount <= 0 || cost <= 0) continue;
    final price = cost / amount;
    final label = stats.single.label;
    final known = prices[label];
    if (known == null || price < known) prices[label] = price;
  }
  return prices;
}

final _statsBlock = RegExp(r'<stats>(.*?)</stats>', dotAll: true);
final _statLine = RegExp(r'<attention>\s*([^<]+?)\s*</attention>\s*([^<]+)');

/// The stat lines of an item description, for example
/// `<stats><attention>75</attention> Armor</stats>` gives 75 / Armor.
List<ItemStat> parseStats(String description) {
  final block = _statsBlock.firstMatch(description)?.group(1);
  if (block == null) return const [];
  return [
    for (final m in _statLine.allMatches(block))
      ItemStat(m.group(2)!.trim(), m.group(1)!.trim()),
  ];
}

List<RuneTree> parseRuneTrees(List<dynamic> json) {
  return [
    for (final rawTree in json)
      _runeTree(rawTree as Map<String, dynamic>),
  ];
}

RuneTree _runeTree(Map<String, dynamic> t) {
  final treeName = t['name'] as String;
  final slots = t['slots'] as List<dynamic>;
  return RuneTree(
    name: treeName,
    iconUrl: '$dataDragonBase/cdn/img/${t['icon']}',
    slots: [
      for (var i = 0; i < slots.length; i++)
        [
          for (final r in (slots[i] as Map<String, dynamic>)['runes'] as List<dynamic>)
            Rune(
              id: '${(r as Map<String, dynamic>)['id']}',
              name: r['name'] as String,
              treeName: treeName,
              slot: i,
              description: htmlToText(r['shortDesc'] as String? ?? ''),
              iconUrl: '$dataDragonBase/cdn/img/${r['icon']}',
            ),
        ],
    ],
  );
}

final _tag = RegExp(r'<[^>]+>');
final _space = RegExp(r'\s+');

/// Riot's descriptions contain HTML-like tags. This keeps only the text.
String htmlToText(String html) => html
    .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' ')
    .replaceAll(_tag, '')
    .replaceAll('&nbsp;', ' ')
    .replaceAll(_space, ' ')
    .trim();
