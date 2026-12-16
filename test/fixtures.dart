import 'dart:async';
import 'dart:convert';

import 'package:buildcheck/data/backend.dart';
import 'package:buildcheck/data/game_data_repository.dart';
import 'package:buildcheck/models/account.dart';
import 'package:buildcheck/models/game_data.dart';
import 'package:buildcheck/models/live_game.dart';
import 'package:buildcheck/models/saved_comparison.dart';
import 'package:buildcheck/models/win_stats.dart';

/// Small Data Dragon files in the real format, for parser and repository
/// tests. Values are made up; only the shape matters.
const versionsJson = '["16.24.1", "16.23.1"]';

final championJson = jsonEncode({
  'type': 'champion',
  'version': '16.24.1',
  'data': {
    'Ahri': {
      'id': 'Ahri', 'key': '103', 'name': 'Ahri', 'title': 'the Nine-Tailed Fox',
      'info': {'attack': 3, 'defense': 4, 'magic': 8, 'difficulty': 5},
      'image': {'full': 'Ahri.png'}, 'tags': ['Mage', 'Assassin'],
    },
    'Garen': {
      'id': 'Garen', 'key': '86', 'name': 'Garen', 'title': 'The Might of Demacia',
      'info': {'attack': 7, 'defense': 7, 'magic': 1, 'difficulty': 5},
      'image': {'full': 'Garen.png'}, 'tags': ['Fighter', 'Tank'],
    },
    'Soraka': {
      'id': 'Soraka', 'key': '16', 'name': 'Soraka', 'title': 'the Starchild',
      'info': {'attack': 2, 'defense': 5, 'magic': 7, 'difficulty': 3},
      'image': {'full': 'Soraka.png'}, 'tags': ['Support', 'Mage'],
    },
  },
});

Map<String, dynamic> _item(
  String name,
  int total, {
  String stats = '',
  String extra = '',
  List<String> tags = const [],
  List<String> into = const [],
  bool rift = true,
  bool purchasable = true,
}) => {
  'name': name,
  'description': '<mainText><stats>$stats</stats><br>$extra</mainText>',
  'plaintext': 'About $name',
  'image': {'full': '$name.png'},
  'gold': {'base': 100, 'purchasable': purchasable, 'total': total, 'sell': 1},
  'tags': tags,
  'maps': {'11': rift, '12': true},
  'into': ?(into.isEmpty ? null : into),
};

final itemJson = jsonEncode({
  'type': 'item',
  'version': '16.24.1',
  'data': {
    '3075': _item('Thornmail', 2450,
        stats: '<attention>150</attention> Health<br><attention>75</attention> Armor',
        extra: 'apply 40% <keyword>Wounds</keyword>', tags: ['Health', 'Armor']),
    '3123': _item("Executioner's Calling", 800,
        stats: '<attention>15</attention> Attack Damage',
        extra: '<status>Grievous Wounds</status>', tags: ['Damage'], into: ['6609']),
    '1036': _item('Long Sword', 350,
        stats: '<attention>10</attention> Attack Damage', tags: ['Damage'], into: ['3123']),
    '2003': _item('Health Potion', 50, tags: ['Consumable']),
    '1029': _item('Cloth Armor', 300,
        stats: '<attention>15</attention> Armor', tags: ['Armor'], into: ['3075']),
    '1028': _item('Ruby Crystal', 400,
        stats: '<attention>150</attention> Health', tags: ['Health'], into: ['3075']),
    '3089': _item("Rabadon's Deathcap", 3500,
        stats: '<attention>130</attention> Ability Power', tags: ['SpellDamage']),
    '223089': _item("Rabadon's Deathcap", 3500,
        stats: '<attention>130</attention> Ability Power', tags: ['SpellDamage'], rift: false),
    '3142': _item("Youmuu's Ghostblade", 2800,
        stats: '<attention>55</attention> Attack Damage<br><attention>18</attention> Lethality',
        tags: ['Damage']),
  },
});

final runesJson = jsonEncode([
  {
    'id': 8100, 'key': 'Domination', 'icon': 'perk-images/Styles/7200_Domination.png',
    'name': 'Domination',
    'slots': [
      {
        'runes': [
          {'id': 8112, 'key': 'Electrocute', 'icon': 'e.png', 'name': 'Electrocute',
           'shortDesc': 'Hitting a champion with <b>3</b> attacks deals bonus damage.',
           'longDesc': ''},
          {'id': 8128, 'key': 'DarkHarvest', 'icon': 'd.png', 'name': 'Dark Harvest',
           'shortDesc': 'Damaging a low health champion deals damage.', 'longDesc': ''},
        ],
      },
    ],
  },
]);

