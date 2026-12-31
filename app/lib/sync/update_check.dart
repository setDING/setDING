import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../platform/http_client.dart';
import '../settings/settings.dart'
    show serverUrlProvider, sharedPreferencesProvider;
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
/// pre-release only for people who already run a pre-release or want them
/// ([prereleases]).
bool isUpdate(String latest, String current, {bool prereleases = false}) =>
    compareVersions(latest, current) > 0 &&
    (!isPrerelease(latest) || isPrerelease(current) || prereleases);

/// The newest releases of setDING on GitHub, pre-releases included.
final newestReleasesUrl = Uri.parse(
  'https://api.github.com/repos/setDING/setDING/releases?per_page=10',
);

/// The highest version among the newest releases on GitHub, pre-releases
/// included, or null if there is none. Throws when GitHub does not answer.
Future<String?> fetchNewestRelease(http.Client client) async {
  final response = await client
      .get(
        newestReleasesUrl,
        headers: const {'Accept': 'application/vnd.github+json'},
      )
      .timeout(const Duration(seconds: 20));
  if (response.statusCode != 200) {
    throw http.ClientException(
      'HTTP ${response.statusCode}',
      newestReleasesUrl,
    );
  }
  String? newest;
  for (final release in jsonDecode(response.body) as List) {
    if (release case {'tag_name': final String tag} when isVersion(tag)) {
      final version = tag.replaceFirst('v', '');
      if (newest == null || compareVersions(version, newest) > 0) {
        newest = version;
      }
    }
  }
  return newest;
}

/// Makes the client that asks GitHub for the newest release.
final releasesHttpClientProvider = Provider<http.Client Function()>(
  (ref) => createHttpClient,
);

/// Whether this device can choose to be offered pre-releases (ADR-0069):
/// Windows and Linux. Android has Google Play's open testing and Obtainium
/// for them. Overridden in main().
final prereleaseUpdatesSupportedProvider = Provider<bool>((ref) => false);

/// Whether a build on [platform] that checks for updates ([updateCheck])
/// offers the choice, see [prereleaseUpdatesSupportedProvider].
bool prereleaseUpdatesSupportedFor({
  required bool updateCheck,
  required TargetPlatform platform,
}) =>
    updateCheck &&
    (platform == TargetPlatform.windows || platform == TargetPlatform.linux);

/// Whether the person wants to be offered pre-releases, too: a setting of
/// this device, off by default. Only with it the update check asks GitHub
/// (ADR-0036).
final prereleaseUpdatesProvider = NotifierProvider<PrereleaseUpdates, bool>(
  PrereleaseUpdates.new,
);

class PrereleaseUpdates extends Notifier<bool> {
  static const _key = 'updateCheck.prereleases';

  @override
  bool build() =>
      ref.watch(prereleaseUpdatesSupportedProvider) &&
      (ref.watch(sharedPreferencesProvider).getBool(_key) ?? false);

  Future<void> set(bool on) async {
    final current = ref.read(clientVersionProvider);
    if (on && current != null && !isPrerelease(current)) {
      // A pre-release has the staging server as its default (ADR-0069): keep
      // the server of this app, also when nobody is signed in.
      final server = ref.read(serverUrlProvider);
      await ref.read(serverUrlProvider.notifier).set(server);
    }
    await ref.read(sharedPreferencesProvider).setBool(_key, on);
    if (ref.mounted) state = on;
  }
}

/// The newer app version that is available, or null (ADR-0036).
///
/// Asks the server (`/api/setding/config`, `latestClientVersion`) a few
/// seconds after the start, at most once per [interval]; the answer is kept
/// on the device, so the hint stays while offline. Errors are silent. With
/// [prereleaseUpdatesProvider] it asks GitHub for the newest release, too.
final updateCheckProvider = NotifierProvider<UpdateCheck, String?>(
  UpdateCheck.new,
);

class UpdateCheck extends Notifier<String?> {
  /// How often the server is asked at most.
  static const interval = Duration(hours: 24);

  /// Delay after the start, so the check never competes with opening the app.
  static const startDelay = Duration(seconds: 5);

