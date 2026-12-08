/// The introduction on the first start (ADR-0076): whether the welcome pages
/// are pending and which first-visit hints are still to show, kept in the
/// device's preferences.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart' show sharedPreferencesProvider;
import '../widgets/dialogs.dart';

/// Where a pending introduction is noted.
const introductionPendingKey = 'introduction.pending';

/// The places with a one-time hint on the first visit.
enum FirstVisitHint { live, editor }

/// Where [hint] is noted: false while it is still to show, true once shown.
/// Missing on installations from before the introduction, which never show
/// it.
String firstVisitHintKey(FirstVisitHint hint) =>
    'introduction.hint.${hint.name}';

/// Notes the welcome pages and every first-visit hint as pending. Called on
/// a new installation only, never after an update.
Future<void> markIntroductionPending(SharedPreferences prefs) async {
  await prefs.setBool(introductionPendingKey, true);
  await resetFirstVisitHints(prefs);
}

/// Shows the first-visit hints again (*Show introduction*).
Future<void> resetFirstVisitHints(SharedPreferences prefs) async {
  for (final hint in FirstVisitHint.values) {
    await prefs.setBool(firstVisitHintKey(hint), false);
  }
}

/// Whether the welcome pages are due. Opening them does not change it: only
/// closing them on purpose does ([completeIntroduction]), so pages that were
/// interrupted (the app closed or killed) come again at the next start
/// (#1457).
bool introductionDue(SharedPreferences prefs) =>
    prefs.getBool(introductionPendingKey) ?? false;

/// Notes the welcome pages as done: closed with *Done*, *Skip*, Esc or Back.
Future<void> completeIntroduction(SharedPreferences prefs) =>
    prefs.remove(introductionPendingKey);

/// Whether [hint] is due, and if so marks it as shown.
bool takeFirstVisitHint(SharedPreferences prefs, FirstVisitHint hint) {
  final key = firstVisitHintKey(hint);
  if (prefs.getBool(key) != false) return false;
  unawaited(prefs.setBool(key, true));
  return true;
}

/// How long a first-visit hint stays: it is longer than a usual message.
const firstVisitHintDuration = Duration(seconds: 12);

/// Shows [hint] at the bottom of the screen if it is due (ADR-0076). Returns
/// a future that completes when the hint is gone, or null when it was not
/// due.
Future<void>? offerFirstVisitHint(
  BuildContext context,
  WidgetRef ref,
  FirstVisitHint hint,
) {
  if (!takeFirstVisitHint(ref.read(sharedPreferencesProvider), hint)) {
    return null;
  }
  final l10n = AppLocalizations.of(context);
  return showMessageOn(
    ScaffoldMessenger.maybeOf(context),
    switch (hint) {
      FirstVisitHint.live => l10n.introductionLiveHint,
      FirstVisitHint.editor => l10n.introductionEditorHint,
    },
    key: Key('first-visit-hint-${hint.name}'),
    duration: firstVisitHintDuration,
    action: (
      key: Key('first-visit-hint-${hint.name}-ok'),
      label: l10n.ok,
      onPressed: () {},
    ),
  )?.closed;
}
