/// Song sequence (arrangement): setDING' custom directive `{x_sequence}`,
/// e.g. `{x_sequence: Intro, V1, C, V2, PreC, C x2, B, C, Outro}`.
library;

import 'repeated_chorus.dart';
import 'markup.dart';
import 'parser.dart' show sourceLineOf;
import 'part_anchor.dart';
import 'song.dart';

/// Kind of a part in a song sequence.
enum SequencePart {
  intro,
  verse,
  preChorus,
  chorus,
  postChorus,
  bridge,
  interlude,
  instrumental,
  solo,
  tag,
  turnaround,
  breakdown,
  outro,
  other,
}

/// One entry of a song sequence.
class SequenceItem {
  const SequenceItem({
    required this.code,
    required this.part,
    this.number,
    this.repeat,
  });

  /// As written, e.g. `V1`, `C x2`.
  final String code;
  final SequencePart part;

  /// Number of the part, e.g. 1 for `V1`.
  final int? number;

  /// Repetitions, e.g. 2 for `C x2` or `2x C`.
  final int? repeat;
}

/// Abbreviations (lower case) → part. Longer names are accepted too.
const _parts = {
  'i': SequencePart.intro,
  'in': SequencePart.intro,
  'intro': SequencePart.intro,
  'v': SequencePart.verse,
  'vs': SequencePart.verse,
  'verse': SequencePart.verse,
  'vers': SequencePart.verse,
  's': SequencePart.verse, // Strophe
  'str': SequencePart.verse,
  'strophe': SequencePart.verse,
  'pc': SequencePart.preChorus,
  'pre': SequencePart.preChorus,
  'prec': SequencePart.preChorus,
  'prechorus': SequencePart.preChorus,
  'pre-chorus': SequencePart.preChorus,
  'pr': SequencePart.preChorus, // Pre-Refrain
  'prerefrain': SequencePart.preChorus,
  'c': SequencePart.chorus,
  'ch': SequencePart.chorus,
  'chorus': SequencePart.chorus,
  'r': SequencePart.chorus, // Refrain
  'ref': SequencePart.chorus,
  'refrain': SequencePart.chorus,
  'poc': SequencePart.postChorus,
  'postc': SequencePart.postChorus,
  'postchorus': SequencePart.postChorus,
  'post-chorus': SequencePart.postChorus,
  'b': SequencePart.bridge,
  'br': SequencePart.bridge,
  'bridge': SequencePart.bridge,
  'int': SequencePart.interlude,
  'inter': SequencePart.interlude,
  'interlude': SequencePart.interlude,
  'zw': SequencePart.interlude, // Zwischenspiel
  'zwischenspiel': SequencePart.interlude,
  'inst': SequencePart.instrumental,
  'instr': SequencePart.instrumental,
  'instrumental': SequencePart.instrumental,
  'solo': SequencePart.solo,
  'sol': SequencePart.solo,
  't': SequencePart.tag,
  'tag': SequencePart.tag,
  'turn': SequencePart.turnaround,
  'turnaround': SequencePart.turnaround,
  'break': SequencePart.breakdown,
  'breakdown': SequencePart.breakdown,
  'o': SequencePart.outro,
  'out': SequencePart.outro,
  'outro': SequencePart.outro,
  'end': SequencePart.outro,
  'ending': SequencePart.outro,
  'schluss': SequencePart.outro,
};

final _item = RegExp(
  r'^(?:(\d+)\s*[x×]\s*)?([a-zA-Z][a-zA-Z-]*?)\s*(\d+)?\s*(?:[x×]\s*(\d+)|\((\d+)\s*[x×]\))?$',
);

/// Parses the value of `{x_sequence}`. Items are separated by commas (or
/// semicolons); unknown abbreviations are kept as [SequencePart.other].
List<SequenceItem> parseSequence(String value) => [
  for (final raw in value.split(RegExp(r'[,;]')))
    if (raw.trim().isNotEmpty) _parseItem(raw.trim()),
];

