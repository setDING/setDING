import 'package:chordpro/chordpro.dart' as cp;
import 'package:flutter/foundation.dart' show compute;

import 'language_detection.dart';
import 'text.dart';

/// Metadata extracted from a ChordPro source (ADR-0003).
class SongMeta {
  const SongMeta({
    this.title,
    this.artist,
    this.subtitle,
    this.key,
    this.tempo,
    this.sortTitle,
    this.sortArtist,
    this.tags = const [],
    this.searchText,
    this.sequence,
    this.problems = 0,
    this.conversions = 0,
    this.language,
  });

  factory SongMeta.fromSource(String source) {
    final song = cp.parseChordPro(source);
    final searchText = blankToNull(
      [
        for (final section in song.sections)
          for (final line in section.lines)
            if (line is cp.LyricLine)
              line.plainText
            else if (line is cp.CommentLine)
              cp.stripMarkup(line.text),
      ].join('\n'),
    );
    return SongMeta(
      problems: cp.validateChordPro(source).length,
      conversions: cp.countChordProConversions(source),
      title: blankToNull(song.title),
      artist: blankToNull(song.artist),
      subtitle: blankToNull(song.subtitle),
      key: blankToNull(song.keyName),
      tempo: song.tempo,
      sortTitle: blankToNull(song.sortTitle),
      sortArtist: blankToNull(song.sortArtist),
      sequence: cp.findSequence(source),
      tags: [
        for (final t in song.tags)
          if (t.trim().isNotEmpty) t.trim(),
      ],
      searchText: searchText,
      language: detectLanguage(searchText),
    );
  }

  final String? title;
  final String? artist;

  /// `{subtitle}` (song list and search).
  final String? subtitle;
  final String? key;
  final int? tempo;
  final String? sortTitle;
  final String? sortArtist;

  final List<String> tags;

  /// Lyrics and comments without chords and markup (full-text search).
  final String? searchText;

  /// Raw `{x_sequence}` value (song list).
  final String? sequence;

  /// Number of ChordPro problems (`validateChordPro`, #314).
  final int problems;

  /// Number of places the editor offers to convert
  /// (`countChordProConversions`, #798).
  final int conversions;

  /// Language detected from the lyrics (ADR-0053, `detectLanguage`), or
  /// null when it is unclear.
  final String? language;

  /// Tags as stored in the database (see `Songs.tags`).
  String? get tagsColumn => tags.isEmpty ? null : '\n${tags.join('\n')}\n';
}

/// Metadata of ChordPro [sources]; larger batches (e.g. the first sync of a
/// library) are parsed outside the UI isolate.
Future<List<SongMeta>> songMetas(List<String> sources) => sources.length < 20
    ? Future.value(_metas(sources))
    : compute(_metas, sources);

List<SongMeta> _metas(List<String> sources) => [
  for (final s in sources) SongMeta.fromSource(s),
];

/// The FTS5 query for a search text: every word must occur as the start of
/// a word, in any order; with [titleOnly] in the title or the
/// subtitle (#1930, #2202). Null when the text has no letters or digits.
String? songSearchMatch(String query, {bool titleOnly = false}) {
  final words = [
    for (final w in query.trim().split(RegExp(r'\s+')))
      if (RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(w)) w,
  ];
  if (words.isEmpty) return null;
  final column = titleOnly ? '{title subtitle} : ' : '';
  return words.map((w) => '$column"${w.replaceAll('"', '""')}"*').join(' ');
}

/// Start and end of a search hit in the texts of [SearchHit].
const hitStart = '\u0002', hitEnd = '\u0003';

/// Where a search matched a song: title, subtitle and artist with the hits
/// marked ([hitStart] … [hitEnd]), and a snippet of the lyrics around a hit (null
/// when the lyrics did not match).
typedef SearchHit = ({
  String title,
  String? subtitle,
  String? artist,
  String? lyrics,
});
