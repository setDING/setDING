import 'package:chordpro/chordpro.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database.dart' show localOwnerId;
import '../projection/projection_token_store.dart' show ProjectionTokenStore;
import '../sync/auth_providers.dart' show authProvider, sessionStoreProvider;
import '../sync/session_store.dart' show sessionServer;
import '../sync/sync_backend.dart' show defaultServerUrl;
import 'settings.dart';

/// The UI languages besides German (ADR-0008).
const otherUiLanguages = ['en', 'it', 'fr', 'es', 'pt'];

/// The locales the app supports; German is always Swiss German (`de-CH`).
const supportedUiLocales = [
  Locale('de', 'CH'),
  Locale('de'),
  Locale('en'),
  Locale('it'),
  Locale('fr'),
  Locale('es'),
  Locale('pt'),
];

/// Resolves the UI locale: the first system language the app has,
/// falling back to English for other system languages (ADR-0008).
Locale resolveLocale(Locale? setting, List<Locale> systemLocales) {
  if (setting != null) return setting;
  for (final l in systemLocales) {
    if (l.languageCode == 'de') return const Locale('de', 'CH');
    if (otherUiLanguages.contains(l.languageCode)) {
      return Locale(l.languageCode);
    }
  }
  return const Locale('en');
}

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Overridden in main()'),
);

/// The server URL (a device setting). Separate from [settingsProvider]:
/// the backend depends on it, and the personal settings depend on the
/// signed-in user from that backend.
///
/// Without a chosen server, a stored session keeps its own server: an app
/// updated to a build with another default (a pre-release uses the staging
/// server, ADR-0069) stays signed in where it was instead of signing out.
class ServerUrlNotifier extends Notifier<String> {
  @override
  String build() {
    final store = ref.watch(sessionStoreProvider);
    return ref.watch(sharedPreferencesProvider).getString('serverUrl') ??
        sessionServer(store.current) ??
        // Signed out, but the device remembers accounts (ADR-0078).
        store.remembered.values.map(sessionServer).nonNulls.firstOrNull ??
        initialServerUrl();
  }

  Future<void> set(String url) async {
    state = url;
    await ref.read(sharedPreferencesProvider).setString('serverUrl', url);
  }
}

final serverUrlProvider = NotifierProvider<ServerUrlNotifier, String>(
  ServerUrlNotifier.new,
);

/// The owner of the personal settings (ADR-0027): the signed-in user, or
/// [localOwnerId] while signed out.
final settingsOwnerProvider = Provider<String>(
  (ref) => ref.watch(authProvider.select((u) => u?.id)) ?? localOwnerId,
);

/// Settings of the current owner (personal, ADR-0027) and of this device.
class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final owner = ref.watch(settingsOwnerProvider);
    final store = ref.watch(userSettingsStoreProvider);
    final serverUrl = ref.watch(serverUrlProvider);
    // Changes from the sync (ADR-0027); the sync is paused in live mode, so
    // nothing changes on stage (ADR-0007).
    final sub = store.changes
        .where((o) => o == owner)
        .listen((_) => state = _compose(owner, ref.read(serverUrlProvider)));
    ref.onDispose(sub.cancel);
    return _compose(owner, serverUrl);
  }

  AppSettings _compose(String owner, String serverUrl) {
    final prefs = ref.read(sharedPreferencesProvider);
    return AppSettings.fromJson({
      // A device that projected before the switch existed (#2146) has an
      // address: it keeps the projection until it is switched off.
      'projectionEnabled': prefs.containsKey(ProjectionTokenStore.key),
      ...AppSettings.readPrefs(
        prefs,
        AppSettings.keysOf(SettingSyncScope.device),
      ),
      ...ref.read(userSettingsStoreProvider).data(owner),
      'serverUrl': serverUrl,
    });
  }

  Future<void> update(AppSettings Function(AppSettings) change) async {
    final before = state.toJson();
    state = change(state);
    final after = state.toJson();
    final personal = <String, Object>{};
    final device = <String, Object>{};
    for (final MapEntry(:key, :value) in after.entries) {
      if (before[key] == value) continue;
      (AppSettings.scopes[key] == SettingSyncScope.personal
              ? personal
              : device)[key] =
          value;
    }
    if (device.remove('serverUrl') case final String url) {
      await ref.read(serverUrlProvider.notifier).set(url);
    }
    await AppSettings.writePrefs(ref.read(sharedPreferencesProvider), device);
    if (personal.isNotEmpty) {
      await ref
          .read(userSettingsStoreProvider)
          .change(ref.read(settingsOwnerProvider), personal);
    }
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

/// Selection context for conditional directives; changes only with the
/// instrument and the user name, not with other settings.
final selectorsProvider = Provider<SelectorContext>((ref) {
  ref.watch(settingsProvider.select((s) => (s.instrument, s.userName)));
  return ref.read(settingsProvider).selectors;
});

/// The server when none is chosen in the settings:
/// - [configured]: `--dart-define=SETDING_SERVER_URL=...` at build time,
///   e.g. for `flutter run -d chrome` against a local backend;
/// - on the web client the page's own origin: it is served by the same
///   PocketBase (ADR-0018), so the API is same-origin (no CORS);
/// - otherwise [defaultServerUrl].
String initialServerUrl({
  bool web = kIsWeb,
  Uri? page,
  String configured = const String.fromEnvironment('SETDING_SERVER_URL'),
}) {
  if (configured.isNotEmpty) return configured;
  if (web) {
    final base = page ?? Uri.base;
    if (base.scheme == 'http' || base.scheme == 'https') return base.origin;
  }
  return defaultServerUrl;
}

/// How the names of other people are shown (ADR-0062).
final nameFormatProvider = Provider<NameFormat>(
  (ref) => ref.watch(settingsProvider.select((s) => s.nameFormat)),
);
