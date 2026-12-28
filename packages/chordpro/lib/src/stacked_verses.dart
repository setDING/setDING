import 'parser.dart' show copySourceLine;
import 'section_heading.dart';
import 'song.dart';
import 'sounding.dart';

/// [song] with verses that share their chords stacked line by line (#521,
/// a personal adjustment, ADR-0006), the way hymnals print them: each line
/// of chords once, below it the matching line of every verse.
///
/// Verses are the sections with the verse role (ADR-0033). Consecutive
/// verses form a group with the first one, which has chords, when their
/// lines match line by line: empty lines with empty lines, lines of chords
/// only with the same chords, and lyric lines whose chords are the same or
/// differ only by extra chords (#1913: the chords of one are in the same
/// order in the other, at least half of them). The chord line of a stacked
/// line holds every chord; a verse without one of them leaves its cell
/// empty, and the chord is marked with the verses that have it
/// ([StackedLine.only]). One verse may have more lines than the others at
/// its end (#1913); those lines are stacked with the verses that have
/// them. A verse without any chords joins when its lines match the lyric
/// lines of the group, up to its last line. Other sections in between stay
/// where they are. The group is shown in place of its first verse as one
/// section of [StackedLine]s; the later verses of the group are left out.
/// A verse with the same text as an earlier one of its group adds no row
/// (#953). Lines of chords only stay single lines. Verses with other
/// content (comments, tabs, images …) are never stacked. Chords are the
/// same when they sound the same: a verse after a modulation
/// (`{transpose: +2}`) starts a new group (#1980).
///
/// The rows keep their verses' lines with their source lines, so freehand
/// annotations stay anchored to them (ADR-0032). Returns [song] itself when no verses can be stacked.
Song stackVerses(Song song) => stackSections(song, SectionRole.verse);

/// [song] with its choruses stacked like the verses of [stackVerses]
/// (#953): choruses whose lyrics change, e.g. a last chorus with other
/// words. Repeats with the same text (and `{chorus}` recalls) add no row,
/// so a song whose choruses are all the same stays as it is.
Song stackChoruses(Song song) => stackSections(song, SectionRole.chorus);

/// [song] with the sections of [role] stacked as [stackVerses] describes
/// for verses.
Song stackSections(Song song, SectionRole role) {
  final verses = <Section>[];
  for (final s in song.sections) {
    if (s.role == role && !verses.any((v) => identical(v, s))) {
      verses.add(s);
    }
  }
  if (verses.length < 2) return song;

  // Groups of consecutive sections.
  final groups = <_Group>[];
  final repeats = <Section, _Group>{};
  _Group? current;
  for (final (i, verse) in verses.indexed) {
    final number = _verseNumber(verse) ?? i + 1;
    if (current != null) {
      final join = current.join(verse);
      if (join != null) {
        // The same text as an earlier section of the group adds no row.
        if (current.members.any((m) => _sameText(m.section, verse))) {
          repeats[verse] = current;
        } else {
          join();
          current.members.add(_Member(number, verse));
        }
        continue;
      }
    }
    current = _Group.of(number, verse);
    if (current != null) groups.add(current);
  }
  groups.removeWhere((g) => g.members.length < 2);
  if (groups.isEmpty) return song;

  final stacked = <Section, Section>{};
  final dropped = <Section>{};
  for (final group in groups) {
    stacked[group.members.first.section] = group.stack();
    dropped.addAll(group.members.skip(1).map((m) => m.section));
  }
  // Repeats of a stacked group are left out with it.
  for (final MapEntry(key: repeat, value: group) in repeats.entries) {
    if (groups.any((g) => identical(g, group))) dropped.add(repeat);
  }
  final elements = <SongElement>[
    for (final e in song.elements)
      if (e is Section && stacked.containsKey(e))
        stacked[e]!
      else if (e is! Section || !dropped.contains(e))
        e,
  ];
  return Song(
    meta: song.meta,
    elements: elements,
    definitions: song.definitions,
    columns: song.columns,
    diagrams: song.diagrams,
    leadingTranspose: song.leadingTranspose,
  );
}

