import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart' show SimpleKeyPair;
import 'package:cryptography/dart.dart' show DartEd25519;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/app.dart';
import 'package:setding/platform/self_update_io.dart';
import 'package:setding/sync/auth_providers.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/update_check.dart';
import 'package:setding/ui/settings_screen.dart';
import 'package:setding/update/app_update.dart';
import 'package:setding/update/update_keys.dart';
import 'package:setding/update/update_providers.dart';

import 'sync_ui_test.dart' show syncNow;
import 'test_app.dart';

const _release = 'https://github.com/setDING/setDING/releases/download/v0.9.0';
const _setup = '$_release/setding-0.9.0-windows-x64-setup.exe';
final _setupBytes = utf8.encode('the setup');
final _setupHash = sha256.convert(_setupBytes).toString();
final _appImageHash = sha256.convert(utf8.encode('the AppImage')).toString();

/// What `tool/release/sign-updates.sh` (openssl) wrote for a release 0.9.0
/// with a key made for this test; the private key is not kept.
final _updates =
    'setding-update 1\n'
    'version 0.9.0\n'
    '$_setupHash  setding-0.9.0-windows-x64-setup.exe\n'
    '$_appImageHash  setding-0.9.0-linux-x64.AppImage\n';
const _key = 'Sf4KNPV1ez1xyV/W1E5U4zNIggEPdazp2lNHxEvq0PQ=';
const _signature =
    'jY6an1OMDN1nsqEtr3zzSMsfe1kxd1hDCB4g6pCp+FfT'
    'MXNP6fQhlU9YrX1gAQJcBQbu+XDjYES0ABxGukN+Bw==';

/// The GitHub release v0.9.0 with these files; null for one it lacks.
MockClient _github({
  String? sums,
  String? updates,
  String? signature = _signature,
  int status = 200,
  List<String>? requested,
}) => MockClient((request) async {
  final url = request.url.toString();
  requested?.add(url.split('/').last);
  http.Response text(String? body) =>
      body == null ? http.Response('', 404) : http.Response(body, status);
  return switch (url) {
    '$_release/SHA256SUMS' => text(sums),
    '$_release/UPDATES' => text(updates ?? _updates),
    '$_release/UPDATES.sig' => text(signature),
    _setup => http.Response.bytes(_setupBytes, 200),
    _ => http.Response('not found', 404),
  };
});

/// A key pair of the tests: its public key and signatures in Base64.
Future<SimpleKeyPair> _keyPair(int seed) =>
    DartEd25519().newKeyPairFromSeed(List.filled(32, seed));

Future<String> _public(SimpleKeyPair pair) async =>
    base64.encode((await pair.extractPublicKey()).bytes);

Future<String> _sign(SimpleKeyPair pair, String text) async => base64.encode(
  (await DartEd25519().sign(utf8.encode(text), keyPair: pair)).bytes,
);

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');

