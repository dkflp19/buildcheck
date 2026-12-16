import 'package:buildcheck/data/game_data_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'test_app.dart';

void main() {
  testWidgets('pick a champion, an enemy, two items, compare and save', (
    tester,
  ) async {
    final favourites = FakeFavouritesRepository();
    await pumpApp(tester, favourites: favourites);
    expect(find.textContaining('Patch 16.24.1'), findsOneWidget);

    await tester.tap(find.text('Darius'));
    await tester.pumpAndSettle();
    expect(find.text('Enemy team (0/5)'), findsOneWidget);
    expect(find.text('Your team (0/4)'), findsOneWidget);

    await tester.tap(find.text('Add enemy'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Soraka'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Enemy team (1/5)'), findsOneWidget);
    expect(find.textContaining('Cuts healing'), findsWidgets);

    await tester.tap(find.textContaining("Executioner's Calling"));
    await tester.tap(find.textContaining('Thornmail'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compare'));
    await tester.pumpAndSettle();

    expect(find.text('Darius: compare'), findsOneWidget);
    expect(find.text('Against: Soraka'), findsOneWidget);
    expect(find.text('BuildCheck verdict'), findsOneWidget);
    expect(find.text('Cost'), findsOneWidget);

    await tester.tap(find.byTooltip('Save to favourites'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove from favourites'), findsOneWidget);
    expect(favourites.saved, hasLength(1)); // stored on the "server"
  });

  testWidgets('a failed save puts the star back and explains why', (
    tester,
  ) async {
    final favourites = FakeFavouritesRepository()..failNext = true;
    await pumpApp(
      tester,
      location: '/champion/Darius/compare/3123/3075',
      favourites: favourites,
    );
    await tester.tap(find.byTooltip('Save to favourites'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Save to favourites'), findsOneWidget);
    expect(find.text('Could not reach the server.'), findsOneWidget);
  });

  testWidgets('the search filters champions', (tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byType(TextField), 'ah');
    await tester.pumpAndSettle();
    expect(find.text('Ahri'), findsOneWidget);
    expect(find.text('Darius'), findsNothing);
  });

  testWidgets('a failed first load shows the error and Try again', (
    tester,
  ) async {
    await pumpApp(
      tester,
      gameData: FakeGameDataRepository(
        error: const GameDataException('No connection. Check your internet.'),
      ),
    );
    expect(find.textContaining('No connection'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('compare two runes', (tester) async {
    await pumpApp(tester, location: '/champion/Ahri/runes');
    await tester.tap(find.text('Electrocute'));
    await tester.tap(find.text('Dark Harvest'));
    await tester.pumpAndSettle();
    expect(find.text('Domination · Keystone'), findsNWidgets(2));
  });

  testWidgets('an unknown champion shows the not-found screen', (tester) async {
    await pumpApp(tester, location: '/champion/Nobody');
    expect(find.text('This page does not exist.'), findsOneWidget);
  });

  testWidgets('the about screen shows the Riot legal notice', (tester) async {
    await pumpApp(tester, location: '/about');
    expect(find.textContaining("isn't endorsed by Riot Games"), findsOneWidget);
  });
}
