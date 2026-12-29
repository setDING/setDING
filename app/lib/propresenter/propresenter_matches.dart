import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/settings.dart' show sharedPreferencesProvider;
import 'propresenter_client.dart';
import 'propresenter_playlist.dart';

/// Stands for "no presentation" in [ProPresenterMatches]: the song becomes a
/// placeholder although a presentation has its title.
const proPresenterPlaceholder = '';

/// The presentations chosen by hand on this device (ADR-0086): the UUID of
/// the presentation by the ID of the song.
class ProPresenterMatches extends Notifier<Map<String, String>> {
  static const _key = 'proPresenterMatches';

  @override
  Map<String, String> build() {
    final stored = ref.watch(sharedPreferencesProvider).getString(_key);
    if (stored == null) return const {};
    try {
      return {
        for (final MapEntry(:key, :value)
            in (jsonDecode(stored) as Map<String, Object?>).entries)
          if (value is String) key: value,
      };
    } on Object {
      return const {};
    }
  }

  Future<void> choose(String songId, String presentation) async {
    state = {...state, songId: presentation};
    await ref
        .read(sharedPreferencesProvider)
        .setString(_key, jsonEncode(state));
  }
}

final proPresenterMatchesProvider =
    NotifierProvider<ProPresenterMatches, Map<String, String>>(
      ProPresenterMatches.new,
    );

/// The presentation for the song [title]: the one chosen by hand ([chosen],
/// its UUID), otherwise the one found by the title. A chosen one that
/// ProPresenter no longer has is ignored.
ProPresenterItem? matchPresentation(
  String title,
  String? chosen,
  List<ProPresenterItem> presentations,
) {
  if (chosen == proPresenterPlaceholder) return null;
  if (chosen != null) {
    for (final p in presentations) {
      if (p.uuid == chosen) return p;
    }
  }
  return findPresentation(title, presentations);
}
