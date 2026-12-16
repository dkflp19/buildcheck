import 'package:buildcheck/data/backend.dart';
import 'package:buildcheck/data/game_data_repository.dart';
import 'package:buildcheck/models/saved_comparison.dart';
import 'package:buildcheck/state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

void main() {
  late SharedPreferences prefs;

  Future<ProviderContainer> makeContainer({
    FakeGameDataRepository? repository,
    FakeFavouritesRepository? favourites,
    FakeAuthRepository? auth,
  }) async {
    final container = ProviderContainer.test(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        gameDataRepositoryProvider.overrideWithValue(
          repository ?? FakeGameDataRepository(),
        ),
        favouritesRepositoryProvider.overrideWithValue(
          favourites ?? FakeFavouritesRepository(),
        ),
        authRepositoryProvider.overrideWithValue(auth ?? FakeAuthRepository()),
      ],
    );
    return container;
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('the enemy team holds at most five champions', () async {
    final container = await makeContainer();
    final team = container.read(enemyTeamProvider.notifier);
    for (final id in ['a', 'b', 'c', 'd', 'e', 'f']) {
      team.toggle(id);
    }
    expect(container.read(enemyTeamProvider), ['a', 'b', 'c', 'd', 'e']);
  });

  test('toggling an enemy twice removes it', () async {
    final container = await makeContainer();
    final team = container.read(enemyTeamProvider.notifier);
    team.toggle('a');
    team.toggle('a');
    expect(container.read(enemyTeamProvider), isEmpty);
  });

  test('favourites load from the server for the signed-in user', () async {
    final favourites = FakeFavouritesRepository();
    const c = SavedComparison(championId: 'Darius', itemA: '3123', itemB: '3075');
    favourites.saved.add(c);
    final container = await makeContainer(favourites: favourites);
    expect(await container.read(favouritesProvider.future), [c]);
  });

  test('a toggle that the server refuses is undone', () async {
    final favourites = FakeFavouritesRepository();
    final container = await makeContainer(favourites: favourites);
    container.listen(favouritesProvider, (_, _) {});
    await container.read(favouritesProvider.future);
    const c = SavedComparison(championId: 'Darius', itemA: '3123', itemB: '3075');

    favourites.failNext = true;
    await expectLater(
      container.read(favouritesProvider.notifier).toggle(c),
      throwsA(isA<BackendException>()),
    );
    expect(container.read(favouritesProvider).value, isEmpty);
  });

  test('signed out: no favourites, and no server request', () async {
    final favourites = FakeFavouritesRepository();
    final container = await makeContainer(
      favourites: favourites,
      auth: FakeAuthRepository(signedIn: false),
    );
    expect(await container.read(favouritesProvider.future), isEmpty);
    expect(favourites.loads, 0);
  });

  test('the current user follows sign-in and sign-out', () async {
    final auth = FakeAuthRepository(signedIn: false);
    final container = await makeContainer(auth: auth);
    container.listen(currentUserProvider, (_, _) {});
    expect(container.read(currentUserProvider), isNull);

    await auth.signIn(email: 'a@b.cd', password: 'whatever1');
    await Future<void>.delayed(Duration.zero);
    expect(container.read(currentUserProvider)?.email, 'a@b.cd');

    await auth.signOut();
    await Future<void>.delayed(Duration.zero);
    expect(container.read(currentUserProvider), isNull);
  });

  test('SavedComparison survives encode and tryParse', () {
    const c = SavedComparison(championId: 'Ahri', itemA: '1', itemB: '2');
    expect(SavedComparison.tryParse(c.encode()), c);
    expect(SavedComparison.tryParse('broken'), isNull);
  });

  test('game data loads once; refresh loads again; no automatic retry', () async {
    final repository = FakeGameDataRepository();
    final container = await makeContainer(repository: repository);
    container.listen(gameDataProvider, (_, _) {});

    await container.read(gameDataProvider.future);
    expect(repository.calls, 1);

    container.read(gameDataProvider.notifier).refresh();
    await container.read(gameDataProvider.future);
    expect(repository.calls, 2);
  });

  test('a failed load becomes an error state, not a retry loop', () async {
    final repository = FakeGameDataRepository(
      error: const GameDataException('No connection. Check your internet.'),
    );
    final container = await makeContainer(repository: repository);
    container.listen(gameDataProvider, (_, _) {});

    await expectLater(
      container.read(gameDataProvider.future),
      throwsA(isA<GameDataException>()),
    );
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(repository.calls, 1);
    expect(container.read(gameDataProvider).hasError, isTrue);
  });
}
