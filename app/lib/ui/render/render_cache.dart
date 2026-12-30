import 'dart:math' as math;

import 'package:chordpro/chordpro.dart';

import '../../data/database.dart' show VerseChords;

/// A small least-recently-used cache for results that are expensive to
/// compute while rendering (parsing, fitting a song to the screen).
class LruCache<K, V extends Object> {
  LruCache(int capacity) : _capacity = capacity;

  /// Most entries kept; lowering it drops the least recently used ones.
  int get capacity => _capacity;
  int _capacity;
  set capacity(int value) {
    _capacity = value;
    while (_entries.length > value) {
      _entries.remove(_entries.keys.first);
    }
  }

  final _entries = <K, V>{};

  /// The cached value of [key], or the result of [create], which is cached.
  V get(K key, V Function() create) {
    final value = _entries.remove(key) ?? create();
    _entries[key] = value;
    if (_entries.length > capacity) _entries.remove(_entries.keys.first);
    return value;
  }

  /// The cached value of [key] (now the most recently used), or null; does
  /// not create it.
  V? lookup(K key) {
    final value = _entries.remove(key);
    if (value != null) _entries[key] = value;
    return value;
  }

  void clear() => _entries.clear();
}

/// Entries of the caches of parsed songs outside of live mode.
const _defaultParsed = 32;

final _parsed = LruCache<(String, String?, String?), Song>(_defaultParsed);

/// Makes room for the [songs] of a set in live mode (null: as before): a
/// song parsed again is another instance, which the caches keyed by it
/// (the fit of a song) would not find. Each song is parsed twice, with the
/// person's selectors for the page and without them for the beat.
void reserveParsedSongs(int? songs) {
  final capacity = math.max(_defaultParsed, 2 * (songs ?? 0) + 8);
  _parsed.capacity = capacity;
  _selected.capacity = capacity;
  for (final cache in [_firstVerse, _stacked, _stackedChoruses, _chorusOnce]) {
    cache.capacity = capacity;
  }
}

/// [parseChordPro] with a cache: the same source and selectors give the same
/// [Song] instance, so rebuilds do not parse again and later caches can use
/// the instance as a key.
Song parseChordProCached(
  String source, {
  SelectorContext selectors = const SelectorContext(),
}) => _parsed.get((
  source,
  selectors.instrument,
  selectors.user,
), () => parseChordPro(source, selectors: selectors));

final _selected = LruCache<(Song, String, bool), SequenceSelection>(
  _defaultParsed,
);

/// [filterBySequence] with a cache keyed by the [song] instance (see
/// [parseChordProCached]), the raw [sequence] and [keepOutside].
SequenceSelection filterBySequenceCached(
  Song song,
  String sequence, {
  bool keepOutside = false,
}) => _selected.get(
  (song, sequence, keepOutside),
  () =>
      filterBySequence(song, parseSequence(sequence), keepOutside: keepOutside),
);

final _firstVerse = LruCache<Song, Song>(_defaultParsed);
final _stacked = LruCache<Song, Song>(_defaultParsed);
final _stackedChoruses = LruCache<Song, Song>(_defaultParsed);

/// [firstVerseChordsOnly] with a cache keyed by the [song] instance (see
/// [parseChordProCached]), so the result is the same instance, too.
Song firstVerseChordsOnlyCached(Song song) =>
    _firstVerse.get(song, () => firstVerseChordsOnly(song));

/// [stackVerses] with a cache keyed by the [song] instance.
Song stackVersesCached(Song song) =>
    _stacked.get(song, () => stackVerses(song));

/// [stackChoruses] with a cache keyed by the [song] instance.
Song stackChorusesCached(Song song) =>
    _stackedChoruses.get(song, () => stackChoruses(song));

/// [song] as a person's adjustments show its verses' chords (#518, #521)
/// and its choruses ([stackedChoruses], #953).
Song songWithVerseChords(
  Song song,
  VerseChords mode, {
  bool stackedChoruses = false,
}) {
  final base = stackedChoruses ? stackChorusesCached(song) : song;
  return switch (mode) {
    VerseChords.all => base,
    VerseChords.first => firstVerseChordsOnlyCached(base),
    VerseChords.stacked => stackVersesCached(base),
  };
}

final _chorusOnce = LruCache<Song, Song>(_defaultParsed);

/// [withoutRepeatedChoruses] with a cache keyed by the [song] instance.
Song withoutRepeatedChorusesCached(Song song) =>
    _chorusOnce.get(song, () => withoutRepeatedChoruses(song));

/// [song] as a person shows it: without choruses written out again when
/// [repeatedChorusOnce] (#955), then with its choruses and verses as
/// [songWithVerseChords] shows them.
Song songForDisplay(
  Song song,
  VerseChords mode, {
  bool stackedChoruses = false,
  required bool repeatedChorusOnce,
}) => songWithVerseChords(
  repeatedChorusOnce ? withoutRepeatedChorusesCached(song) : song,
  mode,
  stackedChoruses: stackedChoruses,
);