SequenceItem _parseItem(String code) {
  final m = _item.firstMatch(code);
  if (m == null) {
    return SequenceItem(code: code, part: SequencePart.other);
  }
  final name = m.group(2)!.toLowerCase();
  return SequenceItem(
    code: code,
    part: _parts[name] ?? SequencePart.other,
    number: int.tryParse(m.group(3) ?? ''),
    repeat: int.tryParse(m.group(1) ?? m.group(4) ?? m.group(5) ?? ''),
  );
}

final _directive = RegExp(
  r'^[ \t]*\{[ \t]*x_sequence[ \t]*:[ \t]*([^}\n]*)\}',
  multiLine: true,
);

/// The raw value of the first `{x_sequence}` in a ChordPro [source], without
/// parsing the whole song (e.g. for list views). Null when there is none.
String? findSequence(String source) {
  final value = _directive.firstMatch(source)?.group(1)?.trim();
  return value == null || value.isEmpty ? null : value;
}

/// The values of every `{x_sequence}` in [source] with their positions.
Iterable<(int, int, String)> sequenceValues(String source) sync* {
  for (final m in _directive.allMatches(source)) {
    final value = m.group(1)!;
    final start = m.start + m.group(0)!.length - 1 - value.length;
    yield (start, start + value.length, value);
  }
}

/// [sequence] with the numbers of its verses replaced by [newNumbers], as
/// written otherwise (#1985); no numbers keep the item. When several verses
/// had the number, each `V1` takes the next of them and the last one the
/// rest, so that no verse is left out.
String renumberSequenceVerses(
  String sequence,
  List<int> Function(int number) newNumbers,
) {
  final item = RegExp(r'[^,;]+');
  int? verse(String code) {
    final parsed = _parseItem(code.trim());
    return parsed.part == SequencePart.verse ? parsed.number : null;
  }

  final left = <int, int>{};
  for (final m in item.allMatches(sequence)) {
    final number = verse(m.group(0)!);
    if (number != null) left[number] = (left[number] ?? 0) + 1;
  }
  final used = <int, int>{};
  return sequence.replaceAllMapped(item, (m) {
    final code = m.group(0)!;
    final number = verse(code);
    if (number == null) return code;
    final all = newNumbers(number);
    if (all.isEmpty) return code;
    final i = used[number] = (used[number] ?? -1) + 1;
    final last = i + 1 == left[number];
    final numbers = i >= all.length
        ? [all.last]
        : all.sublist(i, last ? all.length : i + 1);
    // The number follows the name; a repetition (`2x V1`) stays.
    String write(int n) => code.replaceFirstMapped(
      RegExp(r'([a-zA-Z]\s*)\d+'),
      (m) => '${m.group(1)}$n',
    );
    return [
      write(numbers.first),
      for (final n in numbers.skip(1)) ' ${write(n).trim()}',
    ].join(',');
  });
}

/// Short code of each part, used for sequences built from a song's parts.
/// Only verse, chorus and bridge have a one-letter code; the other parts
/// get a short word, so `Intro`, `Inter` and `Inst` cannot be mixed up
/// (#1377). Older codes such as `I`, `PC` or `Int` are still read.
const sequenceAbbreviations = {
  SequencePart.intro: 'Intro',
  SequencePart.verse: 'V',
  SequencePart.preChorus: 'PreC',
  SequencePart.chorus: 'C',
  SequencePart.postChorus: 'PostC',
  SequencePart.bridge: 'B',
  SequencePart.interlude: 'Inter',
  SequencePart.instrumental: 'Inst',
  SequencePart.solo: 'Solo',
  SequencePart.tag: 'Tag',
  SequencePart.turnaround: 'Turn',
  SequencePart.breakdown: 'Break',
  SequencePart.outro: 'Outro',
};

/// Names of the outro that say "ending" (lower case). A part labelled so
/// gets the code `End` instead of `Outro`, so the band finds the part it
/// wrote in the song (#1907); it is still matched as the outro.
const _endingNames = {'end', 'ending', 'schluss'};

