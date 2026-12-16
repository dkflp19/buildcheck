import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/game_data_repository.dart';
import '../models/game_data.dart';
import '../models/saved_comparison.dart';

/// The device's key-value store. main() opens it before the app starts and
/// overrides this provider; tests override it with an in-memory store.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override sharedPreferencesProvider'),
);

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// Where the game data comes from. Tests replace it with a fake.
final gameDataRepositoryProvider = Provider<GameDataRepository>(
  (ref) => DataDragonRepository(
    ref.watch(httpClientProvider),
    GameDataCache(ref.watch(sharedPreferencesProvider)),
  ),
);

/// The game data every screen shows: loading, data or an error.
///
/// No automatic retries: a failure shows a message and a Try again button.
final gameDataProvider = AsyncNotifierProvider<GameDataNotifier, GameData>(
  GameDataNotifier.new,
  retry: (retryCount, error) => null,
);

class GameDataNotifier extends AsyncNotifier<GameData> {
  @override
  Future<GameData> build() => ref.watch(gameDataRepositoryProvider).load();

  /// Loads the data again; does nothing while a load is running.
  void refresh() {
    if (state.isLoading) return;
    ref.invalidateSelf(asReload: true);
  }
}

/// The enemy team: up to five champion IDs.
///
/// Shared by every screen, so the teams stay when the user switches
/// champions or opens a comparison.
final enemyTeamProvider = NotifierProvider<TeamNotifier, List<String>>(
  () => TeamNotifier(maxSize: 5),
);

/// Your four teammates.
final allyTeamProvider = NotifierProvider<TeamNotifier, List<String>>(
  () => TeamNotifier(maxSize: 4),
);

class TeamNotifier extends Notifier<List<String>> {
  TeamNotifier({required this.maxSize});

  final int maxSize;

  @override
  List<String> build() => const [];

  /// Adds [championId], or removes it if it is already in the team. Does
  /// nothing when the team is full.
  void toggle(String championId) {
    if (state.contains(championId)) {
      state = [for (final id in state) if (id != championId) id];
    } else if (state.length < maxSize) {
      state = [...state, championId];
    }
  }

  /// Replaces the whole team, for example when it is read from the game.
  void set(List<String> championIds) {
    state = List.unmodifiable(championIds.take(maxSize));
  }

  void clear() => state = const [];
}

/// The comparisons the user saved, kept on the device.
final favouritesProvider =
    NotifierProvider<FavouritesNotifier, List<SavedComparison>>(
      FavouritesNotifier.new,
    );

class FavouritesNotifier extends Notifier<List<SavedComparison>> {
  static const _key = 'favourites';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  List<SavedComparison> build() => [
    for (final s in ref.watch(sharedPreferencesProvider).getStringList(_key) ??
        const <String>[])
      ?SavedComparison.tryParse(s),
  ];

  /// Saves [comparison], or removes it if it is already saved.
  Future<void> toggle(SavedComparison comparison) async {
    state = state.contains(comparison)
        ? [for (final c in state) if (c != comparison) c]
        : [comparison, ...state];
    await _prefs.setStringList(_key, [for (final c in state) c.encode()]);
  }
}
