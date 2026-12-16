import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'test_app.dart';

Finder field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  testWidgets('signed out: every page except About leads to the login', (
    tester,
  ) async {
    await pumpApp(
      tester,
      location: '/champion/Darius',
      auth: FakeAuthRepository(signedIn: false),
    );
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
    expect(find.text('Darius'), findsNothing);
  });

  testWidgets('signing in opens the page the user wanted', (tester) async {
    await pumpApp(
      tester,
      location: '/champion/Darius',
      auth: FakeAuthRepository(signedIn: false),
    );
    await tester.enterText(field('Email'), 'player@example.com');
    await tester.enterText(field('Password'), 'secret-pass');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enemy team (0/5)'), findsOneWidget);
  });

  testWidgets('the form checks the input before sending it', (tester) async {
    await pumpApp(tester, auth: FakeAuthRepository(signedIn: false));
    await tester.tap(find.text('No account yet? Create one'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Email'), 'not-an-email');
    await tester.enterText(field('Password'), 'short');
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.text('This is not an email address.'), findsOneWidget);
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
  });

  testWidgets('a wrong password shows the server message', (tester) async {
    final auth = FakeAuthRepository(signedIn: false)
      ..failWith = 'Wrong email or password.';
    await pumpApp(tester, auth: auth);
    await tester.enterText(field('Email'), 'player@example.com');
    await tester.enterText(field('Password'), 'wrong-pass');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Wrong email or password.'), findsOneWidget);
  });

  testWidgets('deleting the account asks first, then signs out', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await pumpApp(tester, location: '/account', auth: auth);
    expect(find.text('player@example.com'), findsOneWidget);

    await tester.tap(find.text('Delete my account'));
    await tester.pumpAndSettle();
    expect(find.text('Delete your account?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete account'));
    await tester.pumpAndSettle();

    expect(auth.deleted, isTrue);
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
  });
}
