/// Which store installed the app (ADR-0067; no `dart:io`, ADR-0018).
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../util/log.dart';

const _log = Log('install');

/// The package name of Google Play, as Android reports the installer.
const googlePlayInstaller = 'com.android.vending';

/// Whether Google Play installed this app; false on other platforms, for
/// other installers (Obtainium, adb) and when Android does not say.
Future<bool> detectGooglePlayInstall({
  MethodChannel channel = const MethodChannel('app.setding/install_source'),
}) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
  try {
    return await channel.invokeMethod<String>('installer') ==
        googlePlayInstaller;
  } catch (e) {
    _log.info('Installer unknown: $e');
    return false;
  }
}

/// What the iOS side of the channel answers for an install from the App
/// Store, and for TestFlight, App Review and builds from Xcode (ADR-0075).
const appStoreInstaller = 'appStore';
const sandboxInstaller = 'sandbox';

/// Whether Apple installed this app: the App Store, TestFlight or App
/// Review, which all get the same build; App Review must find the tip jar
/// (ADR-0075). False on other platforms, in debug builds from Xcode and when
/// iOS does not say.
Future<bool> detectAppleInstall({
  MethodChannel channel = const MethodChannel('app.setding/install_source'),
  bool releaseMode = kReleaseMode,
}) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS || !releaseMode) {
    return false;
  }
  try {
    final installer = await channel.invokeMethod<String>('installer');
    return installer == appStoreInstaller || installer == sandboxInstaller;
  } catch (e) {
    _log.info('Installer unknown: $e');
    return false;
  }
}
