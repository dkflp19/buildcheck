import 'package:buildcheck/data/game_data_repository.dart';
import 'package:buildcheck/main.dart';
import 'package:buildcheck/router.dart';
import 'package:buildcheck/state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

Future<void> pumpApp(
  WidgetTester tester, {
  String location = '/',
  GameDataRepository? repository,
}) async {
  tester.view.physicalSize = const Size(500, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        gameDataRepositoryProvider.overrideWithValue(
          repository ?? FakeGameDataRepository(),
        ),
      ],
      child: BuildCheckApp(router: createRouter(initialLocation: location)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('pick a champion, an enemy, two items, and compare them', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.textContaining('Patch 16.24.1'), findsOneWidget);

    await tester.tap(find.text('Darius'));
    await tester.pumpAndSettle();
    expect(find.text('Enemy team (0/5)'), findsOneWidget);

    await tester.tap(find.text('Add enemy'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Soraka'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Enemy team (1/5)'), findsOneWidget);
    // Soraka heals, so the anti-heal notes appear.
    expect(find.textContaining('Cuts healing'), findsWidgets);

    await tester.tap(find.textContaining("Executioner's Calling"));
    await tester.tap(find.textContaining('Thornmail'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compare'));
    await tester.pumpAndSettle();

    expect(find.text('Darius: compare'), findsOneWidget);
    expect(find.text('Against: Soraka'), findsOneWidget);
    expect(find.text('Your team (0/4)'), findsNothing); // on the options screen only
    expect(find.text('Cost'), findsOneWidget);
    expect(find.text('BuildCheck verdict'), findsOneWidget);
    expect(find.textContaining('points'), findsWidgets);

    await tester.tap(find.byTooltip('Save to favourites'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove from favourites'), findsOneWidget);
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
      repository: FakeGameDataRepository(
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
    expect(find.text('Burst damage.'), findsNWidgets(2)); // list + card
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
