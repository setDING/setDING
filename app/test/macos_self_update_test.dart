@TestOn('mac-os')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:setding/platform/self_update_io.dart';
import 'package:setding/update/app_update.dart';

/// The steps of the macOS self-update with the real tools (ADR-0072, #1349):
/// a release zip made by `ditto` like the release workflow's, unpacked with
/// its framework links, its ad-hoc signature checked, its Contents swapped
/// in. Runs on macOS only (the macos job of .github/workflows/ios.yml). The
/// macos job of .github/workflows/release.yml runs it with the signed and
/// notarised app in SETDING_SIGNED_MAC_APP, for the team's signature
/// (ADR-0080, #1655).
void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('setding_macos'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> run(String exe, List<String> args) async {
    final result = await Process.run(exe, args);
    expect(result.exitCode, 0, reason: '$exe $args: ${result.stderr}');
  }

  /// A signed app bundle like setDING.app: an executable and a framework
  /// whose library is a symbolic link into Versions/A.
  Future<String> makeApp(String parent, String version) async {
    final app = '$parent/setDING.app';
    final fw = '$app/Contents/Frameworks/demo.framework';
    Directory('$app/Contents/MacOS').createSync(recursive: true);
    Directory('$fw/Versions/A/Resources').createSync(recursive: true);
    File('$app/Contents/Info.plist').writeAsStringSync('''
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>setDING</string>
<key>CFBundleIdentifier</key><string>app.setding.test</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundlePackageType</key><string>APPL</string>
</dict></plist>
''');
    File('/usr/bin/true').copySync('$app/Contents/MacOS/setDING');
    File('/usr/bin/true').copySync('$fw/Versions/A/demo');
    File('$fw/Versions/A/Resources/Info.plist').writeAsStringSync('''
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>demo</string>
<key>CFBundleIdentifier</key><string>app.setding.demo</string>
<key>CFBundlePackageType</key><string>FMWK</string>
</dict></plist>
''');
    Link('$fw/Versions/Current').createSync('A');
    Link('$fw/demo').createSync('Versions/Current/demo');
    Link('$fw/Resources').createSync('Versions/Current/Resources');
    await run('/usr/bin/codesign', ['--force', '--sign', '-', fw]);
    await run('/usr/bin/codesign', ['--force', '--sign', '-', app]);
    return app;
  }

  test('a release zip is unpacked, checked and swapped in', () async {
    final installed = await makeApp(dir.path, '1.0.0');
    final release = Directory('${dir.path}/release')..createSync();
    final built = await makeApp(release.path, '2.0.0');
    final zip = '${dir.path}/setding-2.0.0-macos.zip';
    await run('/usr/bin/ditto', [
      '-c', '-k', '--sequesterRsrc', '--keepParent', built, zip, //
    ]);

    final staging = Directory('$installed/$macUpdateFolder')..createSync();
    final app = await unpackMacApp(zip, staging.path);
    expect(app, '${staging.path}/setDING.app');
    final link = '$app/Contents/Frameworks/demo.framework/demo';
    expect(FileSystemEntity.isLinkSync(link), isTrue);
    await verifyMacApp(app);

    await replaceMacAppContents(app, installed);
    expect(
      File('$installed/Contents/Info.plist').readAsStringSync(),
      contains('2.0.0'),
    );
    staging.deleteSync(recursive: true);
    Directory('$installed/$macOldContents').deleteSync(recursive: true);
    await verifyMacApp(installed);
  });

  test(
    'an ad-hoc signed app has no team and takes any intact update',
    () async {
      final app = await makeApp(dir.path, '2.0.0');
      expect(await macSigningTeam(app), isNull);
      await verifyMacApp(app, team: await macSigningTeam(app));
    },
  );

  test('an update that is not signed by the team is refused', () async {
    final app = await makeApp(dir.path, '2.0.0');
    await expectLater(
      verifyMacApp(app, team: 'AB12CD34EF'),
      throwsA(isA<UpdateException>()),
    );
  });

  test('a folder without a signature has no team', () async {
    expect(await macSigningTeam(dir.path), isNull);
  });

  // The release as the workflow exported it: signed with the team's
  // Developer ID, so it names its team, satisfies that team's requirement
  // and not another team's.
  final signed = Platform.environment['SETDING_SIGNED_MAC_APP'];
  test('the signed release takes updates of its own team only', () async {
    final team = await macSigningTeam(signed!);
    expect(team, isNotNull);
    await verifyMacApp(signed, team: team);
    final other = team == 'AB12CD34EF' ? 'ZZ99ZZ99ZZ' : 'AB12CD34EF';
    await expectLater(
      verifyMacApp(signed, team: other),
      throwsA(isA<UpdateException>()),
    );
    // An ad-hoc signed update is refused by the signed app.
    final adHoc = await makeApp(dir.path, '2.0.0');
    await expectLater(
      verifyMacApp(adHoc, team: team),
      throwsA(isA<UpdateException>()),
    );
  }, skip: signed == null ? 'needs SETDING_SIGNED_MAC_APP' : false);

  test('a damaged app is refused', () async {
    final app = await makeApp(dir.path, '2.0.0');
    File('$app/Contents/MacOS/setDING').writeAsStringSync('changed');
    await expectLater(verifyMacApp(app), throwsA(anything));
  });
}
