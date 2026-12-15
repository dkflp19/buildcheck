import 'package:buildcheck/main.dart';
import 'package:buildcheck/router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> pumpApp(WidgetTester tester, {String location = '/'}) async {
  tester.view.physicalSize = const Size(500, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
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

    await tester.tap(find.text('Darius'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Enemy team (0/5)'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Soraka'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Enemy team (1/5)'), findsOneWidget);
    // Soraka heals, so the anti-heal note appears.
    expect(find.textContaining('Cuts healing'), findsWidgets);

    await tester.tap(find.textContaining("Executioner's Calling"));
    await tester.tap(find.textContaining('Thornmail'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compare'));
    await tester.pumpAndSettle();

    expect(find.text('Darius: compare'), findsOneWidget);
    expect(find.text('Against: Soraka'), findsOneWidget);
    expect(find.text('Cost'), findsOneWidget);
  });

  testWidgets('the search filters champions', (tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byType(TextField), 'ah');
    await tester.pumpAndSettle();
    expect(find.text('Ahri'), findsOneWidget);
    expect(find.text('Garen'), findsNothing);
  });

  testWidgets('an unknown champion shows the not-found screen', (tester) async {
    await pumpApp(tester, location: '/champion/nobody');
    expect(find.text('This page does not exist.'), findsOneWidget);
  });

  testWidgets('the about screen shows the Riot legal notice', (tester) async {
    await pumpApp(tester, location: '/about');
    expect(find.textContaining("isn't endorsed by Riot Games"), findsOneWidget);
  });
}
