import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../update/app_update.dart';

/// How this app updates itself, or null if it does not.
SelfUpdateKind? detectSelfUpdateKind() {
  if (isInstalledWithSetup()) return SelfUpdateKind.windowsSetup;
  if (runningAppImage() != null) return SelfUpdateKind.appImage;
  if (runningMacApp() != null) return SelfUpdateKind.macos;
  return null;
}

/// Whether this app was installed with the Windows setup (ADR-0035): Inno
/// Setup puts its uninstaller next to the executable. The portable zip has
/// none, so it is never updated in place (a setup would install a second
/// copy elsewhere).
bool isInstalledWithSetup({String? executable, bool? windows}) {
  if (!(windows ?? Platform.isWindows)) return false;
  final dir = p.dirname(executable ?? Platform.resolvedExecutable);
  return File(p.join(dir, 'unins000.exe')).existsSync();
}

/// The AppImage file this app runs from (ADR-0038), or null: the AppImage
/// runtime sets `APPIMAGE` to it. The unpacked tar.gz has none and never
/// updates itself.
String? runningAppImage({Map<String, String>? environment, bool? linux}) {
  if (!(linux ?? Platform.isLinux)) return null;
  final path = (environment ?? Platform.environment)['APPIMAGE'];
  if (path == null || path.isEmpty || !File(path).existsSync()) return null;
  return path;
}

/// Folder in the bundle where the new version is unpacked (#1349).
const macUpdateFolder = '.setding-update';

/// The old `Contents` of the bundle until the new version has started.
const macOldContents = '.setding-old-contents';

/// The `.app` bundle this app runs from (ADR-0072, #1349), or null: only
/// when the app may write to the bundle, so it can swap its `Contents`. That
/// holds in the user's own folders and in `/Applications` when the bundle
/// belongs to the user; not for an app macOS runs from a read-only copy
/// (App Translocation of a download that was never moved) or one installed
/// by another user. Leftovers of an earlier update are removed.
String? runningMacApp({String? executable, bool? macos}) {
  if (!(macos ?? Platform.isMacOS)) return null;
  // <bundle>.app/Contents/MacOS/<executable>
  final contents = p.dirname(
    p.dirname(executable ?? Platform.resolvedExecutable),
  );
  final bundle = p.dirname(contents);
  if (p.basename(contents) != 'Contents' || p.extension(bundle) != '.app') {
    return null;
  }
  if (!_writable(bundle)) return null;
  for (final leftover in [macUpdateFolder, macOldContents]) {
    final dir = Directory(p.join(bundle, leftover));
    try {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    } on FileSystemException {
      // Tried again at the next start.
    }
  }
  return bundle;
}

bool _writable(String dir) {
  final probe = File(p.join(dir, '.setding-write-test-$pid'));
  try {
    probe.writeAsStringSync('');
    probe.deleteSync();
    return true;
  } on FileSystemException {
    return false;
  }
}

/// Downloads the file of [update] and returns its path: into a new temporary
/// folder, or to [to] if given. Throws [UpdateException] (and deletes the
/// download) if the file does not match the release's checksum.
Future<String> downloadVerifiedUpdate(
  http.Client client,
  AvailableUpdate update, {
  void Function(double progress)? onProgress,
  Directory? into,
  String? to,
}) async {
  final file = File(
    to ??
        p.join(
          (into ?? await Directory.systemTemp.createTemp('setding-update-'))
              .path,
          update.setupName,
        ),
  );
  try {
    final response = await client.send(http.Request('GET', update.setupUrl));
    if (response.statusCode != 200) {
      throw UpdateException('${update.setupName}: HTTP ${response.statusCode}');
    }
    final total = response.contentLength;
    final digest = _DigestSink();
    final hasher = sha256.startChunkedConversion(digest);
    final out = file.openWrite();
    var received = 0;
    try {
      await for (final chunk in response.stream) {
        out.add(chunk);
        hasher.add(chunk);
        received += chunk.length;
        if (total != null && total > 0) onProgress?.call(received / total);
      }
    } finally {
      await out.close();
    }
    hasher.close();
    if (digest.value.toString() != update.sha256) {
      throw UpdateException('checksum mismatch for ${update.setupName}');
    }
    return file.path;
  } catch (_) {
    if (await file.exists()) await file.delete();
    rethrow;
  }
}

