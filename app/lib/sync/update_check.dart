import 'dart:async';

import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/settings.dart' show sharedPreferencesProvider;
import '../util/log.dart';
import '../util/semver.dart';
import 'auth_providers.dart';

const _log = Log('update');

/// Where new versions of the installed apps are published (ADR-0021).
const releasesUrl = 'https://github.com/setDING/setDING/releases';

/// The release page of [version].
Uri releasePageUrl(String version) =>
    Uri.parse('$releasesUrl/tag/v${version.replaceFirst(RegExp('^v'), '')}');

/// The store listing of the app on Google Play (ADR-0067); opens the Play
/// Store app on Android.
final googlePlayUrl = Uri.parse(
  'https://play.google.com/store/apps/details?id=app.setding',
);

/// Whether Google Play installed this app (ADR-0067): its updates come from
/// there, not from Obtainium or the GitHub release. Overridden in main().
final installedFromGooglePlayProvider = Provider<bool>((ref) => false);

/// Where to get [version]: the Google Play listing for Play installs,
/// otherwise its GitHub release page.
Uri updatePageUrl(String version, {required bool googlePlay}) =>
    googlePlay ? googlePlayUrl : releasePageUrl(version);

/// Whether this build looks for new releases (ADR-0036), see
/// [updateCheckEnabledFor]; the web client never does, since the server
/// always serves the current build. Overridden in main().
final updateCheckEnabledProvider = Provider<bool>((ref) => false);

/// Whether a build looks for new releases (ADR-0036): an installed release
/// build, not the web client, the Android beta build ([packageName] ends in
/// `.beta`) or iOS, which TestFlight and the App Store update (ADR-0073); a
/// hint to a GitHub release would lead iOS users nowhere.
bool updateCheckEnabledFor({
  required bool web,
  required bool releaseMode,
  required String packageName,
  required TargetPlatform platform,
}) =>
    !web &&
    releaseMode &&
    !packageName.endsWith('.beta') &&
    platform != TargetPlatform.iOS;

/// Whether [latest] is worth pointing to from [current]: newer, and a
/// pre-release only for people who already run a pre-release.
bool isUpdate(String latest, String current) =>
    compareVersions(latest, current) > 0 &&
    (!isPrerelease(latest) || isPrerelease(current));

/// The newer app version that is available, or null (ADR-0036).
///
/// Asks the server (`/api/setding/config`, `latestClientVersion`) a few
/// seconds after the start, at most once per [interval]; the answer is kept
/// on the device, so the hint stays while offline. Errors are silent.
final updateCheckProvider = NotifierProvider<UpdateCheck, String?>(
  UpdateCheck.new,
);

class UpdateCheck extends Notifier<String?> {
  /// How often the server is asked at most.
  static const interval = Duration(hours: 24);

  /// Delay after the start, so the check never competes with opening the app.
  static const startDelay = Duration(seconds: 5);

  static const _latestKey = 'updateCheck.latest';
  static const _checkedAtKey = 'updateCheck.checkedAt';
  static const _notifiedKey = 'updateCheck.notified';

  @override
  String? build() {
    if (!ref.watch(updateCheckEnabledProvider)) return null;
    final current = ref.watch(clientVersionProvider);
    if (current == null) return null;
    final prefs = ref.watch(sharedPreferencesProvider);
    final checkedAt = prefs.getInt(_checkedAtKey);
    final due =
        checkedAt == null ||
        DateTime.now().difference(
              DateTime.fromMillisecondsSinceEpoch(checkedAt),
            ) >=
            interval;
    if (due) {
      final timer = Timer(startDelay, () => _check(current));
      ref.onDispose(timer.cancel);
    }
    return _available(prefs.getString(_latestKey), current);
  }

  Future<void> _check(String current) async {
    try {
      await _fetch(current);
    } catch (e) {
      _log.info('Update check failed: $e');
    }
  }

  /// Asks the server now, regardless of [interval] (#1354), and returns
  /// the newer version or null. The one-time hint is not shown for a
  /// version found this way: the person asking sees the answer. Throws
  /// when the server cannot be reached.
  Future<String?> checkNow() async {
    final current = ref.read(clientVersionProvider);
    if (current == null || !ref.read(updateCheckEnabledProvider)) return null;
    final latest = await _fetch(current, notified: true);
    if (latest != null) _log.info('Update check by hand: $latest available');
    return latest;
  }

  /// Fetches the latest version from the server, keeps it and updates the
  /// state; [notified] marks a newer version as already hinted at.
  Future<String?> _fetch(String current, {bool notified = false}) async {
    final config = await ref.read(syncBackendProvider).fetchServerConfig();
    if (!ref.mounted) return null;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setInt(_checkedAtKey, DateTime.now().millisecondsSinceEpoch);
    // Kept when the server does not say (older server, working-tree
    // deploy), so a known update does not disappear.
    if (config.latestClientVersion case final latest?) {
      await prefs.setString(_latestKey, latest);
    }
    final available = _available(prefs.getString(_latestKey), current);
    if (notified && available != null) {
      await prefs.setString(_notifiedKey, available);
    }
    if (ref.mounted) state = available;
    return available;
  }

  static String? _available(String? latest, String current) =>
      latest != null && isUpdate(latest, current) ? latest : null;

  /// Whether the one-time hint for [version] is still to be shown.
  bool shouldNotify(String version) =>
      ref.read(sharedPreferencesProvider).getString(_notifiedKey) != version;

  /// The one-time hint for [version] was shown.
  Future<void> markNotified(String version) =>
      ref.read(sharedPreferencesProvider).setString(_notifiedKey, version);
}
