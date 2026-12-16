import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';

import '../models/account.dart';
import '../models/live_game.dart';
import '../models/saved_comparison.dart';
import '../models/win_stats.dart';

/// A failure the app can explain to the user.
class BackendException implements Exception {
  const BackendException(this.message);

  final String message;

  @override
  String toString() => message;
}

const _offline = BackendException(
  'Could not reach the server. Check your connection and try again.',
);

// ---------------------------------------------------------------- accounts

abstract interface class AuthRepository {
  AppUser? get currentUser;

  /// Emits the user after every sign-in and null after every sign-out.
  Stream<AppUser?> get changes;

  Future<void> signIn({required String email, required String password});

  /// Creates an account. Returns true when the user is signed in at once,
  /// false when they must confirm their email address first.
  Future<bool> signUp({required String email, required String password});

  Future<void> signOut();

  /// Deletes the account and everything stored with it, then signs out.
  Future<void> deleteAccount();
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  static AppUser? _user(User? user) =>
      user == null ? null : AppUser(id: user.id, email: user.email ?? '');

  @override
  AppUser? get currentUser => _user(_client.auth.currentUser);

  @override
  Stream<AppUser?> get changes =>
      _client.auth.onAuthStateChange.map((state) => _user(state.session?.user));

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(() => _client.auth.signInWithPassword(
            email: email.trim(),
            password: password,
          ));

  @override
  Future<bool> signUp({required String email, required String password}) =>
      _guard(() async {
        final response = await _client.auth.signUp(
          email: email.trim(),
          password: password,
        );
        return response.session != null;
      });

  @override
  Future<void> signOut() => _guard(() => _client.auth.signOut());

  @override
  Future<void> deleteAccount() => _guard(() async {
        await _client.functions.invoke(deleteAccountFunction);
        await _client.auth.signOut();
      });
}

// -------------------------------------------------------------- favourites

abstract interface class FavouritesRepository {
  /// The signed-in user's favourites, newest first.
  Future<List<SavedComparison>> load();
  Future<void> add(SavedComparison comparison);
  Future<void> remove(SavedComparison comparison);
}

/// Stores favourites in the `favourites` table. Row-level security lets
/// each user see and change only their own rows.
class SupabaseFavouritesRepository implements FavouritesRepository {
  SupabaseFavouritesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<SavedComparison>> load() => _guard(() async {
        final rows = await _client
            .from('favourites')
            .select('champion_id, item_a, item_b')
            .order('created_at', ascending: false);
        return [
          for (final row in rows)
            SavedComparison(
              championId: row['champion_id'] as String,
              itemA: row['item_a'] as String,
              itemB: row['item_b'] as String,
            ),
        ];
      });

  @override
  Future<void> add(SavedComparison c) => _guard(() async {
        // upsert: saving the same comparison twice is not an error.
        await _client.from('favourites').upsert(
          {'champion_id': c.championId, 'item_a': c.itemA, 'item_b': c.itemB},
          onConflict: 'user_id,champion_id,item_a,item_b',
        );
      });

  @override
  Future<void> remove(SavedComparison c) => _guard(() async {
        await _client.from('favourites').delete().match({
          'champion_id': c.championId,
          'item_a': c.itemA,
          'item_b': c.itemB,
        });
      });
}

// --------------------------------------------------------------- live game

abstract interface class LiveGameRepository {
  /// The champions in [riotId]'s current game on [platform].
  Future<LiveGame> lookUp(RiotId riotId, String platform);
}

/// Asks our `live-game` server function, which holds the Riot API key. The
/// app never sees the key.
class SupabaseLiveGameRepository implements LiveGameRepository {
  SupabaseLiveGameRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<LiveGame> lookUp(RiotId riotId, String platform) => _guard(() async {
        final response = await _client.functions.invoke(
          liveGameFunction,
          body: {
            'gameName': riotId.gameName,
            'tagLine': riotId.tagLine,
            'platform': platform,
          },
        );
        final data = response.data;
        if (data is! Map<String, dynamic>) {
          throw const BackendException('The server sent an unexpected answer.');
        }
        return LiveGame.fromJson(data);
      });
}

// --------------------------------------------------------------- win rates

abstract interface class StatsRepository {
  /// Item win rates for [championKey] on [patch] (see win_stats.dart).
  /// When [opponentKey] is given: only games against that lane opponent.
  Future<Map<String, WinStat>> itemWinRates({
    required String patch,
    required int championKey,
    int? opponentKey,
  });
}

/// Reads the tables that the collect-matches function fills.
class SupabaseStatsRepository implements StatsRepository {
  SupabaseStatsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Map<String, WinStat>> itemWinRates({
    required String patch,
    required int championKey,
    int? opponentKey,
  }) => _guard(() async {
    final rows = opponentKey == null
        ? await _client
              .from('item_stats')
              .select('item_id, games, wins')
              .eq('patch', patch)
              .eq('champion_key', championKey)
        : await _client
              .from('matchup_item_stats')
              .select('item_id, games, wins')
              .eq('patch', patch)
              .eq('champion_key', championKey)
              .eq('opponent_key', opponentKey);
    return {
      for (final row in rows)
        '${row['item_id']}': WinStat(
          games: (row['games'] as num).toInt(),
          wins: (row['wins'] as num).toInt(),
        ),
    };
  });
}

// ----------------------------------------------------------------- errors

/// Runs [action] and turns every failure into a [BackendException] with a
/// message for the user.
Future<T> _guard<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on BackendException {
    rethrow;
  } on AuthException catch (e) {
    throw BackendException(_authMessage(e));
  } on FunctionException catch (e) {
    final details = e.details;
    final message = details is Map ? details['message'] : null;
    throw BackendException(
      message is String ? message : 'The server answered ${e.status}.',
    );
  } on PostgrestException catch (e) {
    // PGRST205: the table does not exist, so the server is not set up yet.
    if (e.code == 'PGRST205' || e.message.contains('Could not find the table')) {
      throw const BackendException(
        'This part is not set up on the server yet (see docs/SETUP.md).',
      );
    }
    throw BackendException('The server refused the request: ${e.message}');
  } on TypeError {
    // The answer did not have the expected shape.
    throw const BackendException('The server sent an unexpected answer.');
  } on Exception {
    throw _offline;
  }
}

String _authMessage(AuthException e) {
  final m = e.message.toLowerCase();
  if (m.contains('invalid login')) return 'Wrong email or password.';
  if (m.contains('already registered')) {
    return 'An account with this email already exists. Sign in instead.';
  }
  if (m.contains('email not confirmed')) {
    return 'Confirm your email address first: check your inbox.';
  }
  return e.message;
}
