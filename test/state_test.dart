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
  }) async {
    final container = ProviderContainer.test(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        gameDataRepositoryProvider.overrideWithValue(
          repository ?? FakeGameDataRepository(),
        ),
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

  test('favourites are saved on the device and survive a restart', () async {
    const c = SavedComparison(championId: 'Darius', itemA: '3123', itemB: '3075');
    final first = await makeContainer();
    await first.read(favouritesProvider.notifier).toggle(c);
    expect(first.read(favouritesProvider), [c]);

    // A new container reads the same device store, like a new app start.
    final second = await makeContainer();
    expect(second.read(favouritesProvider), [c]);

    await second.read(favouritesProvider.notifier).toggle(c);
    expect(second.read(favouritesProvider), isEmpty);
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
