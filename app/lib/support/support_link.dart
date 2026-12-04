/// The link to the page *Support setDING* of the website, and the one-time
/// hint to it (ADR-0075).
///
/// The stores do not let the apps lead to a payment outside their in-app
/// purchases (App Review guideline 3.1.1, Google Play's Payments policy), so
/// only builds outside the stores show it: the web client, and the release
/// builds from GitHub that set `--dart-define=SETDING_SUPPORT_LINK=true`
/// (`.github/workflows/release.yml`). The Google Play bundle and the iOS
/// build never set it.
library;

import 'dart:async';

import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ui/widgets/docs_link.dart' show docsPageUrl;

/// Whether this build was made to show the support link, set by the release
/// builds from GitHub.
const supportLinkBuildFlag = bool.fromEnvironment('SETDING_SUPPORT_LINK');

/// The page *Support setDING* in the language of [locale].
Uri supportPageUrl(Locale locale) => docsPageUrl('support', locale);

/// Whether this app shows the support link; overridden in main().
final supportLinkEnabledProvider = Provider<bool>((ref) => false);

/// Whether a build shows the support link: the web client always, an
/// installed app only when it was built with [buildFlag], and never on iOS
/// or when Google Play installed it, even with the flag.
bool supportLinkEnabledFor({
  required bool web,
  required bool buildFlag,
  required TargetPlatform platform,
  required bool googlePlay,
}) => web || (buildFlag && platform != TargetPlatform.iOS && !googlePlay);

/// When the hint is due at the earliest: after this many starts …
const supportHintMinStarts = 10;

/// … and this long after the first start.
const supportHintMinAge = Duration(days: 14);

const _firstStartKey = 'supportHint.firstStart';
const _startsKey = 'supportHint.starts';
const _shownKey = 'supportHint.shown';

/// Counts a start of the app for the hint; the first one also notes when.
Future<void> countSupportStart(SharedPreferences prefs, DateTime now) async {
  if (prefs.getBool(_shownKey) ?? false) return;
  if (prefs.getString(_firstStartKey) == null) {
    await prefs.setString(_firstStartKey, now.toIso8601String());
  }
  await prefs.setInt(_startsKey, (prefs.getInt(_startsKey) ?? 0) + 1);
}

/// Whether the hint is due, and if so marks it as shown: it comes once,
/// after [supportHintMinStarts] starts and [supportHintMinAge] since the
/// first one, when someone really uses setDING.
bool takeSupportHint(SharedPreferences prefs, DateTime now) {
  if (prefs.getBool(_shownKey) ?? false) return false;
  final first = DateTime.tryParse(prefs.getString(_firstStartKey) ?? '');
  final starts = prefs.getInt(_startsKey) ?? 0;
  if (first == null ||
      starts < supportHintMinStarts ||
      now.difference(first) < supportHintMinAge) {
    return false;
  }
  unawaited(prefs.setBool(_shownKey, true));
  return true;
}