/// The parts that exist in [song] (its sections), in document order and
/// without duplicates, as sequence items with short codes (`V1`, `PreC`, `C`).
///
/// The part is detected from the section label (`Verse 2`, `Pre-Chorus`,
/// `Refrain`) or, without a label, from the section type. Unlabelled
/// sections of the same part are numbered when there are several.
/// Unknown labels are kept as written (e.g. `Coda`). A label with several
/// part names (`Intro / Instrumental`) gives one item for each (#1969).
List<SequenceItem> songParts(Song song) {
  final result = <String, SequenceItem>{};
  for (final part in _sectionParts(song).values) {
    for (final item in part.names) {
      result.putIfAbsent(item.code, () => item);
    }
  }
  return result.values.toList();
}

/// Whether [song] has a section labelled with several part names exactly as
/// [item] writes them out (`Intro / Instrumental`, see [songParts]).
bool hasWrittenOutPart(Song song, SequenceItem item) =>
    _sectionParts(song).values.any((part) => part.isWrittenOutAs(item));

/// A sequence suggested for a song without one (#1445): the parts of [song]
/// as they are played in document order, with the codes of [songParts]; a
/// chorus recall plays the chorus again, and the same part twice in a row
/// becomes a repetition (`C x2`), as the sequence editor writes it. Sections
/// that are no part are left out. Null when fewer than two parts remain, as
/// a single part is no sequence worth suggesting.
String? suggestSequence(Song song) {
  final entries = <({String code, int repeat})>[];
  for (final (:part, section: _) in playedParts(song, const [])) {
    if (entries.isNotEmpty && entries.last.code == part.code) {
      entries.last = (code: part.code, repeat: entries.last.repeat + 1);
    } else {
      entries.add((code: part.code, repeat: 1));
    }
  }
  if (entries.length < 2) return null;
  return entries
      .map((e) => e.repeat > 1 ? '${e.code} x${e.repeat}' : e.code)
      .join(', ');
}

/// The names a section goes by in a sequence.
class _SectionPart {
  const _SectionPart(this.names, this.label);

  /// One item for each part name in the label, never empty.
  final List<SequenceItem> names;

  /// The first line of the label as written.
  final String label;

  /// The name used where the section is played once, in document order.
  SequenceItem get first => names.first;

  /// All names, to tell the user which section is meant.
  String get codes => names.map((n) => n.code).join(' / ');

  /// Whether [item] of a sequence plays this section: by one of its names,
  /// or by the whole label with several names.
  bool matches(SequenceItem item) =>
      isWrittenOutAs(item) ||
      names.any(
        (name) => name.part == SequencePart.other
            ? item.part == SequencePart.other &&
                  _otherKey(item.code) == _otherKey(name.code)
            : item.part == name.part &&
                  (item.number == null ||
                      name.number == null ||
                      item.number == name.number),
      );

  bool isWrittenOutAs(SequenceItem item) =>
      item.part == SequencePart.other &&
      label.contains('/') &&
      _otherKey(item.code) == _otherKey(label);
}

final _nameSeparator = RegExp(r'[/\n]');

/// The part names in a section [label]: several when it names known parts
/// only, separated by `/` or a line break (`Intro / Instrumental`, #1969),
/// otherwise its first line. Names of the same part count once
/// (`Refrain / Chorus`), the numbered one first.
List<String> _labelNames(String label) {
  for (final text in [label, label.split('\n').first]) {
    final names = [
      for (final name in text.split(_nameSeparator))
        if (name.trim().isNotEmpty) name.trim(),
    ];
    final items = names.map(_parseItem).toList();
    if (names.length < 2 || items.any((i) => i.part == SequencePart.other)) {
      continue;
    }
    bool isRepeated(int i) {
      for (var j = 0; j < items.length; j++) {
        if (j == i || items[j].part != items[i].part) continue;
        if (items[j].number == items[i].number
            ? j < i
            : items[i].number == null) {
          return true;
        }
      }
      return false;
    }

    return [
      for (var i = 0; i < names.length; i++)
        if (!isRepeated(i)) names[i],
    ];
  }
  return [label.split('\n').first.trim()];
}

