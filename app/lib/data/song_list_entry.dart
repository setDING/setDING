import 'package:chordpro/chordpro.dart' as cp;
import 'package:flutter/foundation.dart' show immutable;

import 'database.dart';
import 'song_repository.dart';
import 'text.dart';

/// Tags of a song as stored in the database.
List<String> songTags(SongEntry song) => _tags(song.tags);

List<String> _tags(String? column) => [
  for (final t in (column ?? '').split('\n'))
    if (t.isNotEmpty) t,
];

/// Order of the song list.
enum SongSort {
  /// By `{sorttitle}` or title.
  title,

  /// By `{sortartist}` or artist, songs without one last; then by title.
  artist,

  /// By key (C to B, major before minor), songs without one last; then by
  /// title.
  key,

  /// By the key the current band plays the song in (ADR-0025, #1965), else
  /// as [key]; the song list sorts by the band's arrangements, the database
  /// by title.
  bandKey,

  /// Last edited first.
  recent,

  /// Last played by the current band first, never played last (ADR-0046);
  /// the song list sorts by the band's plays, the database by title.
  lastPlayed,
}

/// A song as lists show it (see [SongRepository.watchSongList]).
@immutable
class SongListEntry {
  const SongListEntry({
    required this.id,
    required this.title,
    this.artist,
    this.subtitle,
    this.songKey,
    this.tempo,
    this.sequence,
    this.tags,
    this.sortTitle,
    this.sortArtist,
    this.hasChords = true,
    this.problems = 0,
    this.conversions = 0,
    this.createdBy,
    this.updatedBy,
    this.language,
    this.languageByHand = false,
    this.workId,
    this.versionLabel,
    this.reviewState,
  });

  final String id;
  final String title;
  final String? artist;

  /// `{subtitle}`, e.g. the recording the song follows.
  final String? subtitle;
  final String? songKey;

  /// `{tempo}` in BPM.
  final int? tempo;

  /// Raw `{x_sequence}` value of the song.
  final String? sequence;

  /// As stored in the database (see `Songs.tags`).
  final String? tags;

  /// `{sorttitle}` / `{sortartist}`.
  final String? sortTitle;
  final String? sortArtist;

  /// The song has ChordPro text; false for songs with sheet music (PDF)
  /// only.
  final bool hasChords;

  /// Number of ChordPro problems (`validateChordPro`, #314).
  final int problems;

  /// Number of places the editor offers to convert
  /// (`countChordProConversions`, #798).
  final int conversions;

  /// Creator and last editor, for the edit permission of band leaders
  /// (ADR-0023).
  final String? createdBy;
  final String? updatedBy;

  /// Language of the song (ADR-0053): set by hand ([languageByHand]) or
  /// detected from the lyrics; null if neither.
  final String? language;
  final bool languageByHand;

  /// Group of the song's versions (ADR-0053, ADR-0077), or null.
  final String? workId;

  /// Name of this version of the work (ADR-0077), or null.
  final String? versionLabel;

  /// Review status (ADR-0060): `to_review` while the song waits for a
  /// check, null when approved.
  final String? reviewState;

  /// The song waits for a check (ADR-0060).
  bool get toReview => reviewState != null;

  List<String> get tagList => _tags(tags);

  @override
  bool operator ==(Object other) =>
      other is SongListEntry &&
      other.id == id &&
      other.title == title &&
      other.artist == artist &&
      other.subtitle == subtitle &&
      other.songKey == songKey &&
      other.tempo == tempo &&
      other.sequence == sequence &&
      other.tags == tags &&
      other.sortTitle == sortTitle &&
      other.sortArtist == sortArtist &&
      other.hasChords == hasChords &&
      other.problems == problems &&
      other.conversions == conversions &&
      other.createdBy == createdBy &&
      other.updatedBy == updatedBy &&
      other.language == language &&
      other.languageByHand == languageByHand &&
      other.workId == workId &&
      other.versionLabel == versionLabel &&
      other.reviewState == reviewState;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    artist,
    subtitle,
    songKey,
    tempo,
    sequence,
    tags,
    sortTitle,
    sortArtist,
    hasChords,
    problems,
    conversions,
    createdBy,
    updatedBy,
    language,
    languageByHand,
    workId,
    versionLabel,
    reviewState,
  );
}

/// The versions of a work in a library (ADR-0077): how many songs share
/// the group, and whether they are in more than one language.
typedef WorkVersions = ({int count, bool languages});

/// Position of a song's key in the list sorted by key: C to B, major before
/// minor; songs without a (readable) key last.
int songKeyRank(String? key) =>
    _keyRank(key == null ? null : cp.Key.tryParse(key));

int _keyRank(cp.Key? key) =>
    key == null ? 24 : key.tonic.pitch * 2 + (key.minor ? 1 : 0);

/// The key a band plays [song] in (ADR-0025): the song's key transposed by
/// the band's [arrangement], the song's own without one; null for a song
/// without a (readable) key.
cp.Key? bandSongKey(SongListEntry song, BandArrangement? arrangement) {
  final key = song.songKey == null ? null : cp.Key.tryParse(song.songKey!);
  final transpose = arrangement?.transpose ?? 0;
  return transpose == 0 ? key : key?.transpose(transpose);
}

/// Sorting of the song list in Dart.
extension SongListSorting on List<SongListEntry> {
  /// Sorted for [sort] without regard to case and accents (SQLite's NOCASE
  /// only folds ASCII); [SongSort.recent] keeps the database order.
  List<SongListEntry> sortedFor(SongSort sort) {
    if (sort == SongSort.recent) return this;
    final keys = [
      for (final s in this)
        (
          rank: switch (sort) {
            SongSort.key => songKeyRank(s.songKey),
            SongSort.artist => s.artist == null ? 1 : 0,
            _ => 0,
          },
          artist: sort == SongSort.artist
              ? foldForSort(s.sortArtist ?? s.artist ?? '')
              : '',
          title: foldForSort(s.sortTitle ?? s.title),
        ),
    ];
    final order = [for (var i = 0; i < length; i++) i]
      ..sort((a, b) {
        final x = keys[a], y = keys[b];
        var c = x.rank.compareTo(y.rank);
        if (c == 0) c = x.artist.compareTo(y.artist);
        if (c == 0) c = x.title.compareTo(y.title);
        return c != 0 ? c : a.compareTo(b);
      });
    return [for (final i in order) this[i]];
  }

  /// Sorted by the key the band plays each song in, by its [arrangements]
  /// ([SongSort.bandKey]); songs in the same key keep their order.
  List<SongListEntry> sortedByBandKey(
    Map<String, BandArrangement> arrangements,
  ) {
    final ranks = [
      for (final s in this) _keyRank(bandSongKey(s, arrangements[s.id])),
    ];
    final order = [for (var i = 0; i < length; i++) i]
      ..sort((a, b) {
        final c = ranks[a].compareTo(ranks[b]);
        return c != 0 ? c : a.compareTo(b);
      });
    return [for (final i in order) this[i]];
  }
}
