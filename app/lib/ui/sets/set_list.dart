import '../../data/set_dates.dart';

import 'package:chordpro/chordpro.dart' as cp;

import '../../data/database.dart';
import '../../data/set_repository.dart';
import '../pdf/song_pdf_export.dart' show SongPdfSource;
import '../widgets/dialogs.dart';
import '../widgets/key_picker.dart';
import 'set_item_label.dart';

/// One row of the printable set list (ADR-0013).
sealed class SetListRow {
  const SetListRow();
}

/// A song with its number in the set, key and tempo for this set and
/// sequence.
class SetListSong extends SetListRow {
  const SetListSong(
    this.number,
    this.title, {
    this.key,
    this.tempo,
    this.sequence,
  });

  final int number;
  final String title;
  final String? key;

  /// The tempo as it is printed, e.g. `120 BPM`; null without a tempo.
  final String? tempo;
  final String? sequence;
}

/// A marker (break, announcement, encore, …, ADR-0047): a divider with
/// its title.
class SetListMarker extends SetListRow {
  const SetListMarker(this.text, {this.icon});

  final String text;

  /// Key of the marker's icon in the catalogue.
  final String? icon;
}

/// The header and rows of a set list.
class SetList {
  const SetList(this.name, this.details, this.rows, {this.lineup});

  final String name;

  /// Date and venue, e.g. `21 Jun 2027 · Bern`; null if neither is set.
  final String? details;

  /// Who plays the set, e.g. `Lineup: Ann, Bob` (ADR-0061); null in the
  /// local library.
  final String? lineup;
  final List<SetListRow> rows;
}

/// Builds the set list: songs are numbered and get the key for this set
/// (band arrangement and set transposition, ADR-0025, ADR-0006), their
/// tempo (from the band or from the song, written by [formatTempo]) and their
/// sequence (set-specific, from the band or from the song). Every marker
/// is a divider with its text; a marker without a text of its own shows
/// [markerName] of its icon, the name in the current language (#289,
/// ADR-0047).
SetList buildSetList(
  SetlistEntry set,
  List<SetItemView> items, {
  Map<String, BandArrangement> arrangements = const {},
  required cp.ChordNotation notation,
  required String Function(DateTime date) formatDate,
  String Function(List<DateTime> dates)? formatDates,
  required String untitled,
  required String songMissing,
  required String Function(String? icon) markerName,
  required String Function(int tempo) formatTempo,
  String? lineup,
}) {
  final details = [
    // Every date of the set (ADR-0088).
    if (set.dates.isNotEmpty)
      formatDates?.call(set.dates) ?? set.dates.map(formatDate).join('; '),
    if (set.venue case final venue? when venue.trim().isNotEmpty) venue.trim(),
  ];
  final rows = <SetListRow>[];
  var number = 0;
  for (final view in items) {
    final item = view.item;
    if (item.type != SetItemType.song) {
      rows.add(
        SetListMarker(
          markerNote(item.icon, item.note) ?? markerName(item.icon),
          icon: item.icon,
        ),
      );
      continue;
    }
    number++;
    final song = view.song;
    if (song == null) {
      rows.add(SetListSong(number, songMissing));
      continue;
    }
    final band = arrangements[song.id];
    final transpose = (band?.transpose ?? 0) + item.transpose;
    final base = song.songKey == null ? null : cp.Key.tryParse(song.songKey!);
    final key = base != null
        ? base.transpose(transpose).format(notation)
        : (normalizeSemitones(transpose) == 0
              ? null
              : formatSemitones(transpose));
    rows.add(
      SetListSong(
        number,
        song.title.isEmpty ? untitled : song.title,
        key: key,
        tempo: switch (band?.tempo ?? song.tempo) {
          final tempo? => formatTempo(tempo),
          null => null,
        },
        sequence:
            item.sequence ??
            band?.sequence ??
            cp.findSequence(song.chordproSource),
      ),
    );
  }
  return SetList(
    set.name,
    details.isEmpty ? null : details.join(' · '),
    rows,
    lineup: lineup,
  );
}

/// The songs of a set for the song sheets after its set list (ADR-0074 §7):
/// each with its number in [buildSetList], the band's arrangement and the
/// set's transposition and sequence. Missing songs and songs with sheet
/// music only (no ChordPro text) are left out.
List<(int, SongPdfSource)> setListSongSources(
  List<SetItemView> items, {
  Map<String, BandArrangement> arrangements = const {},
}) {
  final sources = <(int, SongPdfSource)>[];
  var number = 0;
  for (final view in items) {
    final item = view.item;
    if (item.type != SetItemType.song) continue;
    number++;
    final song = view.song;
    if (song == null || song.chordproSource.trim().isEmpty) continue;
    sources.add((
      number,
      SongPdfSource(
        song,
        arrangement: arrangements[song.id],
        setTranspose: item.transpose,
        setSequence: item.sequence,
        inSet: true,
      ),
    ));
  }
  return sources;
}
