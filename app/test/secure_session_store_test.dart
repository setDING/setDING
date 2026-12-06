import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/sync/session_store.dart';

void main() {
  // An ad-hoc signed macOS app cannot use the data protection keychain
  // (ADR-0072): the session must go into the login keychain there.
  test('macOS keeps the session in the login keychain', () {
    final options = SecureSessionStore.defaultStorage.mOptions.toMap();
    expect(options['usesDataProtectionKeychain'], 'false');
  });

  // ADR-0078: every remembered session is an entry of its own.
  test('keeps the sessions of remembered accounts next to the session of '
      'an older version', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({'setding.session': 'active'});
    final store = SecureSessionStore();
    await store.load();
    expect(store.current, 'active');
    expect(store.remembered, isEmpty);

    await store.remember('bob', 'b');
    await store.remember('cat', 'c');
    await store.forget('bob');
    await store.forget('nobody');
    await store.write('active 2');

    final again = SecureSessionStore();
    await again.load();
    expect(again.current, 'active 2');
    expect(again.remembered, {'cat': 'c'});
    expect(await const FlutterSecureStorage().readAll(), {
      'setding.session': 'active 2',
      'setding.sessions': '["cat"]',
      'setding.session.cat': 'c',
    });
  });
}