/// Updates of the Windows app from the GitHub releases (ADR-0035).
void main() {
  group('fetchUpdate', () {
    test('finds the setup and the AppImage with their signed checksums '
        '(ADR-0035, ADR-0038, ADR-0090)', () async {
      for (final (kind, name, hash) in [
        (
          SelfUpdateKind.windowsSetup,
          'setding-0.9.0-windows-x64-setup.exe',
          _setupHash,
        ),
        (
          SelfUpdateKind.appImage,
          'setding-0.9.0-linux-x64.AppImage',
          _appImageHash,
        ),
      ]) {
        final update = await fetchUpdate(
          _github(),
          '0.9.0',
          kind,
          keys: const [_key],
        );
        expect(update.version, '0.9.0');
        expect(update.setupName, name);
        expect(update.setupUrl, Uri.parse('$_release/$name'));
        expect(update.sha256, hash);
      }
    });

    test('refuses a release that is not signed, also with matching '
        'SHA256SUMS', () async {
      final sums = '$_setupHash  setding-0.9.0-windows-x64-setup.exe\n';
      for (final client in [
        _github(sums: sums, signature: null),
        _github(sums: sums, signature: ''),
        _github(sums: sums, updates: '$_updates\n'),
      ]) {
        await expectLater(
          fetchUpdate(
            client,
            '0.9.0',
            SelfUpdateKind.windowsSetup,
            keys: const [_key],
          ),
          throwsA(isA<UpdateNotVerifiedException>()),
        );
      }
      // The keys of the app do not accept the key of this test.
      await expectLater(
        fetchUpdate(_github(), '0.9.0', SelfUpdateKind.windowsSetup),
        throwsA(isA<UpdateNotVerifiedException>()),
      );
    });

    test('refuses a file that is not in the signed list', () async {
      final pair = await _keyPair(1);
      const text =
          'setding-update 1\nversion 0.9.0\n'
          '0000000000000000000000000000000000000000000000000000000000000000'
          '  setding-0.9.0-linux-x64.AppImage\n';
      await expectLater(
        fetchUpdate(
          _github(updates: text, signature: await _sign(pair, text)),
          '0.9.0',
          SelfUpdateKind.windowsSetup,
          keys: [await _public(pair)],
        ),
        throwsA(isA<UpdateNotVerifiedException>()),
      );
    });

    test('a server error is no missing signature', () {
      expect(
        fetchUpdate(_github(status: 503), '0.9.0', SelfUpdateKind.windowsSetup),
        throwsA(
          isA<UpdateException>().having(
            (e) => e,
            'kind',
            isNot(isA<UpdateNotVerifiedException>()),
          ),
        ),
      );
    });

    // Regression test for #2001: the macOS files follow after the release.
    test('a release without the macOS files is not ready', () async {
      await expectLater(
        fetchUpdate(
          _github(sums: '${'1' * 64}  setding-0.9.0-android.apk\n'),
          '0.9.0',
          SelfUpdateKind.macos,
        ),
        throwsA(isA<UpdateNotReadyException>()),
      );
      await expectLater(
        fetchUpdate(_github(), '0.9.0', SelfUpdateKind.macos),
        throwsA(isNot(isA<UpdateNotReadyException>())),
      );
    });
  });

  group('verifiedChecksums (ADR-0090)', () {
    Future<Map<String, String>> verify(
      String text,
      String signature,
      List<String> keys,
    ) => verifiedChecksums(
      utf8.encode(text),
      signature,
      version: '0.9.0',
      keys: keys,
    );
    final refused = throwsA(isA<UpdateNotVerifiedException>());

    test('reads the checksums of a valid signature', () async {
      expect(await verify(_updates, '$_signature\n', [_key]), {
        'setding-0.9.0-windows-x64-setup.exe': _setupHash,
        'setding-0.9.0-linux-x64.AppImage': _appImageHash,
      });
    });

    test('refuses a changed text or signature', () async {
      await expectLater(
        verify(_updates.replaceFirst('0.9.0-w', '0.9.1-w'), _signature, [_key]),
        refused,
      );
      final bytes = base64.decode(_signature);
      for (final i in [0, 31, 32, 63]) {
        final changed = [...bytes]..[i] ^= 1;
        await expectLater(
          verify(_updates, base64.encode(changed), [_key]),
          refused,
        );
      }
      for (final signature in [
        '',
        'not base64!',
        base64.encode(bytes.sublist(1)),
        base64.encode([...bytes, 0]),
        base64.encode(List.filled(64, 0)),
      ]) {
        await expectLater(verify(_updates, signature, [_key]), refused);
      }
    });

    test('accepts any of the keys, but no other', () async {
      final one = await _keyPair(1);
      final two = await _keyPair(2);
      final keys = [await _public(one), await _public(two)];
      for (final pair in [one, two]) {
        final signature = await _sign(pair, _updates);
        expect(await verify(_updates, signature, keys), hasLength(2));
      }
      final other = await _sign(await _keyPair(3), _updates);
      await expectLater(verify(_updates, other, keys), refused);
      await expectLater(verify(_updates, other, const []), refused);
    });

    test('refuses another version or format, also when signed', () async {
      final pair = await _keyPair(1);
      final keys = [await _public(pair)];
      for (final text in [
        _updates.replaceFirst('version 0.9.0', 'version 0.8.0'),
        _updates.replaceFirst('version 0.9.0', 'version 0.9.0-beta.1'),
        _updates.replaceFirst('update 1', 'update 2'),
        _updates.replaceFirst('setding-update 1\n', ''),
        '',
      ]) {
        await expectLater(
          verify(text, await _sign(pair, text), keys),
          refused,
          reason: text,
        );
      }
    });

    test('the app contains a key', () {
      expect(updateKeys, isNotEmpty);
      for (final key in updateKeys) {
        expect(base64.decode(key), hasLength(32));
      }
    });
  });

  test('parseSha256Sums reads text and binary mode lines', () {
    final a = 'A' * 64;
    final b = 'b' * 64;
    expect(parseSha256Sums('$a  one.exe\n$b *two words.zip\nnot a line\n'), {
      'one.exe': 'a' * 64,
      'two words.zip': b,
    });
  });

  group('downloadVerifiedUpdate', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('setding_update'));
    tearDown(() => dir.deleteSync(recursive: true));

    AvailableUpdate update(String hash) => AvailableUpdate(
      version: '0.9.0',
      setupName: 'setding-0.9.0-windows-x64-setup.exe',
      setupUrl: Uri.parse(_setup),
      sha256: hash,
    );

    test('saves the setup when the checksum matches', () async {
      final progress = <double>[];
      final path = await downloadVerifiedUpdate(
        _github(),
        update(_setupHash),
        into: dir,
        onProgress: progress.add,
      );
      expect(File(path).readAsBytesSync(), _setupBytes);
      expect(progress.last, 1.0);
    });

    test('refuses and deletes a setup with another checksum', () async {
      await expectLater(
        downloadVerifiedUpdate(_github(), update('0' * 64), into: dir),
        throwsA(isA<UpdateException>()),
      );
      expect(dir.listSync(), isEmpty);
    });
  });

  test('only the Windows app installed with the setup updates itself', () {
    final dir = Directory.systemTemp.createTempSync('setding_install');
    addTearDown(() => dir.deleteSync(recursive: true));
    final exe = '${dir.path}${Platform.pathSeparator}setding.exe';
    // The portable zip: no uninstaller next to the executable.
    expect(isInstalledWithSetup(executable: exe, windows: true), isFalse);
    File('${dir.path}${Platform.pathSeparator}unins000.exe').createSync();
    expect(isInstalledWithSetup(executable: exe, windows: true), isTrue);
    expect(isInstalledWithSetup(executable: exe, windows: false), isFalse);
  });

  test('only the Linux app started as an AppImage updates itself', () {
    final dir = Directory.systemTemp.createTempSync('setding_appimage');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/setding.AppImage')..createSync();
    expect(
      runningAppImage(environment: {'APPIMAGE': file.path}, linux: true),
      file.path,
    );
    // The unpacked tar.gz: no AppImage runtime.
    expect(runningAppImage(environment: {}, linux: true), isNull);
    expect(
      runningAppImage(
        environment: {'APPIMAGE': '${dir.path}/gone'},
        linux: true,
      ),
      isNull,
    );
    expect(
      runningAppImage(environment: {'APPIMAGE': file.path}, linux: false),
      isNull,
    );
  });

  group('macOS app (ADR-0072, #1349)', () {
    late Directory dir;
    late String bundle;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('setding_macos');
      bundle = '${dir.path}/setDING.app';
      Directory('$bundle/Contents/MacOS').createSync(recursive: true);
      File('$bundle/Contents/MacOS/setDING').writeAsStringSync('old');
    });

    tearDown(() async {
      await Process.run('chmod', ['-R', 'u+w', dir.path]);
      dir.deleteSync(recursive: true);
    });

    String exe() => '$bundle/Contents/MacOS/setDING';

    test('finds the zip of the version', () async {
      final update = await fetchUpdate(
        _github(sums: '${'b' * 64}  setding-0.9.0-macos.zip\n'),
        '0.9.0',
        SelfUpdateKind.macos,
      );
      expect(update.setupName, 'setding-0.9.0-macos.zip');
      expect(update.sha256, 'b' * 64);
    });

    test('only an app bundle it may write to updates itself', () {
      expect(runningMacApp(executable: exe(), macos: true), bundle);
      expect(runningMacApp(executable: exe(), macos: false), isNull);
      // `flutter run` and other builds outside a bundle.
      expect(
        runningMacApp(executable: '${dir.path}/MacOS/setDING', macos: true),
        isNull,
      );
      // Installed by another user, or run from a read-only copy.
      Process.runSync('chmod', ['555', bundle]);
      expect(runningMacApp(executable: exe(), macos: true), isNull);
    }, skip: Platform.isWindows);

    test('removes the leftovers of an earlier update', () {
      for (final leftover in [macUpdateFolder, macOldContents]) {
        Directory('$bundle/$leftover/x').createSync(recursive: true);
      }
      expect(runningMacApp(executable: exe(), macos: true), bundle);
      expect(Directory('$bundle/$macUpdateFolder').existsSync(), isFalse);
      expect(Directory('$bundle/$macOldContents').existsSync(), isFalse);
    });

    test('the new Contents replace the old ones, which are kept', () async {
      final app = '$bundle/$macUpdateFolder/setDING.app';
      Directory('$app/Contents/MacOS').createSync(recursive: true);
      File('$app/Contents/MacOS/setDING').writeAsStringSync('new');
      await replaceMacAppContents(app, bundle);
      expect(File(exe()).readAsStringSync(), 'new');
      expect(
        File('$bundle/$macOldContents/MacOS/setDING').readAsStringSync(),
        'old',
      );
      expect(Directory('$app/Contents').existsSync(), isFalse);
    });

    test('a failed swap leaves the old app as it was', () async {
      // The unpacked app has no Contents: the second rename fails.
      final app = '$bundle/$macUpdateFolder/setDING.app';
      Directory(app).createSync(recursive: true);
      await expectLater(
        replaceMacAppContents(app, bundle),
        throwsA(isA<FileSystemException>()),
      );
      expect(File(exe()).readAsStringSync(), 'old');
      expect(Directory('$bundle/$macOldContents').existsSync(), isFalse);
    });
  });

  test('a downloaded AppImage replaces the old one, executable', () async {
    final dir = Directory.systemTemp.createTempSync('setding_appimage');
    addTearDown(() => dir.deleteSync(recursive: true));
    final target = File('${dir.path}/setding.AppImage')
      ..writeAsStringSync('old');
    await Process.run('chmod', ['750', target.path]);
    final path = await downloadVerifiedUpdate(
      _github(),
      AvailableUpdate(
        version: '0.9.0',
        setupName: 'setding-0.9.0-linux-x64.AppImage',
        setupUrl: Uri.parse(_setup),
        sha256: _setupHash,
      ),
      to: '${target.path}.update',
    );
    await replaceAppImage(path, target.path);
    expect(target.readAsBytesSync(), _setupBytes);
    expect(File(path).existsSync(), isFalse);
    expect(target.statSync().mode & 0x1ff, 0x1e8); // 0750

    // A file that lost its executable bit gets it back.
    await Process.run('chmod', ['644', target.path]);
    File(path).writeAsStringSync('new');
    await replaceAppImage(path, target.path);
    expect(target.statSync().mode & 0x1ff, 0x1ed); // 0755
  }, skip: Platform.isWindows);

  group('macOS team signature (ADR-0080, #1655)', () {
    // What `codesign -dvv` prints for the release and for an ad-hoc build.
    const developerId = '''
Executable=/Applications/setDING.app/Contents/MacOS/setDING
Identifier=app.setding
Format=app bundle with Mach-O universal (x86_64 arm64)
CodeDirectory v=20500 size=1234 flags=0x10000(runtime) hashes=28+7 location=embedded
Signature size=9044
Authority=Developer ID Application: Jane Doe (AB12CD34EF)
Authority=Developer ID Certification Authority
Authority=Apple Root CA
Timestamp=Dec 8, 2026 at 5:40:17 PM
TeamIdentifier=AB12CD34EF
''';
    const adHoc = '''
Executable=/Applications/setDING.app/Contents/MacOS/setDING
Identifier=app.setding
CodeDirectory v=20400 size=1234 flags=0x2(adhoc) hashes=28+7 location=embedded
Signature=adhoc
TeamIdentifier=not set
''';

    test('a Developer ID signature names its team', () {
      expect(developerIdTeam(developerId), 'AB12CD34EF');
      expect(
        developerIdTeam(developerId.replaceAll('\n', '\r\n')),
        'AB12CD34EF',
      );
    });

    test('an ad-hoc signature has no team', () {
      expect(developerIdTeam(adHoc), isNull);
      expect(developerIdTeam(''), isNull);
    });

    test('other certificates of a team do not count', () {
      for (final authority in [
        'Apple Development: Jane Doe (XY98ZW76VU)',
        'Apple Distribution: Jane Doe (AB12CD34EF)',
        '3rd Party Mac Developer Application: Jane Doe (AB12CD34EF)',
      ]) {
        final info = developerId.replaceFirst(
          'Developer ID Application: Jane Doe (AB12CD34EF)',
          authority,
        );
        expect(developerIdTeam(info), isNull, reason: authority);
      }
    });

    test('nothing but a team ID becomes a team', () {
      for (final team in [
        '',
        'not set',
        'AB12CD34E',
        'ab12cd34ef',
        'AB12CD34EF" or "x',
      ]) {
        final info = developerId.replaceFirst(
          'TeamIdentifier=AB12CD34EF',
          'TeamIdentifier=$team',
        );
        expect(developerIdTeam(info), isNull, reason: team);
      }
      final missing = developerId.replaceFirst(
        'TeamIdentifier=AB12CD34EF\n',
        '',
      );
      expect(developerIdTeam(missing), isNull);
    });

    test('the requirement asks for the Developer ID of the team', () {
      expect(
        macTeamRequirement('AB12CD34EF'),
        'anchor apple generic '
        'and certificate 1[field.1.2.840.113635.100.6.2.6] exists '
        'and certificate leaf[field.1.2.840.113635.100.6.1.13] exists '
        'and certificate leaf[subject.OU] = "AB12CD34EF"',
      );
    });
  });

  group('installableUpdateProvider', () {
    ProviderContainer container({
      required bool supported,
      String? checked,
      String? latest,
    }) {
      final c = ProviderContainer(
        overrides: [
          selfUpdateKindProvider.overrideWithValue(
            supported ? SelfUpdateKind.windowsSetup : null,
          ),
          clientVersionProvider.overrideWithValue('0.8.0'),
          updateCheckProvider.overrideWithBuild((ref, _) => checked),
          serverConfigProvider.overrideWith(
            (ref) async => ServerConfig(latestClientVersion: latest),
          ),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('the version from the update check (ADR-0036)', () {
      expect(
        container(
          supported: true,
          checked: '0.9.0',
        ).read(installableUpdateProvider),
        '0.9.0',
      );
    });

    test('nothing where the app does not update itself', () {
      expect(
        container(
          supported: false,
          checked: '0.9.0',
        ).read(installableUpdateProvider),
        isNull,
      );
    });

    test('falls back to the server config, newer versions only', () async {
      for (final (latest, expected) in [
        ('0.9.0', '0.9.0'),
        ('0.8.0', null),
        (null, null),
      ]) {
        final c = container(supported: true, latest: latest);
        c.listen(installableUpdateProvider, (_, _) {});
        await c.read(serverConfigProvider.future);
        expect(c.read(installableUpdateProvider), expected, reason: latest);
      }
    });
  });

  group('UI', () {
    Widget build(
      TestApp app, {
      bool supported = true,
      bool enabled = true,
      Widget? home,
      http.Client? client,
    }) => ProviderScope(
      overrides: [
        if (client != null)
          updateHttpClientProvider.overrideWithValue(() => client),
        ...app.overrides,
        clientVersionProvider.overrideWithValue('0.8.0'),
        updateCheckEnabledProvider.overrideWithValue(enabled),
        selfUpdateKindProvider.overrideWithValue(
          supported ? SelfUpdateKind.windowsSetup : null,
        ),
      ],
      child: SetdingApp(home: home),
    );

    Future<TestApp> create(WidgetTester tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': 'en', 'currentBandId': 'b1'},
        user: _ann,
      );
      app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
      app.backend.config = const ServerConfig(latestClientVersion: '0.9.0');
      return app;
    }

    Future<void> afterStartDelay(WidgetTester tester) async {
      await tester.pump(UpdateCheck.startDelay);
      await tester.pumpAndSettle();
    }

    final snackbar = find.byKey(const Key('update-available-snackbar'));
    final install = find.byKey(const Key('update-available-install'));

    Future<void> openAbout(WidgetTester tester) async {
      final about = find.byKey(const Key('settings-category-about'));
      await tester.scrollUntilVisible(
        about,
        300,
        scrollable: find
            .descendant(
              of: find.byType(SettingsScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      // Not the last category: it may be scrolled in only partly.
      await tester.ensureVisible(about);
      await tester.pumpAndSettle();
      await tester.tap(about);
      await tester.pumpAndSettle();
    }

    testWidgets('the one-time hint offers to install, after asking', (
      tester,
    ) async {
      final app = await create(tester);
      await tester.pumpWidget(build(app));
      await afterStartDelay(tester);
      expect(snackbar, findsOneWidget);
      // In the hint; the overview's footer shows it too (ADR-0045).
      expect(
        find.descendant(
          of: snackbar,
          matching: find.text('setDING 0.9.0 is available'),
        ),
        findsOneWidget,
      );
      expect(install, findsOneWidget);
      expect(find.byKey(const Key('overview-update-install')), findsOneWidget);
      expect(find.text('Details'), findsNothing);

      // Installing asks first; cancelling changes nothing.
      await tester.tap(install);
      await tester.pumpAndSettle();
      expect(find.text('Install setDING 0.9.0?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('app-update-progress')), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('an update without a valid signature is not downloaded, and '
        'the message links to the release (ADR-0090)', (tester) async {
      final app = await create(tester);
      final requested = <String>[];
      await tester.pumpWidget(
        build(app, client: _github(signature: null, requested: requested)),
      );
      await afterStartDelay(tester);
      await tester.tap(install);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Install').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('app-update-progress')), findsNothing);
      expect(
        find.text(
          'setDING 0.9.0 was not installed: the signature of the update is '
          'missing or wrong.',
        ),
        findsOneWidget,
      );
      expect(find.text('Details'), findsOneWidget);
      expect(requested, ['UPDATES', 'UPDATES.sig']);
      await app.dispose(tester);
    });

    testWidgets('the Storage & info tile offers to install', (tester) async {
      final app = await create(tester);
      await tester.pumpWidget(build(app, home: const SettingsScreen()));
      await afterStartDelay(tester);
      await openAbout(tester);
      expect(find.byKey(const Key('update-available')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('update-available')),
          matching: install,
        ),
        findsOneWidget,
      );
      // Installing replaces the how-to text.
      expect(find.textContaining('Obtainium'), findsNothing);

      await tester.ensureVisible(install);
      await tester.pumpAndSettle();
      await tester.tap(install);
      await tester.pumpAndSettle();
      expect(find.text('Install setDING 0.9.0?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await app.dispose(tester);
    });

    testWidgets('no install action where the app does not update itself', (
      tester,
    ) async {
      final app = await create(tester);
      await tester.pumpWidget(
        build(app, supported: false, home: const SettingsScreen()),
      );
      await afterStartDelay(tester);
      await openAbout(tester);
      expect(find.byKey(const Key('update-available')), findsOneWidget);
      expect(install, findsNothing);
      expect(find.textContaining('Obtainium'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('a refused version offers to install the update', (
      tester,
    ) async {
      final app = await create(tester);
      // Before the daily check knew of the update: from the server config.
      await tester.pumpWidget(build(app, enabled: false));
      await tester.pumpAndSettle();
      app.backend.config = const ServerConfig(
        minClientVersion: '0.9.0',
        latestClientVersion: '0.9.0',
      );
      app.backend.failWith = BackendErrorKind.updateRequired;
      await syncNow(tester);

      expect(find.byKey(const Key('update-required-banner')), findsOneWidget);
      expect(find.byKey(const Key('update-install')), findsOneWidget);
      expect(find.byKey(const Key('update-copy-link')), findsNothing);
      expect(find.textContaining('Obtainium'), findsNothing);
      await app.dispose(tester);
    });
  });
}