/// Whether [a] and [b] have the same lyrics line by line.
bool _sameText(Section a, Section b) {
  final la = [
    for (final l in a.lines)
      if (l is LyricLine) l.plainText.trim(),
  ];
  final lb = [
    for (final l in b.lines)
      if (l is LyricLine) l.plainText.trim(),
  ];
  if (la.length != lb.length) return false;
  for (var i = 0; i < la.length; i++) {
    if (la[i] != lb[i]) return false;
  }
  return true;
}

class _Member {
  _Member(this.number, this.section);

  final int number;
  final Section section;

  late final bool chorded = section.lines.any(
    (l) => l is LyricLine && l.hasChords,
  );
}

/// A line of a group: the first line seen at its place and, for a lyric
/// line, every chord of the group's lines there in order.
class _Slot {
  _Slot(this.line)
    : chords = line is LyricLine && !_chordsOnly(line) ? _chordsOf(line) : [];

  final Line line;
  List<ChordToken> chords;

  bool get isEmpty => line is EmptyLine;
  bool get isChordsOnly => line is LyricLine && _chordsOnly(line as LyricLine);
  bool get isLyric => !isEmpty && !isChordsOnly;
}

/// Consecutive sections stacked together: their members and the lines of
/// all of them.
class _Group {
  _Group(this.slots);

  final List<_Slot> slots;
  final members = <_Member>[];

  /// A group led by [verse]: lyrics and empty lines only, with chords
  /// somewhere.
  static _Group? of(int number, Section verse) {
    if (!_stackable(verse)) return null;
    if (!verse.lines.any((l) => l is LyricLine && l.hasChords)) return null;
    return _Group([for (final l in verse.lines) _Slot(l)])
      ..members.add(_Member(number, verse));
  }

  /// How [verse] joins the group (merging its chords and lines into the
  /// slots), or null when it does not match.
  void Function()? join(Section verse) {
    if (!_stackable(verse)) return null;
    final lines = verse.lines;
    final chorded = lines.any((l) => l is LyricLine && l.hasChords);
    if (!chorded) {
      // Matched against the lyric and empty lines, up to its last line.
      final plain = [
        for (final s in slots)
          if (!s.isChordsOnly) s,
      ];
      if (lines.length > plain.length) return null;
      for (var i = 0; i < lines.length; i++) {
        if ((lines[i] is EmptyLine) != plain[i].isEmpty) return null;
      }
      if (!plain.take(lines.length).any((s) => s.isLyric)) return null;
      return () {};
    }
    final common = lines.length < slots.length ? lines.length : slots.length;
    final merged = <int, List<ChordToken>>{};
    var lyric = false;
    for (var i = 0; i < common; i++) {
      final slot = slots[i], line = lines[i];
      if (slot.isEmpty || line is EmptyLine) {
        if (!slot.isEmpty || line is! EmptyLine) return null;
        continue;
      }
      final l = line as LyricLine;
      if (slot.isChordsOnly || _chordsOnly(l)) {
        if (!slot.isChordsOnly || !_chordsOnly(l)) return null;
        if (!_sameChords(slot.line as LyricLine, l)) return null;
        continue;
      }
      final chords = _merge(slot.chords, _chordsOf(l));
      if (chords == null) return null;
      merged[i] = chords;
      lyric = true;
    }
    if (!lyric) return null;
    return () {
      for (final MapEntry(key: i, value: chords) in merged.entries) {
        slots[i].chords = chords;
      }
      for (var i = slots.length; i < lines.length; i++) {
        slots.add(_Slot(lines[i]));
      }
    };
  }