/// Downloads and installs [update] of [kind], then ends the app; the new
/// version starts by itself. Throws (and leaves the installed app as it was)
/// if the download or its check fails.
Future<void> installUpdateAndExit(
  http.Client client,
  AvailableUpdate update,
  SelfUpdateKind kind, {
  void Function(double progress)? onProgress,
}) async {
  switch (kind) {
    case SelfUpdateKind.windowsSetup:
      final setup = await downloadVerifiedUpdate(
        client,
        update,
        onProgress: onProgress,
      );
      await _runInstallerAndExit(setup);
    case SelfUpdateKind.appImage:
      final target = runningAppImage();
      if (target == null) throw const UpdateException('not an AppImage');
      final path = await downloadVerifiedUpdate(
        client,
        update,
        onProgress: onProgress,
        to: '$target.update',
      );
      await replaceAppImage(path, target);
      // Started a moment after this app ended, so the two never share the
      // database (the Linux app is not single-instance).
      await Process.start('/bin/sh', [
        '-c',
        r'sleep 2; exec "$0"',
        target,
      ], mode: ProcessStartMode.detached);
      exit(0);
    case SelfUpdateKind.macos:
      final bundle = runningMacApp();
      if (bundle == null) throw const UpdateException('not a writable app');
      // Unpacked in the bundle itself: on its volume, so the swap is two
      // renames, and writable since runningMacApp checked it.
      final staging = Directory(p.join(bundle, macUpdateFolder));
      await staging.create();
      try {
        final zip = await downloadVerifiedUpdate(
          client,
          update,
          onProgress: onProgress,
          into: staging,
        );
        final app = await unpackMacApp(zip, staging.path);
        await File(zip).delete();
        await verifyMacApp(app, team: await macSigningTeam(bundle));
        await replaceMacAppContents(app, bundle);
      } catch (_) {
        if (await staging.exists()) await staging.delete(recursive: true);
        rethrow;
      }
      // Started a moment after this app ended; the old contents are deleted
      // only then, since the running app still uses them.
      await Process.start('/bin/sh', [
        '-c',
        r'sleep 2; rm -rf "$1" "$2"; exec /usr/bin/open "$0"',
        bundle,
        p.join(bundle, macOldContents),
        staging.path,
      ], mode: ProcessStartMode.detached);
      exit(0);
  }
}

/// Unpacks the zip of a macOS release into [folder] with `ditto`, which
/// keeps the symbolic links of the frameworks, and returns the path of the
/// `.app` in it.
Future<String> unpackMacApp(String zip, String folder) async {
  final result = await Process.run('/usr/bin/ditto', ['-x', '-k', zip, folder]);
  if (result.exitCode != 0) {
    throw UpdateException('ditto: ${result.stderr}');
  }
  final apps = Directory(folder)
      .listSync()
      .whereType<Directory>()
      .where((d) => p.extension(d.path) == '.app')
      .toList();
  if (apps.length != 1) {
    throw UpdateException('${p.basename(zip)}: no single .app');
  }
  return apps.single.path;
}

/// The Apple team whose Developer ID certificate signed the app that
/// `codesign -dvv` printed [info] about, or null: for an ad-hoc signature
/// (the builds before ADR-0080, test builds, forks) and for every other kind
/// of certificate.
String? developerIdTeam(String info) {
  final lines = const LineSplitter().convert(info);
  if (!lines.any((l) => l.startsWith('Authority=Developer ID Application: '))) {
    return null;
  }
  for (final line in lines) {
    if (!line.startsWith('TeamIdentifier=')) continue;
    final team = line.substring('TeamIdentifier='.length).trim();
    // Goes into a code requirement: nothing but a team ID may get there.
    return RegExp(r'^[A-Z0-9]{10}$').hasMatch(team) ? team : null;
  }
  return null;
}

