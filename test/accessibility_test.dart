import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_app.dart';

void main() {
  // An overflow would throw and fail the test.
  for (final location in [
    '/',
    '/champion/Darius',
    '/champion/Darius/compare/3123/3075',
    '/account',
    '/about',
  ]) {
    testWidgets('$location works with 2x text on a 360 px phone', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, location: location, size: const Size(360, 2400));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('icon buttons have labels for screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester);
    expect(find.bySemanticsLabel('Favourites'), findsOneWidget);
    expect(find.bySemanticsLabel('Account'), findsOneWidget);
    expect(find.bySemanticsLabel('Refresh game data'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('scores are read as one sentence', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, location: '/champion/Darius/compare/3123/3075');
    expect(find.bySemanticsLabel(RegExp(r'^Thornmail: \d+ of 100 points$')),
        findsOneWidget);
    semantics.dispose();
  });
}