/// The part of each section of [song] that is one (see [songParts]).
Map<Section, _SectionPart> _sectionParts(Song song) {
  final found = <({Section section, String label, List<String> names})>[];
  for (final section in song.sections) {
    final label = section.label?.trim();
    final text = (label != null && label.isNotEmpty)
        ? label
        : switch (section.kind) {
            SectionKind.verse => 'Verse',
            SectionKind.chorus => 'Chorus',
            SectionKind.bridge => 'Bridge',
            SectionKind.custom => section.name ?? '',
            _ => '',
          };
    if (text.isEmpty) continue;
    found.add((
      section: section,
      label: text.split('\n').first.trim(),
      names: _labelNames(text),
    ));
  }
  // Number unlabelled repeats of a part: Verse, Verse → V1, V2.
  final unnumbered = <SequencePart, int>{};
  for (final f in found) {
    for (final item in f.names.map(_parseItem)) {
      if (item.part != SequencePart.other && item.number == null) {
        unnumbered[item.part] = (unnumbered[item.part] ?? 0) + 1;
      }
    }
  }
  final counters = <SequencePart, int>{};
  SequenceItem named(String text) {
    final item = _parseItem(text);
    final part = item.part;
    if (part == SequencePart.other) {
      return SequenceItem(code: text, part: part, number: item.number);
    }
    var number = item.number;
    if (number == null && unnumbered[part]! > 1) {
      number = counters[part] = (counters[part] ?? 0) + 1;
    }
    final ending =
        part == SequencePart.outro &&
        _endingNames.contains(_item.firstMatch(text)?.group(2)?.toLowerCase());
    final name = ending ? 'End' : sequenceAbbreviations[part];
    return SequenceItem(
      code: '$name${number ?? ''}',
      part: part,
      number: number,
    );
  }

  return {
    for (final f in found)
      f.section: _SectionPart(f.names.map(named).toList(), f.label),
  };
}

/// [song] reduced to the parts of a [sequence], see [filterBySequence].
class SequenceSelection {
  const SequenceSelection(
    this.song,
    this.hidden, {
    this.outside = const [],
    Set<int> outsideLines = const {},
  }) : _outsideLines = outsideLines;

  /// The song with only the sections of the sequence, or the whole song
  /// when the parts outside the sequence are kept (see [outside]).
  final Song song;

  /// Codes of the hidden parts (`V3`, `B`, `Coda`), in document order and
  /// without duplicates; empty when nothing is hidden.
  final List<String> hidden;

  /// Codes of the parts outside the sequence that were kept (`keepOutside`
  /// of [filterBySequence]), in document order and without duplicates.
  final List<String> outside;

  /// Source lines of the sections in [outside].
  final Set<int> _outsideLines;

  /// Whether [section] is a part outside the sequence that was kept. Also
  /// true for copies made from such a section (e.g. by
  /// [firstVerseChordsOnly]), as they keep its source line.
  bool isOutside(Section section) {
    final line = sourceLineOf(section);
    return line != null && _outsideLines.contains(line);
  }
}

