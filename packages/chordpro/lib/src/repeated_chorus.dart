import 'section_heading.dart';
import 'sequence.dart';
import 'song.dart';

/// [song] without the choruses that repeat an earlier one word for word
/// (#955, a personal adjustment, ADR-0006): sources such as SongSelect write
/// the chorus out every time it is sung, which musicians who know the song
/// do not need to read twice.
///
/// Choruses are the sections with the chorus role (ADR-0033):
/// `{start_of_chorus}` or a heading such as `{comment: Chorus}`. A chorus
/// is left out when an earlier chorus has the same lines (lyrics, chords and
/// everything else, leading and trailing empty lines aside), wherever it
/// is in the song; its label does not matter. `{chorus}` recalls are not
/// sections and stay (they follow the *repeated chorus* setting). Applied
/// after the sequence, so a chorus the sequence leaves out does not hide a
/// later one. Returns [song] itself when nothing is left out.
Song withoutRepeatedChoruses(Song song) =>
    _without(song, _repeats(song, (s) => s.role == SectionRole.chorus));

/// [song] with every part printed once (ADR-0074 §11, PDF exports): a
/// section of any role (verse, chorus, pre-chorus, bridge, tab, …) is left
/// out when an earlier section of the same role has the same lines, by the
/// rules of [withoutRepeatedChoruses]. Lines outside any section are never
/// left out. Returns [song] itself when nothing is left out; the order of
/// the parts stays visible through [printedSequence].
Song withoutRepeatedSections(Song song) =>
    _without(song, _repeats(song, (s) => s.kind != SectionKind.none));

/// The order of the parts of [song] as sequence codes (`I, V1, C, V2, C`),
/// for a song without `{x_sequence}` printed with every part once
/// (ADR-0074 §11): the parts in document order, a chorus recall repeating
/// the chorus (see [playedParts]), and a section that repeats an earlier
/// one (see [withoutRepeatedSections]) named like that earlier one. Null
/// when the song has no parts.
String? printedSequence(Song song) {
  final repeats = _repeats(song, (s) => s.kind != SectionKind.none);
  final parts = playedParts(song, const []);
  if (parts.isEmpty) return null;
  final codes = {
    for (final p in parts)
      if (p.section != null) p.section!: p.part.code,
  };
  return [
    for (final p in parts)
      switch (repeats[p.section]) {
        final Section first? => codes[first] ?? p.part.code,
        null => p.part.code,
      },
  ].join(', ');
}

/// Each section of [song] for which [counts] that repeats an earlier one of
/// the same role word for word, mapped to the first one.
Map<Section, Section> _repeats(Song song, bool Function(Section) counts) {
  final first = <(SectionRole, String), Section>{};
  final repeats = <Section, Section>{};
  for (final e in song.elements) {
    if (e is Section && counts(e)) {
      final key = _contentKey(e);
      if (key.isEmpty) continue;
      final original = first.putIfAbsent((e.role, key), () => e);
      if (!identical(original, e)) repeats[e] = original;
    }
  }
  return repeats;
}

/// [song] without the sections in [repeats].
Song _without(Song song, Map<Section, Section> repeats) {
  if (repeats.isEmpty) return song;
  return Song(
    meta: song.meta,
    elements: [
      for (final e in song.elements)
        if (!repeats.containsKey(e)) e,
    ],
    definitions: song.definitions,
    columns: song.columns,
    diagrams: song.diagrams,
    leadingTranspose: song.leadingTranspose,
  );
}

/// The lines of [section] as one string, empty for a section without
/// content.
String _contentKey(Section section) {
  final lines = [for (final l in section.lines) _lineKey(l)];
  while (lines.isNotEmpty && lines.first == _empty) {
    lines.removeAt(0);
  }
  while (lines.isNotEmpty && lines.last == _empty) {
    lines.removeLast();
  }
  return lines.join('\n');
}

const _empty = 'E';

String _lineKey(Line line) => switch (line) {
  LyricLine(:final segments)
      when segments.every((s) => s.chord == null && s.text.trim().isEmpty) =>
    _empty,
  LyricLine(:final segments) =>
    'L${[for (final s in segments) '${s.chord?.raw ?? ''}\u0000${s.text}'].join('\u0001').trimRight()}',
  StackedLine() => 'S${identityHashCode(line)}',
  CommentLine(:final text, :final style) => 'C${style.name}\u0000$text',
  RawLine(:final text) => 'R${text.trimRight()}',
  GridLine() => 'G${identityHashCode(line)}',
  EmptyLine() => _empty,
  ImageLine(:final attributes) =>
    'I${(attributes.entries.map((a) => '${a.key}=${a.value}').toList()..sort()).join(',')}',
  ChordDiagramLine() => 'D${identityHashCode(line)}',
  BreakLine(:final kind) => 'B${kind.name}',
  FormatLine(:final target, :final property, :final value) =>
    'F${target.name}${property.name}$value',
};
