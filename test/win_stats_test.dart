import 'package:buildcheck/models/win_stats.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:buildcheck/state/providers.dart';

import 'fixtures.dart';
import 'test_app.dart';

void main() {
  group('WinStat', () {
    test('rate and interval', () {
      const s = WinStat(games: 200, wins: 110);
      expect(s.rate, 0.55);
      final i = s.interval;
      expect(i.low, closeTo(0.481, 0.005));
      expect(i.high, closeTo(0.617, 0.005));
      expect(i.low, lessThan(s.rate));
      expect(i.high, greaterThan(s.rate));
    });

    test('fewer than 20 games are not enough', () {
      expect(const WinStat(games: 19, wins: 10).enough, isFalse);
      expect(const WinStat(games: 20, wins: 10).enough, isTrue);
    });

    test('adding two stats adds games and wins', () {
      final s = const WinStat(games: 10, wins: 4) + const WinStat(games: 5, wins: 5);
      expect(s.games, 15);
      expect(s.wins, 9);
    });
  });

  group('compareWinRates', () {
    test('a big gap with many games is a clear difference', () {
      expect(
        compareWinRates(
          const WinStat(games: 200, wins: 130),
          const WinStat(games: 200, wins: 90),
        ),
        WinRateVerdict.clearDifference,
      );
    });

    test('a small gap is within chance', () {
      expect(
        compareWinRates(
          const WinStat(games: 120, wins: 63),
          const WinStat(games: 150, wins: 75),
        ),
        WinRateVerdict.withinChance,
      );
    });

    test('too few games: no verdict', () {
      expect(
        compareWinRates(
          const WinStat(games: 10, wins: 9),
          const WinStat(games: 300, wins: 100),
        ),
        WinRateVerdict.notEnoughData,
      );
    });
  });

  group('patches', () {
    test('patchOf and previousPatch', () {
      expect(patchOf('16.24.1'), '16.24');
      expect(previousPatch('16.24'), '16.23');
      expect(previousPatch('17.1'), isNull);
    });

    test('a new patch with little data adds the previous patch', () {
      final r = combinePatches(
        current: '16.24',
        currentRows: const {'1': WinStat(games: 10, wins: 6)},
        previous: '16.23',
        previousRows: const {'1': WinStat(games: 90, wins: 44)},
      );
      expect(r.patchLabel, 'patches 16.23–16.24');
      expect(r.of('1').games, 100);
      expect(r.of('1').wins, 50);
    });

    test('a patch with enough data stands alone', () {
      final r = combinePatches(
        current: '16.24',
        currentRows: const {'1': WinStat(games: 5000, wins: 2600)},
        previous: '16.23',
        previousRows: const {'1': WinStat(games: 90, wins: 44)},
      );
      expect(r.patchLabel, 'patch 16.24');
      expect(r.of('1').games, 5000);
    });
  });

  test('the provider asks for the current and the previous patch', () async {
    final stats = FakeStatsRepository();
    final container = ProviderContainer.test(
      overrides: [statsRepositoryProvider.overrideWithValue(stats)],
    );
    final rates = await container.read(itemWinRatesProvider(
      (version: '16.24.1', championKey: 122, opponentKey: null),
    ).future);
    expect(stats.queries, containsAll(['16.24/122/-', '16.23/122/-']));
    expect(rates.of('3075').wins, 130);
  });

  testWidgets('the comparison shows real win rates and a clear verdict', (
    tester,
  ) async {
    await pumpApp(tester, location: '/champion/Darius/compare/3123/3075');
    expect(find.text('From real games'), findsOneWidget);
    expect(
      find.textContaining('won clearly more often with Thornmail'),
      findsOneWidget,
    );
    expect(find.textContaining('65.0 % in 200 games'), findsOneWidget);
  });

  testWidgets('the item list shows win rates and can sort by them', (
    tester,
  ) async {
    await pumpApp(tester, location: '/champion/Darius');
    expect(find.text('Win rate 65.0 % · 200 games'), findsOneWidget);
    await tester.tap(find.text('Highest win rate first'));
    await tester.pumpAndSettle();
    // Alphabetically Executioner's Calling comes first; by win rate, Thornmail.
    final thornmail = tester.getTopLeft(find.textContaining('Thornmail ·'));
    final executioner = tester.getTopLeft(find.textContaining("Executioner's Calling ·"));
    expect(thornmail.dy, lessThan(executioner.dy));
  });

  testWidgets('without data the card says so instead of guessing', (
    tester,
  ) async {
    await pumpApp(tester, location: '/champion/Ahri/compare/3123/3075');
    expect(find.textContaining('Not enough real games yet'), findsOneWidget);
  });

  testWidgets('a lane opponent with data gets its own line', (tester) async {
    await pumpApp(tester, location: '/champion/Darius');
    await tester.tap(find.text('Add enemy'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Ahri'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("Executioner's Calling"));
    await tester.tap(find.textContaining('Thornmail ·'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compare'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Against Ahri in the same lane'),
      findsOneWidget,
    );
  });
}
