/// Updates of the installed app from the GitHub releases: the Windows app
/// installed with the setup (ADR-0035), the Linux AppImage (ADR-0038) and
/// the macOS app (ADR-0072).
///
/// Which version is current comes from the update check (ADR-0036); the app
/// downloads that release's file, checks it against the release's checksums
/// and installs it. The checksums of the setup and the AppImage are signed
/// (ADR-0090); the macOS app checks the signature of the new app instead
/// (ADR-0080).
library;

import 'dart:convert';

import 'package:cryptography/cryptography.dart'
    show KeyPairType, Signature, SimplePublicKey;
import 'package:cryptography/dart.dart' show DartEd25519;
import 'package:http/http.dart' as http;

import '../sync/update_check.dart' show releasesUrl;
import 'update_keys.dart';

/// How this app updates itself.
enum SelfUpdateKind {
  /// The Windows app installed with the setup (ADR-0035): the new setup runs
  /// silently over the installation.
  windowsSetup('-windows-x64-setup.exe'),

  /// The Linux AppImage (ADR-0038): the new AppImage replaces the file.
  appImage('-linux-x64.AppImage'),

  /// The macOS app (ADR-0072): the contents of the new zip's `setDING.app`
  /// replace those of the running bundle.
  macos('-macos.zip');

  const SelfUpdateKind(this.suffix);

  /// The end of the file name in a release (`setding-<version><suffix>`).
  final String suffix;

  /// The file of [version] in its release.
  String fileName(String version) => 'setding-$version$suffix';
}

/// Arguments for an update without questions: Inno Setup closes the running
/// app, installs over it and starts it again (`[Run]` without
/// `skipifsilent`, `app/windows/installer/setding.iss`).
const installerArguments = ['/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART'];

/// Where the file [name] of the release of [version] is downloaded from.
Uri releaseFileUrl(String version, String name) =>
    Uri.parse('$releasesUrl/download/v$version/$name');

/// The setup or AppImage of a release with its expected checksum.
class AvailableUpdate {
  const AvailableUpdate({
    required this.version,
    required this.setupName,
    required this.setupUrl,
    required this.sha256,
  });

  /// The release version without `v`, e.g. `0.9.0`.
  final String version;

  /// The file name of the setup or AppImage.
  final String setupName;

  /// Where it is downloaded from.
  final Uri setupUrl;

  /// The expected SHA-256 of the file, lower-case hex.
  final String sha256;
}

/// The update could not be downloaded or verified.
class UpdateException implements Exception {
  const UpdateException(this.message);

  final String message;

  @override
  String toString() => 'UpdateException: $message';
}

/// The release has no file for this system (yet): the macOS build is added
/// after the others (#2001).
class UpdateNotReadyException extends UpdateException {
  const UpdateNotReadyException(super.message);
}

/// The release has no valid signature for its files (ADR-0090): nothing of it
/// is installed.
class UpdateNotVerifiedException extends UpdateException {
  const UpdateNotVerifiedException(super.message);
}

/// The file of [kind] in the release of [version] (from the update check,
/// ADR-0036) and its checksum: for macOS from the release's `SHA256SUMS`,
/// otherwise from its signed `UPDATES`. Throws [UpdateNotReadyException] if
/// the release has no macOS build yet, [UpdateNotVerifiedException] if the
/// checksum is not signed with one of the [keys].
Future<AvailableUpdate> fetchUpdate(
  http.Client client,
  String version,
  SelfUpdateKind kind, {
  List<String> keys = updateKeys,
}) async {
  final name = kind.fileName(version);
  final String hash;
  if (kind == SelfUpdateKind.macos) {
    final response = await client.get(releaseFileUrl(version, 'SHA256SUMS'));
    if (response.statusCode != 200) {
      throw UpdateException('SHA256SUMS: HTTP ${response.statusCode}');
    }
    hash =
        parseSha256Sums(response.body)[name] ??
        (throw UpdateNotReadyException('no checksum for $name'));
  } else {
    final updates = await _signedFile(client, version, 'UPDATES');
    final signature = await _signedFile(client, version, 'UPDATES.sig');
    final sums = await verifiedChecksums(
      updates.bodyBytes,
      signature.body,
      version: version,
      keys: keys,
    );
    hash =
        sums[name] ??
        (throw UpdateNotVerifiedException('no signed checksum for $name'));
  }
  return AvailableUpdate(
    version: version,
    setupName: name,
    setupUrl: releaseFileUrl(version, name),
    sha256: hash,
  );
}

Future<http.Response> _signedFile(
  http.Client client,
  String version,
  String name,
) async {
  final response = await client.get(releaseFileUrl(version, name));
  if (response.statusCode == 404) {
    throw UpdateNotVerifiedException('the release has no $name');
  }
  if (response.statusCode != 200) {
    throw UpdateException('$name: HTTP ${response.statusCode}');
  }
  return response;
}

/// The checksums in [updates], the file `UPDATES` of a release (ADR-0090),
/// by file name. Throws [UpdateNotVerifiedException] unless [signature]
/// (Ed25519, Base64) is one of exactly these bytes by one of the [keys], and
/// they are for [version]: an older release, also signed, must not pass for
/// the new one.
Future<Map<String, String>> verifiedChecksums(
  List<int> updates,
  String signature, {
  required String version,
  List<String> keys = updateKeys,
}) async {
  final List<int> bytes;
  try {
    bytes = base64.decode(signature.trim());
  } on FormatException {
    throw const UpdateNotVerifiedException('UPDATES.sig is not Base64');
  }
  var valid = false;
  // 64 bytes are the only length of an Ed25519 signature.
  for (final key in bytes.length == 64 ? keys : const <String>[]) {
    valid =
        valid ||
        await DartEd25519().verify(
          updates,
          signature: Signature(
            bytes,
            publicKey: SimplePublicKey(
              base64.decode(key),
              type: KeyPairType.ed25519,
            ),
          ),
        );
  }
  if (!valid) {
    throw const UpdateNotVerifiedException('UPDATES has no valid signature');
  }
  final text = utf8.decode(updates, allowMalformed: true);
  final lines = const LineSplitter().convert(text);
  if (lines.length < 2 ||
      lines[0] != 'setding-update 1' ||
      lines[1] != 'version $version') {
    throw UpdateNotVerifiedException('UPDATES is not for $version');
  }
  return parseSha256Sums(text);
}

/// File name → lower-case SHA-256 from the output of `sha256sum`
/// (`<hash>  <name>`, or `<hash> *<name>` in binary mode).
Map<String, String> parseSha256Sums(String text) {
  final line = RegExp(r'^([0-9a-fA-F]{64}) [ *](.+)$');
  return {
    for (final l in const LineSplitter().convert(text))
      if (line.firstMatch(l.trim()) case final m?)
        m.group(2)!: m.group(1)!.toLowerCase(),
  };
}
