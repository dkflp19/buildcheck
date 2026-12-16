import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_data.dart';
import 'data_dragon_parser.dart';

/// A failure the app can explain to the user.
class GameDataException implements Exception {
  const GameDataException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Where the game data comes from.
abstract interface class GameDataRepository {
  /// The newest game data. Throws [GameDataException] when nothing can be
  /// loaded, not even a saved copy.
  Future<GameData> load();
}

/// Loads Riot's Data Dragon files for the newest patch and keeps a copy on
/// the device, so the app also works offline. No API key is needed.
class DataDragonRepository implements GameDataRepository {
  DataDragonRepository(
    this._client,
    this._cache, {
    this.baseUrl = dataDragonBase,
    this.timeout = const Duration(seconds: 15),
  });

  final http.Client _client;
  final GameDataCache _cache;
  final String baseUrl;
  final Duration timeout;

  @override
  Future<GameData> load() async {
    final String version;
    try {
      version = latestVersion(await _getJson('$baseUrl/api/versions.json'));
    } on GameDataException {
      // No network: use the copy saved last time, if there is one.
      final saved = _cache.read();
      if (saved != null) return _parse(saved, fromCache: true);
      rethrow;
    }

    final saved = _cache.read();
    if (saved != null && saved.version == version) return _parse(saved);

    final cdn = '$baseUrl/cdn/$version/data/en_US';
    final raw = RawGameData(
      version: version,
      champions: await _getText('$cdn/champion.json'),
      items: await _getText('$cdn/item.json'),
      runes: await _getText('$cdn/runesReforged.json'),
    );
    final data = _parse(raw); // parse first: never save a broken copy
    await _cache.write(raw);
    return data;
  }

  GameData _parse(RawGameData raw, {bool fromCache = false}) {
    try {
      final items = jsonDecode(raw.items) as Map<String, dynamic>;
      return GameData(
        version: raw.version,
        champions: parseChampions(
          jsonDecode(raw.champions) as Map<String, dynamic>,
          raw.version,
        ),
        items: parseItems(items, raw.version),
        statGold: parseStatGoldValues(items),
        runeTrees: parseRuneTrees(jsonDecode(raw.runes) as List<dynamic>),
        fromCache: fromCache,
      );
    } on Object {
      throw const GameDataException(
        'The game data could not be read. Please try again later.',
      );
    }
  }

  Future<List<dynamic>> _getJson(String url) async {
    final text = await _getText(url);
    try {
      return jsonDecode(text) as List<dynamic>;
    } on Object {
      throw const GameDataException('The game data could not be read.');
    }
  }

  Future<String> _getText(String url) async {
    final http.Response response;
    try {
      response = await _client.get(Uri.parse(url)).timeout(timeout);
    } on TimeoutException {
      throw const GameDataException(
        'The game data server did not answer in time. Check your connection.',
      );
    } on http.ClientException {
      throw const GameDataException('No connection. Check your internet.');
    }
    if (response.statusCode != 200) {
      throw GameDataException(
        'The game data server answered ${response.statusCode}. '
        'Try again later.',
      );
    }
    return utf8.decode(response.bodyBytes);
  }
}

/// The three Data Dragon files of one version, as downloaded.
class RawGameData {
  const RawGameData({
    required this.version,
    required this.champions,
    required this.items,
    required this.runes,
  });

  final String version;
  final String champions;
  final String items;
  final String runes;
}

/// Keeps the last downloaded version on the device. Only one version is
/// kept, so the cache never grows.
class GameDataCache {
  GameDataCache(this._prefs);

  final SharedPreferences _prefs;

  static const _version = 'dd.version';
  static const _champions = 'dd.champions';
  static const _items = 'dd.items';
  static const _runes = 'dd.runes';

  RawGameData? read() {
    final version = _prefs.getString(_version);
    final champions = _prefs.getString(_champions);
    final items = _prefs.getString(_items);
    final runes = _prefs.getString(_runes);
    if (version == null || champions == null || items == null || runes == null) {
      return null;
    }
    return RawGameData(
      version: version,
      champions: champions,
      items: items,
      runes: runes,
    );
  }

  Future<void> write(RawGameData raw) async {
    // The version is written last, so a half-written copy is never read.
    await _prefs.remove(_version);
    await _prefs.setString(_champions, raw.champions);
    await _prefs.setString(_items, raw.items);
    await _prefs.setString(_runes, raw.runes);
    await _prefs.setString(_version, raw.version);
  }
}