/// A small, ready-made GameData for widget tests (no images).
const testGameData = GameData(
  version: '16.24.1',
  champions: [
    Champion(id: 'Ahri', key: 103, name: 'Ahri', title: 'the Nine-Tailed Fox',
        classes: [ChampionClass.mage], damageType: DamageType.magic),
    Champion(id: 'Darius', key: 122, name: 'Darius', title: 'the Hand of Noxus',
        classes: [ChampionClass.fighter], damageType: DamageType.physical, heals: true),
    Champion(id: 'Soraka', key: 16, name: 'Soraka', title: 'the Starchild',
        classes: [ChampionClass.support], damageType: DamageType.magic, heals: true),
  ],
  items: [
    Item(id: '3123', name: "Executioner's Calling", cost: 800,
        stats: [ItemStat('Attack Damage', '15')],
        tags: {ItemTag.attackDamage, ItemTag.antiHeal},
        plaintext: 'Overcomes enemy regeneration', forDamage: DamageType.physical),
    Item(id: '3075', name: 'Thornmail', cost: 2450,
        stats: [ItemStat('Health', '150'), ItemStat('Armor', '75')],
        tags: {ItemTag.health, ItemTag.armor, ItemTag.antiHeal},
        plaintext: 'Reflects damage'),
  ],
  runeTrees: [
    RuneTree(name: 'Domination', slots: [
      [
        Rune(id: '8112', name: 'Electrocute', treeName: 'Domination', slot: 0,
            description: 'Burst damage.'),
        Rune(id: '8128', name: 'Dark Harvest', treeName: 'Domination', slot: 0,
            description: 'Execute damage.'),
      ],
    ]),
  ],
);

/// A repository that returns [data] or throws [error], counting the calls.
class FakeGameDataRepository implements GameDataRepository {
  FakeGameDataRepository({this.data = testGameData, this.error});

  final GameData data;
  final Object? error;
  int calls = 0;

  @override
  Future<GameData> load() async {
    calls++;
    if (error != null) throw error!;
    return data;
  }
}

const testUser = AppUser(id: 'user-1', email: 'player@example.com');

/// Accounts in memory. Starts signed in as [testUser] unless told otherwise.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({bool signedIn = true}) : _user = signedIn ? testUser : null;

  AppUser? _user;
  final _changes = StreamController<AppUser?>.broadcast();

  /// When set, sign-in and sign-up fail with this message.
  String? failWith;
  bool deleted = false;

  void _set(AppUser? user) {
    _user = user;
    _changes.add(user);
  }

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> get changes => _changes.stream;

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (failWith != null) throw BackendException(failWith!);
    _set(AppUser(id: 'user-1', email: email.trim()));
  }

  @override
  Future<bool> signUp({required String email, required String password}) async {
    await signIn(email: email, password: password);
    return true;
  }

  @override
  Future<void> signOut() async => _set(null);

  @override
  Future<void> deleteAccount() async {
    deleted = true;
    _set(null);
  }
}

/// Favourites in memory, like the server table.
class FakeFavouritesRepository implements FavouritesRepository {
  final saved = <SavedComparison>[];
  bool failNext = false;
  int loads = 0;

  void _maybeFail() {
    if (failNext) {
      failNext = false;
      throw const BackendException('Could not reach the server.');
    }
  }

  @override
  Future<List<SavedComparison>> load() async {
    loads++;
    return List.of(saved);
  }

  @override
  Future<void> add(SavedComparison c) async {
    _maybeFail();
    saved.insert(0, c);
  }

  @override
  Future<void> remove(SavedComparison c) async {
    _maybeFail();
    saved.remove(c);
  }
}

/// A live game: you play Darius with Soraka, against Ahri.
class FakeLiveGameRepository implements LiveGameRepository {
  FakeLiveGameRepository({this.error});

  final String? error;
  RiotId? lastRiotId;
  String? lastPlatform;

  @override
  Future<LiveGame> lookUp(RiotId riotId, String platform) async {
    lastRiotId = riotId;
    lastPlatform = platform;
    if (error != null) throw BackendException(error!);
    return const LiveGame(championKey: 122, allyKeys: [16], enemyKeys: [103]);
  }
}

/// Win rates on patch 16.24: Darius wins far more often with Thornmail
/// than with Executioner's Calling; against Ahri there are fewer games.
class FakeStatsRepository implements StatsRepository {
  FakeStatsRepository({this.error});

  final String? error;
  final queries = <String>[];

  @override
  Future<Map<String, WinStat>> itemWinRates({
    required String patch,
    required int championKey,
    int? opponentKey,
  }) async {
    queries.add('$patch/$championKey/${opponentKey ?? '-'}');
    if (error != null) throw BackendException(error!);
    if (patch != '16.24' || championKey != 122) return const {};
    if (opponentKey == 103) {
      return const {
        '3123': WinStat(games: 30, wins: 18),
        '3075': WinStat(games: 5, wins: 2),
      };
    }
    if (opponentKey != null) return const {};
    return const {
      '3123': WinStat(games: 200, wins: 90),
      '3075': WinStat(games: 200, wins: 130),
    };
  }
}
