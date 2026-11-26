import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/services/auth_service.dart';

void main() {
  test('wrong credentials map to one generic message', () {
    const expected = 'Incorrect email or password.';
    expect(AuthService.messageForCode('wrong-password'), expected);
    expect(AuthService.messageForCode('user-not-found'), expected);
    expect(AuthService.messageForCode('invalid-credential'), expected);
  });

  test('unknown error codes fall back to a safe message', () {
    expect(
      AuthService.messageForCode('something-new'),
      'Something went wrong. Please try again.',
    );
  });
}
