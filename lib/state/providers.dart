import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/game_data_repository.dart';
import '../models/saved_comparison.dart';

/// The game data the app uses. Tests override it with their own data.
final gameDataRepositoryProvider = Provider<GameDataRepository>(
  (ref) => const SampleGameDataRepository(),
);

/// The enemy team the user entered: up to five champion IDs.
///
/// Shared by every screen, so the team stays the same when the user switches
/// champions or opens a comparison.
final enemyTeamProvider = NotifierProvider<EnemyTeamNotifier, List<String>>(
  EnemyTeamNotifier.new,
);

class EnemyTeamNotifier extends Notifier<List<String>> {
  static const maxEnemies = 5;

  @override
  List<String> build() => const [];

  /// Adds [championId], or removes it if it is already in the team. Does
  /// nothing when the team is full.
  void toggle(String championId) {
    if (state.contains(championId)) {
      state = [for (final id in state) if (id != championId) id];
    } else if (state.length < maxEnemies) {
      state = [...state, championId];
    }
  }

  void clear() => state = const [];
}

/// The comparisons the user saved. In memory for now; saved on the device
/// from sprint 4.
final favouritesProvider =
    NotifierProvider<FavouritesNotifier, List<SavedComparison>>(
      FavouritesNotifier.new,
    );

class FavouritesNotifier extends Notifier<List<SavedComparison>> {
  @override
  List<SavedComparison> build() => const [];

  /// Saves [comparison], or removes it if it is already saved.
  void toggle(SavedComparison comparison) {
    state = state.contains(comparison)
        ? [for (final c in state) if (c != comparison) c]
        : [comparison, ...state];
  }
}
