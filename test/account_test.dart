import 'package:buildcheck/models/account.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('validateEmail', () {
    expect(validateEmail(''), isNotNull);
    expect(validateEmail('player'), isNotNull);
    expect(validateEmail(' player@example.com '), isNull);
  });

  test('validatePassword needs 8 characters', () {
    expect(validatePassword('short'), isNotNull);
    expect(validatePassword('long-enough'), isNull);
  });
}
