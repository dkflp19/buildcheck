import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../data/backend.dart';
import '../data/game_data_repository.dart';
import '../models/account.dart';
import '../models/game_data.dart';
import '../models/saved_comparison.dart';
import '../models/win_stats.dart';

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

// ------------------------------------------------------------ account

/// Sign-in, sign-up and sign-out. Tests replace it with a fake.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(Supabase.instance.client),
);

/// The signed-in user, or null. The router watches it.
final currentUserProvider = NotifierProvider<CurrentUserNotifier, AppUser?>(
  CurrentUserNotifier.new,
);

class CurrentUserNotifier extends Notifier<AppUser?> {
  @override
  AppUser? build() {
    final repository = ref.watch(authRepositoryProvider);
    final subscription = repository.changes.listen((user) => state = user);
    ref.onDispose(subscription.cancel);
    return repository.currentUser;
  }
}

// --------------------------------------------------------- favourites

final favouritesRepositoryProvider = Provider<FavouritesRepository>(
  (ref) => SupabaseFavouritesRepository(Supabase.instance.client),
);

/// The signed-in user's saved comparisons, stored on the server so they
/// follow the account to another phone. Empty when nobody is signed in.
final favouritesProvider =
    AsyncNotifierProvider<FavouritesNotifier, List<SavedComparison>>(
      FavouritesNotifier.new,
      retry: (retryCount, error) => null,
    );

class FavouritesNotifier extends AsyncNotifier<List<SavedComparison>> {
  @override
  Future<List<SavedComparison>> build() async {
    // A new user gets a new list; nothing carries over between accounts.
    if (ref.watch(currentUserProvider) == null) return const [];
    return ref.watch(favouritesRepositoryProvider).load();
  }

  /// Saves [comparison], or removes it if it is already saved. The list
  /// changes at once; if the server refuses, it changes back and the
  /// [BackendException] reaches the caller.
  Future<void> toggle(SavedComparison comparison) async {
    final before = state.value ?? const <SavedComparison>[];
    final saved = before.contains(comparison);
    state = AsyncData(
      saved
          ? [for (final c in before) if (c != comparison) c]
          : [comparison, ...before],
    );
    final repository = ref.read(favouritesRepositoryProvider);
    try {
      if (saved) {
        await repository.remove(comparison);
      } else {
        await repository.add(comparison);
      }
    } on BackendException {
      state = AsyncData(before);
      rethrow;
    }
  }
}

// ---------------------------------------------------------- live game

final liveGameRepositoryProvider = Provider<LiveGameRepository>(
  (ref) => SupabaseLiveGameRepository(Supabase.instance.client),
);

// ---------------------------------------------------------- win rates

final statsRepositoryProvider = Provider<StatsRepository>(
  (ref) => SupabaseStatsRepository(Supabase.instance.client),
);

/// Which win rates to load: a champion on a game version, optionally only
/// against one lane opponent.
typedef WinRateQuery = ({String version, int championKey, int? opponentKey});

/// Item win rates from real ranked games. Forgotten when no screen shows
/// them, so opening a comparison later loads fresh numbers.
final itemWinRatesProvider = FutureProvider.family<ItemWinRates, WinRateQuery>(
  (ref, query) async {
    final repository = ref.watch(statsRepositoryProvider);
    final current = patchOf(query.version);
    final previous = previousPatch(current);
    Future<Map<String, WinStat>> load(String patch) => repository.itemWinRates(
      patch: patch,
      championKey: query.championKey,
      opponentKey: query.opponentKey,
    );
    final rows = await Future.wait([
      load(current),
      if (previous != null) load(previous),
    ]);
    return combinePatches(
      current: current,
      currentRows: rows[0],
      previous: previous,
      previousRows: rows.length > 1 ? rows[1] : const {},
    );
  },
  isAutoDispose: true,
  retry: (retryCount, error) => null,
);
