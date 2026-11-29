// The iOS usage descriptions (Info.plist): iOS shows them in its permission
// alerts and refuses the access, or the App Store the build, without them.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final plist = File('ios/Runner/Info.plist').readAsStringSync();

  String? description(String key) =>
      RegExp('<key>$key</key>\\s*<string>([^<]*)</string>')
          .firstMatch(plist)
          ?.group(1);

  test('every permission the app asks for is described', () {
    for (final key in [
      // Scanning the QR code of an invitation.
      'NSCameraUsageDescription',
      'NSPhotoLibraryUsageDescription',
      // Syncing with an own server in the local network (#1199): an outgoing
      // connection to a local address needs the Local Network permission
      // (Apple TN3179, #1172). The projection server only accepts incoming
      // connections and needs none.
      'NSLocalNetworkUsageDescription',
    ]) {
      expect(description(key), isNotNull, reason: key);
      expect(description(key)!.trim(), isNotEmpty, reason: key);
    }
  });
}