/// Keeps only the sections of [song] whose part appears in [sequence]
/// (`V` matches every verse, `V2` only the second one). Sections that are
/// no part (no label, tab, grid) stay, and so do delegated environments; a
/// chorus recall stays when the sequence has a chorus. Order and
/// repetitions of the sequence are not applied: the song stays in
/// document order.
///
/// With [keepOutside], nothing is left out: the song is returned whole and
/// the parts outside the sequence are listed in [SequenceSelection.outside]
/// instead, e.g. to show them dimmed.
///
/// When the sequence is empty or matches none of the song's parts (e.g.
/// unknown codes), the song is returned unchanged.
SequenceSelection filterBySequence(
  Song song,
  List<SequenceItem> sequence, {
  bool keepOutside = false,
}) {
  final parts = _sectionParts(song);
  if (sequence.isEmpty || parts.isEmpty) {
    return SequenceSelection(song, const []);
  }
  bool inSequence(_SectionPart part) => sequence.any(part.matches);
  if (!parts.values.any(inSequence)) return SequenceSelection(song, const []);
  final hasChorus = sequence.any((i) => i.part == SequencePart.chorus);
  final hidden = <String>{};
  final elements = <SongElement>[];
  if (keepOutside) {
    final outsideLines = <int>{};
    for (final MapEntry(key: section, value: part) in parts.entries) {
      if (inSequence(part)) continue;
      hidden.add(part.codes);
      final line = sourceLineOf(section);
      if (line != null) outsideLines.add(line);
    }
    if (hidden.isEmpty) return SequenceSelection(song, const []);
    return SequenceSelection(
      song,
      const [],
      outside: hidden.toList(),
      outsideLines: outsideLines,
    );
  }
  for (final element in song.elements) {
    final part = element is Section ? parts[element] : null;
    if (part != null && !inSequence(part)) {
      hidden.add(part.codes);
    } else if (element is ChorusRecall && !hasChorus) {
      hidden.add(sequenceAbbreviations[SequencePart.chorus]!);
    } else {
      elements.add(element);
    }
  }
  if (hidden.isEmpty) return SequenceSelection(song, const []);
  return SequenceSelection(
    Song(
      meta: song.meta,
      elements: elements,
      definitions: song.definitions,
      columns: song.columns,
      diagrams: song.diagrams,
      leadingTranspose: song.leadingTranspose,
    ),
    hidden.toList(),
  );
}

/// Name and number of an unknown part, without repetitions: `Coda x2` →
/// `coda`.
String _otherKey(String code) {
  final m = _item.firstMatch(code.trim());
  if (m == null) return code.trim().toLowerCase();
  return '${m.group(2)!.toLowerCase()}${m.group(3) ?? ''}';
}

/// One block of the song map of the drummer mode (ADR-0026): a part as it
/// is played, with a cue from the lyrics and the notes of its section.
class SongMapEntry {
  const SongMapEntry({
    required this.part,
    required this.anchor,
    this.cue,
    this.notes = const [],
  });

  /// The part (code, kind, number and repetitions).
  final SequenceItem part;

  /// The place personal notes on this block hang on (ADR-0091).
  final PartAnchor anchor;

  /// The first line of lyrics of the part, without chords and markup.
  final String? cue;

  /// The comments of the part's section, e.g. drum notes
  /// (`{comment-drums: …}` with the instrument drums).
  final List<String> notes;
}

/// The song as the drummer plays it (ADR-0026): the parts of [sequence] in
/// its order with its repetitions, each with a cue and the comments of its
/// section. A part without a number takes the next section of its kind
/// (`V, C, V, C` → first verse, chorus, second verse, chorus). Without a
/// sequence, or when it matches none of the song's parts, the parts of the
/// song in document order (a chorus recall repeats the chorus).
List<SongMapEntry> songMap(Song song, List<SequenceItem> sequence) {
  final sections = _sectionParts(song);
  final played = <(SequencePart, String, int?), int>{};
  return [
    for (final (:part, :section) in playedParts(song, sequence))
      SongMapEntry(
        part: part,
        anchor: _anchor(part, sections[section], played),
        cue: section == null ? null : _cue(section),
        notes: section == null ? const [] : _notes(section),
      ),
  ];
}

/// The place of [item], which plays [section], with the times each part was
/// [played] so far. The number is that of the section, so `V` and `V1` are
/// the same place; a repetition (`C x2`) counts as one time.
PartAnchor _anchor(
  SequenceItem item,
  _SectionPart? section,
  Map<(SequencePart, String, int?), int> played,
) {
  final other = item.part == SequencePart.other;
  // `|` separates the fields of a stored place.
  final name = other ? _otherKey(item.code).replaceAll('|', ' ') : '';
  var number = other ? null : item.number;
  for (final n in section?.names ?? const <SequenceItem>[]) {
    if (!other && n.part == item.part) number = n.number;
  }
  final place = (item.part, name, number);
  final time = played[place] = (played[place] ?? 0) + 1;
  return PartAnchor(item.part, name: name, number: number, time: time);
}

