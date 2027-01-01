import 'package:chordpro/chordpro.dart';
import 'package:flutter/foundation.dart' show immutable, mapEquals;

/// The personal notes of one person on the parts of a song (ADR-0091), by
/// the place they hang on ([PartAnchor.key]). Shown in the song map of the
/// drummer view.
@immutable
class PartNotes {
  const PartNotes([this._texts = const {}]);

  /// Longest text of one note, in characters.
  static const maxLength = 200;

  /// Most notes of one song, so they fit into the adjustment on the server.
  static const maxNotes = 100;

  /// Starts the key of a note in the server's adjustment.
  static const _prefix = 'part_note:';

  final Map<String, String> _texts;

  bool get isEmpty => _texts.isEmpty;

  /// Whether there is no room for a note on another place.
  bool get isFull => _texts.length >= maxNotes;

  String? operator [](PartAnchor anchor) => _texts[anchor.key];

  /// With [text] as the note on [anchor]; an empty one removes it. Null
  /// when no note is left, as stored.
  PartNotes? put(PartAnchor anchor, String text) {
    final trimmed = text.trim();
    final texts = {..._texts}..remove(anchor.key);
    if (trimmed.isNotEmpty) texts[anchor.key] = trimmed;
    return _orNull(texts);
  }

  /// The note on [to] when the one on [from] is saved there as [text]: below
  /// the one that is already there, if it is another.
  String joined({
    required PartAnchor from,
    required PartAnchor to,
    required String text,
  }) => [if (from != to) ?this[to], text.trim()].join('\n');

  /// With the note on [from] (if there is one) changed to [text] and put on
  /// [to], see [joined]; an empty text deletes it.
  PartNotes? move({
    required PartAnchor from,
    required PartAnchor to,
    required String text,
  }) {
    final rest = put(from, '');
    if (text.trim().isEmpty) return rest;
    return (rest ?? const PartNotes()).put(
      to,
      joined(from: from, to: to, text: text),
    );
  }

  /// The notes whose place is not in the song map [entries], in a fixed
  /// order: the part is gone, or played fewer times.
  List<(PartAnchor, String)> without(List<SongMapEntry> entries) {
    final places = {
      for (final e in entries) ...[e.anchor, e.anchor.every],
    };
    return [
      for (final key in _texts.keys.toList()..sort())
        if (PartAnchor.parse(key) case final anchor?
            when !places.contains(anchor))
          (anchor, _texts[key]!),
    ];
  }

  Map<String, String> toJson() => _texts;

  /// Reads [toJson]; null when there is no note in it.
  static PartNotes? fromJson(Object? json) =>
      json is Map ? _read(json, '') : null;

  /// The fields of the server's adjustment: a key for each note.
  Map<String, String> toData() => {
    for (final MapEntry(:key, :value) in _texts.entries) '$_prefix$key': value,
  };

  /// Reads the notes among the fields [data] of the server's adjustment.
  static PartNotes? fromData(Map<String, dynamic> data) => _read(data, _prefix);

  static PartNotes? _read(Map<dynamic, dynamic> json, String prefix) =>
      _orNull({
        for (final MapEntry(:key, :value) in json.entries)
          if (key is String &&
              key.startsWith(prefix) &&
              value is String &&
              value.trim().isNotEmpty)
            key.substring(prefix.length): value,
      });

  static PartNotes? _orNull(Map<String, String> texts) =>
      texts.isEmpty ? null : PartNotes(Map.unmodifiable(texts));

  @override
  bool operator ==(Object other) =>
      other is PartNotes && mapEquals(other._texts, _texts);

  @override
  int get hashCode => Object.hashAllUnordered([
    for (final MapEntry(:key, :value) in _texts.entries)
      Object.hash(key, value),
  ]);
}