/// The code requirement "signed with a Developer ID certificate of [team]",
/// as Gatekeeper states it: Apple's root, the Developer ID intermediate and
/// leaf certificate, and the team in the leaf.
String macTeamRequirement(String team) =>
    'anchor apple generic '
    'and certificate 1[field.1.2.840.113635.100.6.2.6] exists '
    'and certificate leaf[field.1.2.840.113635.100.6.1.13] exists '
    'and certificate leaf[subject.OU] = "$team"';

/// The team that signed the app bundle [app] with Developer ID
/// ([developerIdTeam]); null also when its signature cannot be read.
Future<String?> macSigningTeam(String app) async {
  final result = await Process.run('/usr/bin/codesign', ['-dvv', app]);
  if (result.exitCode != 0) return null;
  // codesign prints the description on stderr.
  return developerIdTeam('${result.stderr}\n${result.stdout}');
}

/// Fails unless the code signature of [app] is intact, so a damaged unpack
/// never replaces the installed app, and, with [team], unless it is the
/// Developer ID signature of that team (ADR-0080): an app signed by the
/// owner's team takes updates only from the same team. Without [team] (the
/// installed app is signed ad hoc, ADR-0072) every intact signature passes,
/// which lets an ad-hoc copy update to the first signed release.
Future<void> verifyMacApp(String app, {String? team}) async {
  final result = await Process.run('/usr/bin/codesign', [
    '--verify',
    '--deep',
    '--strict',
    if (team != null) '-R=${macTeamRequirement(team)}',
    app,
  ]);
  if (result.exitCode != 0) {
    throw UpdateException('codesign: ${result.stderr}');
  }
}

/// Puts the `Contents` of the unpacked [app] in place of those of [bundle]
/// in two renames; the old ones are kept as [macOldContents] (deleted after
/// the restart). If the second rename fails, the old contents go back, so a
/// failure never leaves a broken app.
Future<void> replaceMacAppContents(String app, String bundle) async {
  final contents = p.join(bundle, 'Contents');
  final old = p.join(bundle, macOldContents);
  if (await Directory(old).exists()) {
    await Directory(old).delete(recursive: true);
  }
  await Directory(contents).rename(old);
  try {
    await Directory(p.join(app, 'Contents')).rename(contents);
  } catch (_) {
    await Directory(old).rename(contents);
    rethrow;
  }
}

/// Puts the verified AppImage [downloaded] in place of [target] (ADR-0038):
/// executable like the old one, then renamed over it in one step, so a
/// failure never leaves a broken AppImage. The running app keeps its old,
/// mounted file until it ends.
Future<void> replaceAppImage(String downloaded, String target) async {
  // Executable for everyone who may read it, like a fresh AppImage.
  final mode = (await File(target).stat()).mode & 0x1ff; // 0777
  final executable = mode | ((mode & 0x124) >> 2); // read 0444 → exec 0111
  final result = await Process.run('chmod', [
    executable.toRadixString(8),
    downloaded,
  ]);
  if (result.exitCode != 0) {
    await File(downloaded).delete();
    throw UpdateException('chmod: ${result.stderr}');
  }
  await File(downloaded).rename(target);
}

/// Starts the setup without questions ([installerArguments]) and ends the
/// app, so that the setup can replace its files. The setup starts the new
/// version afterwards.
Future<void> _runInstallerAndExit(String setupPath) async {
  await Process.start(
    setupPath,
    installerArguments,
    mode: ProcessStartMode.detached,
  );
  exit(0);
}

class _DigestSink implements Sink<Digest> {
  late Digest value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