  Section stack() {
    final leader = members.first.section;
    final lines = <Line>[];
    var plainIndex = 0;
    for (final (i, slot) in slots.indexed) {
      if (!slot.isLyric) {
        // Empty lines and lines of chords only (an instrumental bar) once.
        lines.add(slot.line);
        if (slot.isEmpty) plainIndex++;
        continue;
      }
      final chords = <ChordToken?>[null, ...slot.chords];
      final rows = <StackedRow>[];
      final has = [for (final _ in chords) <int>[]];
      for (final m in members) {
        final own = m.section.lines;
        if (!m.chorded) {
          if (plainIndex < own.length) {
            rows.add(StackedRow(m.number, own[plainIndex] as LyricLine, null));
          }
          continue;
        }
        if (i >= own.length) continue;
        final line = own[i] as LyricLine;
        final cells = List.filled(chords.length, '');
        var j = 0;
        for (final c in _columns(line)) {
          if (c.chord != null) {
            j++;
            while (!_sameChord(chords[j]!, c.chord!)) {
              j++;
            }
            has[j].add(m.number);
          }
          cells[j] = c.text;
        }
        rows.add(StackedRow(m.number, line, cells));
      }
      final chordedRows = rows.where((r) => r.cells != null).length;
      // No source line of its own: each row is marked as its verse's line.
      lines.add(
        StackedLine(chords, rows, [
          for (final (c, verses) in has.indexed)
            c == 0 || verses.length == chordedRows ? null : verses,
        ]),
      );
      plainIndex++;
    }
    final section = Section(
      kind: leader.kind,
      label: _groupLabel(members),
      name: leader.name,
      attributes: leader.attributes,
      gridShape: leader.gridShape,
      lines: lines,
    );
    copySourceLine(leader, section);
    return section;
  }
}

/// Whether [verse] has lyrics and empty lines only.
bool _stackable(Section verse) =>
    verse.lines.every((l) => l is LyricLine || l is EmptyLine);

bool _chordsOnly(LyricLine l) => l.hasChords && l.plainText.trim().isEmpty;

List<ChordToken> _chordsOf(LyricLine l) => [
  for (final s in l.segments) ?s.chord,
];

bool _sameChord(ChordToken a, ChordToken b) =>
    soundingChord(a) == soundingChord(b);

bool _sameChords(LyricLine a, LyricLine b) {
  final ca = _chordsOf(a), cb = _chordsOf(b);
  if (ca.length != cb.length) return false;
  for (var i = 0; i < ca.length; i++) {
    if (!_sameChord(ca[i], cb[i])) return false;
  }
  return true;
}

/// The chords of a line that holds both [a] and [b] (#1913): the longer
/// one, when the shorter one is in it in the same order and has at least
/// half of its chords; null otherwise. Lines without chords only match
/// lines without chords.
List<ChordToken>? _merge(List<ChordToken> a, List<ChordToken> b) {
  final (long, short) = a.length >= b.length ? (a, b) : (b, a);
  if (short.isEmpty) return long.isEmpty ? long : null;
  if (short.length * 2 < long.length) return null;
  var j = 0;
  for (final c in long) {
    if (j < short.length && _sameChord(short[j], c)) j++;
  }
  return j == short.length ? long : null;
}

/// The number at the end of a verse's label (`Verse 2`), if any.
int? _verseNumber(Section verse) {
  final match = _trailingNumber.firstMatch(verse.label ?? '');
  return match == null ? null : int.tryParse(match.group(2)!);
}

final _trailingNumber = RegExp(r'^(.*?)(\d+)\s*$');

/// The label of a group: `Verse 1–3` when the first and last verse are
/// numbered, otherwise the first verse's label.
String? _groupLabel(List<_Member> group) {
  final first = group.first.section.label;
  final firstMatch = _trailingNumber.firstMatch(first ?? '');
  final lastMatch = _trailingNumber.firstMatch(group.last.section.label ?? '');
  if (firstMatch == null || lastMatch == null) return first;
  if (firstMatch.group(1) != lastMatch.group(1)) return first;
  return '${firstMatch.group(1)}${firstMatch.group(2)}–${lastMatch.group(2)}';
}

/// The columns of [line]: the text before the first chord (chord null),
/// then each chord with the text up to the next one.
List<Segment> _columns(LyricLine line) {
  final columns = <Segment>[const Segment()];
  for (final s in line.segments) {
    if (s.chord == null) {
      final last = columns.removeLast();
      columns.add(Segment(chord: last.chord, text: last.text + s.text));
    } else {
      columns.add(s);
    }
  }
  return columns;
}