/// The parts of [song] in the order the band plays them, each with its
/// section (null when a sequence item matches no section): the parts of
/// [sequence] in its order (repetitions are kept on the item, not
/// expanded), where a part without a number takes the next section of its
/// kind (`V, C, V, C` → first verse, chorus, second verse, chorus).
/// Without a sequence, or when it matches none of the song's parts, the
/// parts of the song in document order, a chorus recall repeating the
/// chorus. Sections that are no part (no label, tab, grid) are left out;
/// used by the song map (ADR-0026) and the lyrics projection (ADR-0068).
List<({SequenceItem part, Section? section})> playedParts(
  Song song,
  List<SequenceItem> sequence,
) {
  final bySequence = sequenceParts(song, sequence);
  if (bySequence != null) return bySequence;
  final parts = _sectionParts(song);
  final result = <({SequenceItem part, Section? section})>[];
  Section? lastChorus;
  for (final element in song.elements) {
    if (element is Section) {
      final part = parts[element];
      if (part == null) continue;
      if (element.kind == SectionKind.chorus) lastChorus = element;
      result.add((part: part.first, section: element));
    } else if (element is ChorusRecall) {
      final chorus = element.chorus ?? lastChorus;
      final part = chorus == null ? null : parts[chorus];
      result.add((
        part:
            part?.first ??
            SequenceItem(
              code: sequenceAbbreviations[SequencePart.chorus]!,
              part: SequencePart.chorus,
            ),
        section: chorus,
      ));
    }
  }
  return result;
}

/// The parts of [sequence] in its order, each with the section of [song]
/// it plays (see [playedParts]); null when the sequence is empty or matches
/// none of the song's parts.
List<({SequenceItem part, Section? section})>? sequenceParts(
  Song song,
  List<SequenceItem> sequence,
) {
  final parts = _sectionParts(song);
  final sections = parts.keys.toList();
  if (sequence.isNotEmpty && parts.values.any((p) => sequence.any(p.matches))) {
    final used = <SequencePart, int>{};
    return [
      for (final item in sequence)
        () {
          final candidates = [
            for (final s in sections)
              if (parts[s]!.matches(item)) s,
          ];
          Section? section;
          if (candidates.isNotEmpty) {
            if (item.number != null || candidates.length == 1) {
              section = candidates.first;
            } else {
              final n = used[item.part] ?? 0;
              section = candidates[n % candidates.length];
              used[item.part] = n + 1;
            }
          }
          return (part: item, section: section);
        }(),
    ];
  }
  return null;
}

String? _cue(Section section) {
  for (final line in section.lines) {
    if (line is LyricLine) {
      final text = line.plainText.trim();
      if (text.isNotEmpty) return text;
    }
  }
  return null;
}

List<String> _notes(Section section) => [
  for (final line in section.lines)
    if (line is CommentLine && stripMarkup(line.text).trim().isNotEmpty)
      stripMarkup(line.text).trim(),
];

/// The order of the parts of [song] as sequence codes (`I, V1, C, V2, C`),
/// for a song without `{x_sequence}` printed with every part once
/// (ADR-0074 §11): the parts in document order, a chorus recall repeating
/// the chorus (see [playedParts]). The codes are those of the printed song
/// (see [withoutRepeatedSections]), and a section left out as a repeat is
/// named like the one it repeats: a chorus written out twice is `C`, not
/// `C1` and `C2`. Null when the song has no parts.
String? printedSequence(Song song) {
  final parts = playedParts(song, const []);
  if (parts.isEmpty) return null;
  final repeats = repeatedSections(song);
  final codes = _sectionParts(withoutRepeatedSections(song));
  return [
    for (final p in parts)
      switch (p.section) {
        final s? => codes[repeats[s] ?? s]?.first.code ?? p.part.code,
        null => p.part.code,
      },
  ].join(', ');
}
