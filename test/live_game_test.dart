import 'package:buildcheck/models/live_game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'test_app.dart';

void main() {
  group('RiotId.tryParse', () {
    test('reads Name#TAG', () {
      final id = RiotId.tryParse('Hide on bush#KR1')!;
      expect(id.gameName, 'Hide on bush');
      expect(id.tagLine, 'KR1');
    });

    test('rejects input without a tag or with bad lengths', () {
      expect(RiotId.tryParse('NoTag'), isNull);
      expect(RiotId.tryParse('#EUNE'), isNull);
      expect(RiotId.tryParse('Ab#EUNE'), isNull); // name too short
      expect(RiotId.tryParse('Player#TOOLONG'), isNull);
    });
  });

  test('LiveGame.fromJson reads champions only', () {
    final game = LiveGame.fromJson({
      'champion': 122,
      'allies': [16, 1, 2, 3],
      'enemies': [103, 4, 5, 6, 7],
    });
    expect(game.championKey, 122);
    expect(game.allyKeys, hasLength(4));
    expect(game.enemyKeys.first, 103);
  });

  testWidgets('reading the live game fills both teams and opens my champion', (
    tester,
  ) async {
    final liveGame = FakeLiveGameRepository();
    await pumpApp(tester, liveGame: liveGame);

    await tester.tap(find.text('Read teams from my game'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Player One#EUNE');
    await tester.tap(find.text('Read teams'));
    await tester.pumpAndSettle();

    expect(liveGame.lastRiotId.toString(), 'Player One#EUNE');
    expect(liveGame.lastPlatform, 'eun1');
    expect(find.text('Darius'), findsOneWidget); // the app bar of my champion
    expect(find.text('Enemy team (1/5)'), findsOneWidget);
    expect(find.text('Your team (1/4)'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'Ahri'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'Soraka'), findsOneWidget);
  });

  testWidgets('a player not in a game sees why', (tester) async {
    await pumpApp(
      tester,
      liveGame: FakeLiveGameRepository(
        error: 'This player is not in a game right now.',
      ),
    );
    await tester.tap(find.text('Read teams from my game'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Player One#EUNE');
    await tester.tap(find.text('Read teams'));
    await tester.pumpAndSettle();
    expect(find.text('This player is not in a game right now.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget); // still open
  });

  testWidgets('an invalid Riot ID is caught before any request', (
    tester,
  ) async {
    final liveGame = FakeLiveGameRepository();
    await pumpApp(tester, liveGame: liveGame);
    await tester.tap(find.text('Read teams from my game'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'no tag');
    await tester.tap(find.text('Read teams'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your Riot ID as Name#TAG.'), findsOneWidget);
    expect(liveGame.lastRiotId, isNull);
  });
}
