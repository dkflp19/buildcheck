import 'package:buildcheck/models/saved_comparison.dart';
import 'package:buildcheck/state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ProviderContainer container;

  setUp(() => container = ProviderContainer.test());

  test('the enemy team holds at most five champions', () {
    final team = container.read(enemyTeamProvider.notifier);
    for (final id in ['a', 'b', 'c', 'd', 'e', 'f']) {
      team.toggle(id);
    }
    expect(container.read(enemyTeamProvider), ['a', 'b', 'c', 'd', 'e']);
  });

  test('toggling an enemy twice removes it and gives a new list', () {
    final team = container.read(enemyTeamProvider.notifier);
    team.toggle('a');
    final before = container.read(enemyTeamProvider);
    team.toggle('a');
    expect(container.read(enemyTeamProvider), isEmpty);
    expect(container.read(enemyTeamProvider), isNot(same(before)));
  });

  test('a favourite is saved once and removed on the second toggle', () {
    const c = SavedComparison(championId: 'garen', itemA: 'x', itemB: 'y');
    final favourites = container.read(favouritesProvider.notifier);
    favourites.toggle(c);
    expect(container.read(favouritesProvider), [c]);
    favourites.toggle(
      const SavedComparison(championId: 'garen', itemA: 'x', itemB: 'y'),
    );
    expect(container.read(favouritesProvider), isEmpty);
  });
}
