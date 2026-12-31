import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'bootstrap/platform_services.dart';
import 'data/database.dart' show localBandId;
import 'data/demo_song.dart';
import 'data/play_history.dart';
import 'data/song_repository.dart';
import 'data/storage_providers.dart';
import 'data/trash.dart';
import 'platform/app_menu_entry.dart';
import 'platform/install_source.dart';
import 'settings/settings.dart';
import 'support/support_link.dart';
import 'sync/auth_providers.dart';
import 'sync/update_check.dart';
import 'update/whats_new.dart';
import 'ui/introduction/introduction.dart';
import 'ui/start_failed.dart';
import 'ui/widgets/logo.dart';
import 'util/log.dart';
import 'util/uncaught_errors.dart';

const _log = Log('app');

Future<void> main() => startSetding();

/// Starts the app with the services of [open] (a parameter for the tests).
/// When that fails, a screen says so; the app stayed on the splash screen
/// before (#2043).
Future<void> startSetding({
  Future<PlatformServices> Function() open = openPlatformServices,
}) async {
  // Path URLs on the web (`/sets/<id>`, not `/#/sets/<id>`), so a link
  // works in the browser and as an App Link (ADR-0065). No-op elsewhere.
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  // Logo while the local services start. On Android, iOS and the web it
  // replaces the identical native / HTML splash; on Windows and Linux it is
  // the first thing the window shows.
  final splash = Stopwatch()..start();
  logUncaughtErrors();
  runApp(const SplashScreen());
  try {
    await _start(splash, open);
  } catch (e, stackTrace) {
    _log.error('The app could not start', e, stackTrace);
    runApp(StartFailedApp(error: e));
  }
}

Future<void> _start(
  Stopwatch splash,
  Future<PlatformServices> Function() open,
) async {
  // Font embedded in PDF set lists (ADR-0013).
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Noto Sans',
    ], await rootBundle.loadString('assets/fonts/NotoSans-OFL.txt'));
    // Fallback for ♭ and ♯ in chords and the PDF exports (#1366, #2148).
    yield LicenseEntryWithLineBreaks([
      'Noto Music',
    ], await rootBundle.loadString('assets/fonts/NotoMusic-OFL.txt'));
    // Fallback for arrows in the PDF exports (#1359).
    yield LicenseEntryWithLineBreaks([
      'Noto Sans Math',
    ], await rootBundle.loadString('assets/fonts/NotoSansMath-OFL.txt'));
    // Compiled into flutter_zxing, the QR scanner (ADR-0005).
    yield LicenseEntryWithLineBreaks([
      'zxing-cpp',
    ], await rootBundle.loadString('assets/licenses/zxing-cpp-LICENSE.txt'));
    yield LicenseEntryWithLineBreaks([
      'stb',
    ], await rootBundle.loadString('assets/licenses/stb-LICENSE.txt'));
  });

  final (:db, :storage, :sessionStore) = await open();
  final prefs = await SharedPreferences.getInstance();
  // After a schema upgrade, fill new columns from the ChordPro sources.
  db.afterUpgrade = (db) => SongRepository(db, storage).refreshAllMetadata();
  // Opens and upgrades the database here, so that a failing upgrade is the
  // error to show and not one of the steps below.
  await db.customSelect('SELECT 1').get();
  await sessionStore.load();
  // Sent with every request, so the server can ask for an update (ADR-0029).
  final info = await PackageInfo.fromPlatform();
  final version = info.version;
  // A new installation has nothing new to tell (ADR-0041); before anything
  // else is stored on the device.
  final newInstallation = prefs.getKeys().isEmpty;
  await recordFirstStart(prefs, version);
  // The welcome pages and first-visit hints, on a new installation only
  // (ADR-0076).
  if (newInstallation) await markIntroductionPending(prefs);
  // The application menu entry follows a moved AppImage (#1006); in the
  // background, the app does not wait for it.
  unawaited(
    createAppMenuEntry()?.repairIfMoved().catchError((Object e) {
      _log.warning('Application menu entry not updated', e);
      return false;
    }),
  );
  // Files of attachments deleted while an undo was offered (#267); before
  // the UI, so that no new deletion is waiting for its undo.
  try {
    // The local library's trash after 30 days (ADR-0043).
    await TrashRepository(db, storage).purgeLocal();
    await SongRepository(db, storage).purgeDeletedFiles();
  } catch (e) {
    _log.warning('Deleted attachment files not purged', e);
  }
  try {
    // How the local library's songs were played at its gigs (ADR-0046); the
    // sync does this for the bands.
    await PlayHistoryRepository(db).freeze(localBandId);
  } catch (e) {
    _log.warning('Play history of the local library not frozen', e);
  }

  // Add an example song on the very first start. Not on web: the local
  // library it would go to is hidden there (ADR-0018).
  if (!kIsWeb && !(prefs.getBool('demoSeeded') ?? false)) {
    await SongRepository(db, storage).createSong(source: demoSongSource);
    await prefs.setBool('demoSeeded', true);
  }

  // Personal settings (ADR-0027): loaded before the UI, so that language
  // and theme are known from the first frame.
  final userSettings = await UserSettingsStore.open(db, prefs);

  final fromGooglePlay = await detectGooglePlayInstall();
  // The support link only outside the stores (ADR-0075).
  final supportLink = supportLinkEnabledFor(
    web: kIsWeb,
    buildFlag: supportLinkBuildFlag,
    platform: defaultTargetPlatform,
    googlePlay: fromGooglePlay,
  );
  if (supportLink) await countSupportStart(prefs, DateTime.now());
  // New releases only for installed release builds, not on iOS (ADR-0036,
  // ADR-0073).
  final updateCheck = updateCheckEnabledFor(
    web: kIsWeb,
    releaseMode: kReleaseMode,
    packageName: info.packageName,
    platform: defaultTargetPlatform,
  );
  await SplashScreen.waitForMinimum(splash);
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        userSettingsStoreProvider.overrideWithValue(userSettings),
        attachmentStorageProvider.overrideWithValue(storage),
        sessionStoreProvider.overrideWithValue(sessionStore),
        clientVersionProvider.overrideWithValue(version),
        updateCheckEnabledProvider.overrideWithValue(updateCheck),
        // Pre-releases by choice on Windows and Linux (ADR-0069).
        prereleaseUpdatesSupportedProvider.overrideWithValue(
          prereleaseUpdatesSupportedFor(
            updateCheck: updateCheck,
            platform: defaultTargetPlatform,
          ),
        ),
        // Play installs update in Google Play (ADR-0067).
        installedFromGooglePlayProvider.overrideWithValue(fromGooglePlay),
        supportLinkEnabledProvider.overrideWithValue(supportLink),
      ],
      child: const SetdingApp(),
    ),
  );
}
