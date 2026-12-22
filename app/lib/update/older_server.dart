import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../platform/web_client.dart';
import '../sync/auth_providers.dart';
import '../util/semver.dart';

/// The version of the server when it is older than this app, or null
/// (#1947).
///
/// A pre-release on Google Play talks to the production server (ADR-0069),
/// and a self-hosted server may lag behind; the new features of the app then
/// work only after the server's update. Only for a signed-in person, never
/// in the web client (the server serves its own build) and only by minor
/// version (see [isServerBehind]).
final olderServerProvider = Provider<String?>((ref) {
  if (ref.watch(webClientProvider)) return null;
  if (ref.watch(authProvider) == null) return null;
  final app = ref.watch(clientVersionProvider);
  final server = ref.watch(serverConfigProvider).value?.serverVersion;
  if (app == null || server == null) return null;
  return isServerBehind(server, app) ? server : null;
});

const _notifiedKey = 'olderServer.notified';

/// Whether the one-time hint for the server version [server] and this
/// app's version [app] is still to be shown: once per pair, so it comes
/// again after the next app update if the server is still behind.
bool shouldNotifyOlderServer(
  SharedPreferences prefs,
  String server,
  String app,
) => prefs.getString(_notifiedKey) != '$server/$app';

/// The one-time hint for [server] and [app] was shown.
Future<void> markOlderServerNotified(
  SharedPreferences prefs,
  String server,
  String app,
) => prefs.setString(_notifiedKey, '$server/$app');
