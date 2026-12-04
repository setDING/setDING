// Chord diagram data, free of Flutter widgets: shared by the song widgets and
// the PDF export (ADR-0074 §2).
import 'dart:math' as math;

import 'package:chordpro/chordpro.dart';

import '../../settings/display_options.dart';
export '../../settings/display_options.dart'
    show DiagramsPosition, ViolinChords;

/// Combines the device setting with the song's `{diagrams}` directive,
/// which wins (`off`, `on`, or a position; `right`/`below` are shown at
/// the bottom on screen), and with the personal [choice] for the song
/// (ADR-0006, #1501), which wins over both: false hides the diagrams, true
/// shows them where the song or the setting puts them, or at the top when
/// neither names a position.
DiagramsPosition diagramsPosition(
  String? directive,
  DiagramsPosition setting, {
  bool? choice,
}) {
  final written = switch (directive) {
    'off' => DiagramsPosition.off,
    'top' => DiagramsPosition.top,
    'bottom' || 'right' || 'below' => DiagramsPosition.bottom,
    'on' => setting == DiagramsPosition.off ? DiagramsPosition.bottom : setting,
    _ => setting,
  };
  return switch (choice) {
    null => written,
    false => DiagramsPosition.off,
    true when written != DiagramsPosition.off => written,
    true when setting != DiagramsPosition.off => setting,
    true => DiagramsPosition.top,
  };
}

/// Whether [song] has chord diagrams to show for [instrument], or chord
/// tones with [showTones]: only then showing and hiding them is offered
/// (#1501).
bool hasDiagrams(
  Song song,
  DiagramInstrument instrument, {
  required bool showTones,
}) => DiagramResolver(
  song,
  ChordFormatter.forSong(song),
  instrument,
  showTones: showTones,
).allChords().isNotEmpty;

/// The personal choice (ADR-0006, #1501) that shows the diagrams of a song
/// when [shown], given what the song and the device show without a choice
/// ([written]): choosing that is no choice.
bool? diagramsChoice({
  required bool shown,
  required DiagramsPosition written,
}) => shown == (written != DiagramsPosition.off) ? null : shown;

/// Instrument family for chord diagrams (from the instrument setting).
enum DiagramInstrument {
  guitar,
  ukulele,

  /// A violin showing double stops (#1499).
  violin,

  /// A violin showing the chord across all four strings (#1495).
  violinFullChord,
  bass,
  bass5,
  keyboard,
  none;

  /// Whether the instrument has no frets: its diagrams show a fingerboard
  /// with finger positions instead of a fret grid (#1499).
  bool get fretless => this == violin || this == violinFullChord;
}

/// Maps the free-text instrument setting to a diagram instrument; a bass
/// has [bassStrings] strings (#940), a violin shows [violinChords] (#1499).
DiagramInstrument diagramInstrumentFor(
  String instrument, {
  int bassStrings = 4,
  ViolinChords violinChords = ViolinChords.doubleStop,
}) {
  final i = instrument.trim().toLowerCase();
  if (i.contains('uke') || i.contains('ukulele')) {
    return DiagramInstrument.ukulele;
  }
  // Before the keyboard and the guitar; a violoncello is tuned differently.
  if (const ['violin', 'violon', 'geige', 'fiddle'].any(i.contains) &&
      !i.contains('cell')) {
    return violinChords == ViolinChords.fullChord
        ? DiagramInstrument.violinFullChord
        : DiagramInstrument.violin;
  }
  if (i.contains('bass')) {
    return bassStrings == 5 ? DiagramInstrument.bass5 : DiagramInstrument.bass;
  }
  if (const [
    'keyboard',
    'piano',
    'keys',
    'organ',
    'synth',
    'klavier',
    'orgel',
  ].any(i.contains)) {
    return DiagramInstrument.keyboard;
  }
  if (i.contains('guitar') || i.contains('gitarre')) {
    return DiagramInstrument.guitar;
  }
  return DiagramInstrument.none;
}

StringInstrument? _stringInstrument(DiagramInstrument instrument) =>
    switch (instrument) {
      DiagramInstrument.guitar => StringInstrument.guitar,
      DiagramInstrument.ukulele => StringInstrument.ukulele,
      DiagramInstrument.violin ||
      DiagramInstrument.violinFullChord => StringInstrument.violin,
      DiagramInstrument.bass => StringInstrument.bass,
      DiagramInstrument.bass5 => StringInstrument.bass5,
      _ => null,
    };

/// What one chord diagram shows.
class DiagramData {
  const DiagramData.strings(
    this.name,
    ChordDefinition this.shape, {
    this.tones = const [],
    this.fretless = false,
  }) : keys = null;

  const DiagramData.keyboard(
    this.name,
    List<int> this.keys, {
    this.tones = const [],
  }) : shape = null,
       fretless = false;

  /// Only the chord name and its tones: an instrument without a diagram
  /// (#1497).
  const DiagramData.tones(this.name, this.tones)
    : shape = null,
      keys = null,
      fretless = false;