  static const _latestKey = 'updateCheck.latest';
  static const _newestReleaseKey = 'updateCheck.newestRelease';
  static const _checkedAtKey = 'updateCheck.checkedAt';
  static const _notifiedKey = 'updateCheck.notified';

  Timer? _timer;

  @override
  String? build() {
    if (!ref.watch(updateCheckEnabledProvider)) return null;
    ref.watch(prereleaseUpdatesProvider);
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
      final timer = _timer = Timer(startDelay, () => _check(current));
      ref.onDispose(timer.cancel);
    }
    return _available(current);
  }

  Future<void> _check(String current) async {
    try {
      await _fetch(current);
    } catch (e) {
      _log.info('Update check failed: $e');
    }
  }

  /// Asks now, regardless of [interval] (#1354), and returns the newer
  /// version or null. The one-time hint is not shown for a version found
  /// this way: the person asking sees the answer. Throws when the server
  /// (or GitHub, for pre-releases) cannot be reached, unless the other one
  /// knows of a newer version.
  Future<String?> checkNow() async {
    final current = ref.read(clientVersionProvider);
    if (current == null || !ref.read(updateCheckEnabledProvider)) return null;
    _timer?.cancel();
    final latest = await _fetch(current, notified: true);
    if (latest != null) _log.info('Update check by hand: $latest available');
    return latest;
  }

  /// Fetches the latest version from the server, and the newest release from
  /// GitHub if pre-releases are wanted, keeps them and updates the state;
  /// [notified] marks a newer version as already hinted at.
  ///
  /// What one of them answers counts even if the other one fails; the check
  /// is then repeated at the next start.
  Future<String?> _fetch(String current, {bool notified = false}) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final backend = ref.read(syncBackendProvider);
    final makeClient = ref.read(releasesHttpClientProvider);
    final sources = <Future<void> Function()>[
      () async {
        final config = await backend.fetchServerConfig();
        // Kept when the server does not say (older server, working-tree
        // deploy), so a known update does not disappear.
        if (config.latestClientVersion case final latest?) {
          await prefs.setString(_latestKey, latest);
        }
      },
      if (ref.read(prereleaseUpdatesProvider))
        () async {
          final client = makeClient();
          try {
            if (await fetchNewestRelease(client) case final newest?) {
              await prefs.setString(_newestReleaseKey, newest);
            }
          } finally {
            client.close();
          }
        },
    ];
    (Object, StackTrace)? failure;
    var answered = false;
    for (final ask in sources) {
      try {
        await ask();
        answered = true;
      } catch (e, st) {
        failure ??= (e, st);
      }
    }
    if (failure == null) {
      await prefs.setInt(_checkedAtKey, DateTime.now().millisecondsSinceEpoch);
    }
    if (!ref.mounted) return null;
    final available = answered ? _available(current) : null;
    if (failure case (final e, final st) when available == null) {
      Error.throwWithStackTrace(e, st);
    }
    if (failure != null) _log.info('Update check incomplete: ${failure.$1}');
    if (notified && available != null) {
      await prefs.setString(_notifiedKey, available);
    }
    if (ref.mounted) state = available;
    return available;
  }

  /// The newest known version that is an update of [current], or null.
  String? _available(String current) {
    final prefs = ref.read(sharedPreferencesProvider);
    final prereleases = ref.read(prereleaseUpdatesProvider);
    String? newest;
    for (final version in [
      prefs.getString(_latestKey),
      if (prereleases) prefs.getString(_newestReleaseKey),
    ].nonNulls) {
      if (isUpdate(version, current, prereleases: prereleases) &&
          (newest == null || compareVersions(version, newest) > 0)) {
        newest = version;
      }
    }
    return newest;
  }

  /// Whether the one-time hint for [version] is still to be shown.
  bool shouldNotify(String version) =>
      ref.read(sharedPreferencesProvider).getString(_notifiedKey) != version;

  /// The one-time hint for [version] was shown.
  Future<void> markNotified(String version) =>
      ref.read(sharedPreferencesProvider).setString(_notifiedKey, version);
}
