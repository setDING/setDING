import 'package:chordpro/chordpro.dart' hide Key;
import 'package:flutter/foundation.dart';

import '../../l10n/generated/app_localizations.dart';
import '../render/render_cache.dart';
import 'live_item.dart';

/// The songs whose hidden parts are shown for now (ADR-0007, #1981), by song
/// id: owned by the live screen, so it ends with live mode; no setting and
/// no personal adjustment changes.
class ShownHiddenParts extends ChangeNotifier {
  final _songs = <String>{};

  bool contains(String songId) => _songs.contains(songId);

  void toggle(String songId) {
    if (!_songs.remove(songId)) _songs.add(songId);
    notifyListeners();
  }
}

/// The sequence a song follows in live mode: the set's, the band's, or the
/// song's own.
String? liveSequenceOf(LiveItem item, Song parsed) =>
    item.setSequence ??
    item.arrangement?.sequence ??
    parsed.metaValue('x_sequence');

/// What the personal settings leave out of a song in live mode.
@immutable
class HiddenParts {
  const HiddenParts({this.outside = const [], this.choruses = 0});

  /// The parts of [parsed] that are left out with these settings: those
  /// outside the [sequence] unless [keepOutside], and with [chorusOnce] the
  /// choruses written out again (#955).
  factory HiddenParts.of(
    Song parsed, {
    required String? sequence,
    required bool keepOutside,
    required bool chorusOnce,
  }) {
    final selection = sequence == null
        ? SequenceSelection(parsed, const [])
        : filterBySequenceCached(parsed, sequence, keepOutside: keepOutside);
    final song = selection.song;
    return HiddenParts(
      outside: selection.hidden,
      choruses: chorusOnce
          ? song.elements.length -
                withoutRepeatedChorusesCached(song).elements.length
          : 0,
    );
  }

  /// Codes of the parts outside the sequence (`V3`, `B`).
  final List<String> outside;

  /// How many choruses written out again are left out.
  final int choruses;

  int get count => outside.length + choruses;
  bool get isEmpty => count == 0;
  bool get isNotEmpty => !isEmpty;

  /// The hidden parts by name, e.g. "V3, B, Chorus (repeated)".
  String names(AppLocalizations l10n) => [
    ...outside,
    if (choruses > 0) l10n.hiddenRepeatedChorus(choruses),
  ].join(', ');
}