  /// Chord name shown above the diagram.
  final String name;

  /// Fretted instrument: frets relative to the base fret.
  final ChordDefinition? shape;

  /// Keyboard: MIDI notes to highlight.
  final List<int>? keys;

  /// Note names of the chord's tones, shown below the name (#1497); empty
  /// = not shown.
  final List<String> tones;

  /// A fingerboard without frets (violin, #1499): no fret grid, the fingers
  /// where they stop the strings and their numbers below.
  final bool fretless;

  /// Semitones above the open strings that a fretless diagram in first
  /// position spans: up to the fourth finger, and a little wood below it.
  static const fretlessSemitones = 7.5;

  /// Where the fingers of first position fall, in semitones above the open
  /// string (first, high second, third, fourth): the guide lines of a
  /// fretless diagram, like the tapes on a beginner's fingerboard.
  static const fretlessGuides = [2, 4, 5, 7];

  /// Height of the row of finger numbers below a fretless diagram.
  static const fingerRowHeight = 0.55;

  /// Whether a fretless diagram is in first position: it then spans
  /// [fretlessSemitones] with the [fretlessGuides]; a higher position
  /// shows four semitones from its base, as a fret diagram does.
  bool get firstPosition => (shape?.baseFret ?? 1) <= 1;

  /// How far down the fingerboard of a fretless diagram the finger at
  /// [fret] (relative to the base, > 0) stops the string, from 0 (nut) to
  /// 1 (the lower end of the drawing).
  double fretlessStop(int fret) =>
      firstPosition ? fret / fretlessSemitones : (fret - 0.5) / frets;

  /// Finger numbers per string of a fretless diagram: those of the
  /// `{define}`, otherwise the fingers of first position; null = none (open,
  /// not played, or a higher position).
  List<int?> get fingers {
    final s = shape;
    if (s == null || !fretless) return const [];
    final frets = s.frets ?? const <int?>[];
    final given = s.fingers;
    return [
      for (final (i, f) in frets.indexed)
        f == null || f == 0
            ? null
            : given != null
            ? (i < given.length ? given[i] : null)
            : firstPosition
            ? firstPositionFinger(f)
            : null,
    ];
  }

  /// The tones as one line, e.g. `D F# A`.
  String get tonesText => tones.join(' ');

  static const nameHeight = 1.1;

  /// Height of the line of tones and its font size, in units of the font
  /// size.
  static const tonesHeight = 0.8;
  static const tonesFontSize = 0.6;
  static const stringGap = 0.55;
  static const fretHeight = 0.6;
  static const frets = 4;

  /// Width in units of the font size.
  double get widthUnits {
    final s = shape;
    final k = keys;
    final drawing = s != null
        ? ((s.frets?.length ?? 6) - 1) * stringGap + 1.2
        : k != null
        ? whiteKeys(k).length * 0.42 + 0.2
        // Name and tones alone: as wide as their texts, roughly.
        : name.length * 0.5 + 0.2;
    if (tones.isEmpty) return drawing;
    return math.max(drawing, tonesText.length * tonesFontSize * 0.6 + 0.2);
  }

  /// Height of the drawing below the name and the tones, in units of the
  /// font size; 0 without a drawing.
  double get drawingHeightUnits => shape != null
      ? 0.6 + frets * fretHeight + 0.2 + (fretless ? fingerRowHeight : 0)
      : keys != null
      ? 2.0
      : 0;

  /// Height in units of the font size.
  double get heightUnits =>
      nameHeight + (tones.isEmpty ? 0 : tonesHeight) + drawingHeightUnits;
}

/// MIDI white keys spanning [notes] (whole octaves from C).
/// The white keys around [notes] on a keyboard diagram.
List<int> whiteKeys(List<int> notes) {
  final low = notes.reduce(math.min) ~/ 12 * 12;
  final high = (notes.reduce(math.max) ~/ 12 + 1) * 12 - 1;
  return [
    for (var n = low; n <= high; n++)
      if (!isBlackKey(n)) n,
  ];
}

/// Whether [midi] is a black key.
bool isBlackKey(int midi) => const {1, 3, 6, 8, 10}.contains(midi % 12);

/// Resolves diagrams for chords: `{define}` of the song first, otherwise a
/// generated fingering for the instrument (ADR-0012).
class DiagramResolver {
  DiagramResolver(
    this.song,
    this.formatter,
    this.instrument, {
    this.showTones = false,
  });

  final Song song;
  final ChordFormatter formatter;
  final DiagramInstrument instrument;

  /// Whether the diagrams name the tones of their chord (#1497). An
  /// instrument without a diagram then gets the name and the tones.
  final bool showTones;

  /// What the diagrams depend on besides the song and the formatter: part
  /// of the key of every cached layout that holds diagrams (#1499).
  Object get cacheKey => (instrument, showTones);

