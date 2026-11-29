import 'package:flutter_test/flutter_test.dart';
import 'package:setding/sync/session_store.dart';

void main() {
  // An ad-hoc signed macOS app cannot use the data protection keychain
  // (ADR-0072): the session must go into the login keychain there.
  test('macOS keeps the session in the login keychain', () {
    final options = SecureSessionStore.defaultStorage.mOptions.toMap();
    expect(options['usesDataProtectionKeychain'], 'false');
  });
}
