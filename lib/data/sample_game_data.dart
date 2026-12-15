import '../models/game_data.dart';

// SAMPLE DATA for the prototype (sprint 2).
//
// Names are real League of Legends champions and items, but costs and stats
// are rounded sample values and may not match the current patch. From
// sprint 3 the app reads real data from Riot's Data Dragon instead.

const sampleChampions = <Champion>[
  Champion(id: 'garen', name: 'Garen', roles: [Role.top], damageType: DamageType.physical, tanky: true),
  Champion(id: 'darius', name: 'Darius', roles: [Role.top], damageType: DamageType.physical, heals: true),
  Champion(id: 'leesin', name: 'Lee Sin', roles: [Role.jungle], damageType: DamageType.physical),
  Champion(id: 'amumu', name: 'Amumu', roles: [Role.jungle, Role.support], damageType: DamageType.magic, tanky: true),
  Champion(id: 'ahri', name: 'Ahri', roles: [Role.mid], damageType: DamageType.magic),
  Champion(id: 'zed', name: 'Zed', roles: [Role.mid], damageType: DamageType.physical),
  Champion(id: 'vladimir', name: 'Vladimir', roles: [Role.mid, Role.top], damageType: DamageType.magic, heals: true),
  Champion(id: 'jinx', name: 'Jinx', roles: [Role.bottom], damageType: DamageType.physical),
  Champion(id: 'soraka', name: 'Soraka', roles: [Role.support], damageType: DamageType.magic, heals: true),
  Champion(id: 'leona', name: 'Leona', roles: [Role.support], damageType: DamageType.magic, tanky: true),
];

const sampleItems = <Item>[
  Item(
    id: 'executioners-calling', name: "Executioner's Calling", cost: 800,
    stats: {'Attack damage': 15}, tags: {ItemTag.attackDamage, ItemTag.antiHeal},
    forDamage: DamageType.physical,
    summary: 'Cheap component that reduces enemy healing.',
    strength: 'Early anti-heal for little gold.',
    weakness: 'Few stats on its own; upgrade it later.',
  ),
  Item(
    id: 'oblivion-orb', name: 'Oblivion Orb', cost: 800,
    stats: {'Ability power': 25}, tags: {ItemTag.abilityPower, ItemTag.antiHeal},
    forDamage: DamageType.magic,
    summary: 'Cheap component that reduces enemy healing, for mages.',
    strength: 'Early anti-heal for little gold.',
    weakness: 'Few stats on its own; upgrade it later.',
  ),
  Item(
    id: 'thornmail', name: 'Thornmail', cost: 2450,
    stats: {'Health': 150, 'Armor': 75}, tags: {ItemTag.health, ItemTag.armor, ItemTag.antiHeal},
    summary: 'Armor that reduces healing of enemies who hit you.',
    strength: 'Good against physical attackers who heal.',
    weakness: 'No help against magic damage.',
  ),
  Item(
    id: 'randuins-omen', name: "Randuin's Omen", cost: 2700,
    stats: {'Health': 350, 'Armor': 75}, tags: {ItemTag.health, ItemTag.armor},
    summary: 'Armor and health against critical-strike carries.',
    strength: 'Strong against auto-attack carries.',
    weakness: 'No help against magic damage.',
  ),
  Item(
    id: 'force-of-nature', name: 'Force of Nature', cost: 2800,
    stats: {'Health': 400, 'Magic resist': 55}, tags: {ItemTag.health, ItemTag.magicResist},
    summary: 'Magic resist and health against sustained magic damage.',
    strength: 'Strong against teams with several mages.',
    weakness: 'No armor; weak against physical damage.',
  ),
  Item(
    id: 'infinity-edge', name: 'Infinity Edge', cost: 3450,
    stats: {'Attack damage': 65, 'Critical strike %': 25}, tags: {ItemTag.attackDamage},
    forDamage: DamageType.physical,
    summary: 'High damage item for critical-strike carries.',
    strength: 'Very high damage late in the game.',
    weakness: 'Expensive; no defence.',
  ),
  Item(
    id: 'rabadons-deathcap', name: "Rabadon's Deathcap", cost: 3500,
    stats: {'Ability power': 130}, tags: {ItemTag.abilityPower},
    forDamage: DamageType.magic,
    summary: 'Increases all your ability power.',
    strength: 'The largest ability power boost.',
    weakness: 'Expensive; no defence.',
  ),
  Item(
    id: 'youmuus-ghostblade', name: "Youmuu's Ghostblade", cost: 2800,
    stats: {'Attack damage': 55, 'Lethality': 18}, tags: {ItemTag.attackDamage, ItemTag.lethality},
    forDamage: DamageType.physical,
    summary: 'Burst damage and speed against squishy targets.',
    strength: 'Strong against low-armor enemies.',
    weakness: 'Falls off against tanks.',
  ),
  Item(
    id: 'black-cleaver', name: 'Black Cleaver', cost: 3000,
    stats: {'Attack damage': 40, 'Health': 400}, tags: {ItemTag.attackDamage, ItemTag.health},
    forDamage: DamageType.physical,
    summary: 'Damage and health; lowers the armor of enemies you hit.',
    strength: 'Good for fighters against tanky teams.',
    weakness: 'Less burst than pure damage items.',
  ),
  Item(
    id: 'zhonyas-hourglass', name: "Zhonya's Hourglass", cost: 3250,
    stats: {'Ability power': 105, 'Armor': 50}, tags: {ItemTag.abilityPower, ItemTag.armor},
    forDamage: DamageType.magic,
    summary: 'Ability power with armor and a short invulnerability.',
    strength: 'Survive physical burst as a mage.',
    weakness: 'Less damage than pure ability power items.',
  ),
];

/// The game version the sample data pretends to be. Shown on every screen.
const sampleDataLabel = 'Sample data (prototype)';