  /// Note names of the tones of [chord] in the notation of the formatter.
  List<String> _tones(Chord? chord) => !showTones || chord == null
      ? const []
      : [for (final n in chordToneNotes(chord)) n.spell(formatter.notation)];

  ChordDefinition? _definition(String name) {
    ChordDefinition? def;
    for (final d in song.definitions) {
      if (d.name == name) def = d;
    }
    if (def != null && def.copy != null && !def.hasShape) {
      final source = _definition(def.copy!);
      if (source != null) {
        return ChordDefinition(
          name: def.name,
          baseFret: source.baseFret,
          frets: source.frets,
          fingers: source.fingers,
          keys: source.keys,
          display: def.display ?? source.display,
          diagram: def.diagram,
        );
      }
    }
    return def;
  }

  /// Diagram for a chord token in the song (as played).
  DiagramData? forToken(ChordToken token) {
    final chord = formatter.playedChord(token);
    if (chord == null) return null;
    final name = formatter.chordName(chord);
    // A {define} applies when the chord is shown as written.
    final written = token.chord;
    final unchanged = written != null && formatter.shift + token.transpose == 0;
    return _resolve(chord, name, unchanged ? stripMarkup(token.raw) : null);
  }

  /// Diagram for a `{chord: …}` directive.
  DiagramData? forDefinition(ChordDefinition def) {
    if (!def.diagram) return null;
    final chord = Chord.tryParse(def.name);
    if (def.transposable && chord != null) {
      final played = formatter.playedChord(ChordToken(def.name));
      if (played != null && formatter.shift != 0) {
        return _resolve(played, formatter.chordName(played), null);
      }
    }
    final name = def.display ?? def.name;
    if (def.hasShape) return _fromDefinition(name, def, chord);
    // {chord: X} without a shape: a {define} of the song, else generated.
    final defined = _definition(def.name);
    if (defined != null && defined.hasShape) {
      if (!defined.diagram) return null;
      return _fromDefinition(
        def.display ?? defined.display ?? def.name,
        defined,
        chord,
      );
    }
    if (chord == null) return null;
    return _resolve(chord, name, def.name);
  }

  DiagramData? _resolve(Chord chord, String name, String? definedName) {
    final def = definedName == null ? null : _definition(definedName);
    if (def != null) {
      if (!def.diagram) return null;
      if (def.hasShape) {
        final data = _fromDefinition(def.display ?? name, def, chord);
        if (data != null) return data;
      }
    }
    final strings = _stringInstrument(instrument);
    if (strings != null) {
      // A violin plays a double stop unless the full chord is chosen
      // (#1499); it stays in first position, so the frets are absolute.
      final doubleStop = instrument == DiagramInstrument.violin;
      final fingering = doubleStop
          ? doubleStopFor(chord, strings)
          : fingeringFor(chord, strings);
      return fingering == null
          ? null
          : DiagramData.strings(
              name,
              doubleStop
                  ? ChordDefinition(name: name, frets: fingering.frets)
                  : fingering.toDefinition(name),
              tones: _tones(chord),
              fretless: instrument.fretless,
            );
    }
    if (instrument == DiagramInstrument.keyboard) {
      return DiagramData.keyboard(
        name,
        keyboardVoicing(chord),
        tones: _tones(chord),
      );
    }
    return showTones ? DiagramData.tones(name, _tones(chord)) : null;
  }

  DiagramData? _fromDefinition(String name, ChordDefinition def, Chord? chord) {
    final frets = def.frets;
    if (frets != null && instrument != DiagramInstrument.keyboard) {
      final strings = _stringInstrument(instrument);
      // Only use a shape made for this number of strings.
      if (strings == null || strings.strings == frets.length) {
        return DiagramData.strings(
          name,
          def,
          tones: _tones(chord),
          fretless: instrument.fretless,
        );
      }
      return null;
    }
    final keys = def.keys;
    if (keys != null && instrument == DiagramInstrument.keyboard) {
      final root = 60 + (chord?.root.pitch ?? 0);
      return DiagramData.keyboard(name, [
        for (final k in keys) root + k,
      ], tones: _tones(chord));
    }
    return null;
  }

  /// Diagrams of all chords used in the song, in order of appearance.
  List<DiagramData> allChords() {
    final seen = <String>{};
    final result = <DiagramData>[];
    void add(ChordToken token) {
      final data = forToken(token);
      if (data != null && seen.add(data.name)) result.add(data);
    }

    for (final section in song.sections) {
      for (final line in section.lines) {
        switch (line) {
          case final LyricLine l:
            for (final s in l.segments) {
              if (s.chord != null) add(s.chord!);
            }
          case final GridLine g:
            for (final t in g.row.tokens) {
              if (t is GridChords) t.chords.forEach(add);
            }
          default:
            break;
        }
      }
    }
    return result;
  }
}

/// Spacing between chord diagrams, relative to the font size.
const diagramSpacing = 0.8;
const diagramRunSpacing = 0.6;
