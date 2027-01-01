import 'package:chordpro/chordpro.dart';
import 'package:material_ui/material_ui.dart';

/// Text controller of the ChordPro editor with syntax highlighting and
/// bracket matching.
///
/// Only [buildTextSpan] differs from [TextEditingController]: text,
/// selection, undo and IME composing behave as before. The source is
/// tokenized by the `chordpro` package (ADR-0003), once per text change.
class ChordProEditingController extends TextEditingController {
  ChordProEditingController({super.text});

  String? _tokenized;
  List<SourceToken> _tokens = const [];

  /// Highlighting tokens of the current text.
  List<SourceToken> get tokens {
    if (_tokenized != text) {
      _tokenized = text;
      _tokens = highlightChordPro(text);
    }
    return _tokens;
  }

  bool _cursorPlaced = true;

  /// Whether the user or a command placed the cursor, see [startAtTop].
  set cursorPlaced(bool placed) {
    if (placed == _cursorPlaced) return;
    _cursorPlaced = placed;
    notifyListeners();
  }

  /// The selection, or one that is not valid while nobody placed the cursor:
  /// nothing is highlighted then, and a new section goes to the end.
  TextSelection get placedSelection =>
      _cursorPlaced ? selection : const TextSelection.collapsed(offset: -1);

  /// Puts the cursor at the start without counting as placed. The undo
  /// history of a text field only begins with a valid selection (#1985).
  void startAtTop() {
    selection = const TextSelection.collapsed(offset: 0);
    _cursorPlaced = false;
  }

  @override
  set value(TextEditingValue newValue) {
    if (newValue != value) _cursorPlaced = true;
    super.value = newValue;
  }

  String? _validated;
  List<ChordProProblem> _problems = const [];

  /// Places that probably do not show as intended, marked in the text and
  /// explained by `EditorProblemHover` and `EditorProblemLine` (#1854).
  List<ChordProProblem> get problems {
    if (_validated != text) {
      _validated = text;
      _problems = validateChordPro(text, tokens: tokens);
    }
    return _problems;
  }

  List<(int, int)> _searchMatches = const [];
  int? _currentMatch;

  /// Highlighted search matches (#368).
  List<(int, int)> get searchMatches => _searchMatches;

  /// Index of the current match in [searchMatches], highlighted stronger.
  int? get currentMatch => _currentMatch;

  /// Highlights [matches] (sorted, without overlaps), [current] stronger.
  void setSearchMatches(List<(int, int)> matches, int? current) {
    if (identical(matches, _searchMatches) && current == _currentMatch) return;
    _searchMatches = matches;
    _currentMatch = current;
    notifyListeners();
  }

  String? _sectioned;
  List<SourceSection> _sections = const [];

  /// Section environments of the current text, for their backgrounds.
  List<SourceSection> get sections {
    if (_sectioned != text) {
      _sectioned = text;
      _sections = sourceSections(text);
    }
    return _sections;
  }

  String? _gridChecked;
  List<CcliGrid> _ccliGrids = const [];

  /// CCLI bar lines that can be converted to grid sections (#481).
  List<CcliGrid> get ccliGrids {
    if (_gridChecked != text) {
      _gridChecked = text;
      _ccliGrids = findCcliGrids(text);
    }
    return _ccliGrids;
  }

  String? _barMarksChecked;
  List<BarMark> _barMarks = const [];

  /// Bar lines and beat marks in chord brackets that can become annotations
  /// (#2213).
  List<BarMark> get barMarks {
    if (_barMarksChecked != text) {
      _barMarksChecked = text;
      _barMarks = findBarMarks(text);
    }
    return _barMarks;
  }

  String? _labelsChecked;
  List<LegacySectionLabel> _legacyLabels = const [];

  /// Section labels in the short form `{start_of_verse: Verse 1}` (#672).
  List<LegacySectionLabel> get legacyLabels {
    if (_labelsChecked != text) {
      _labelsChecked = text;
      _legacyLabels = findLegacySectionLabels(text);
    }
    return _legacyLabels;
  }

  String? _headingsChecked;
  List<CommentHeading> _commentHeadings = const [];

  /// Sections marked with a comment heading such as `{comment: Verse 1}`
  /// that can become section environments (#963).
  List<CommentHeading> get commentHeadings {
    if (_headingsChecked != text) {
      _headingsChecked = text;
      _commentHeadings = findCommentHeadings(text);
    }
    return _commentHeadings;
  }

  String? _songSelectChecked;
  int _songSelectDirectives = 0;

  /// `{ccli}` and `{ccli_license}` directives outside the ChordPro
  /// specification, from songs saved before #777.
  int get songSelectDirectives {
    if (_songSelectChecked != text) {
      _songSelectChecked = text;
      _songSelectDirectives = countSongSelectDirectives(text);
    }
    return _songSelectDirectives;
  }

  String? _footersChecked;
  List<CcliFooter> _ccliFooters = const [];

  /// CCLI footers that can be removed (#785).
  List<CcliFooter> get ccliFooters {
    if (_footersChecked != text) {
      _footersChecked = text;
      _ccliFooters = findCcliFooters(text);
    }
    return _ccliFooters;
  }

  String? _germanChecked;
  List<GermanSectionLabel> _germanLabels = const [];

  /// German section labels such as `Vers 1` that can be translated to
  /// English (#1413).
  List<GermanSectionLabel> get germanLabels {
    if (_germanChecked != text) {
      _germanChecked = text;
      _germanLabels = findGermanSectionLabels(text);
    }
    return _germanLabels;
  }

  String? _longRowsChecked;
  List<LongGridRow> _longGridRows = const [];

  /// Grid rows of more than four bars that can be split at bar lines
  /// (#1426).
  List<LongGridRow> get longGridRows {
    if (_longRowsChecked != text) {
      _longRowsChecked = text;
      _longGridRows = findLongGridRows(text);
    }
    return _longGridRows;
  }

  /// The bracket next to the cursor and its partner (#37), if any.
  BracketMatch? get bracketMatch {
    final sel = placedSelection;
    if (!sel.isValid || !sel.isCollapsed) return null;
    return matchBracket(text, sel.baseOffset, tokens: tokens);
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final source = text;
    // Styles laid over the token styles: IME composing, bracket matching.
    final overlays = <(int, int, TextStyle)>[
      if (withComposing && value.isComposingRangeValid)
        (
          value.composing.start,
          value.composing.end,
          const TextStyle(decoration: TextDecoration.underline),
        ),
    ];
    if (bracketMatch case final match?) {
      final bracketStyle = match.matched
          ? TextStyle(
              color: scheme.onTertiaryContainer,
              backgroundColor: scheme.tertiaryContainer,
            )
          : TextStyle(
              color: scheme.onErrorContainer,
              backgroundColor: scheme.errorContainer,
            );
      for (final at in [match.bracket, ?match.partner]) {
        overlays.add((at, at + 1, bracketStyle));
      }
    }
    // CCLI bar lines that can become a grid section: a dotted line, as a
    // hint rather than an error (#481).
    final gridHint = TextStyle(
      decoration: TextDecoration.underline,
      decorationStyle: TextDecorationStyle.dotted,
      decorationColor: scheme.tertiary,
    );
    for (final grid in ccliGrids) {
      overlays.add((grid.linesStart, grid.linesEnd, gridHint));
    }
    // Problems the token styles do not show: an environment without its end
    // and a {key} that is none or does not fit the chords (#1854).
    final problemStyle = TextStyle(
      decoration: TextDecoration.underline,
      decorationStyle: TextDecorationStyle.wavy,
      decorationColor: scheme.error,
    );
    for (final problem in problems) {
      switch (problem.kind) {
        case ChordProProblemKind.unclosedEnvironment ||
            ChordProProblemKind.invalidKey ||
            ChordProProblemKind.keyMismatch:
          overlays.add((problem.start, problem.end, problemStyle));
        case ChordProProblemKind.unclosedDirective ||
            ChordProProblemKind.unclosedChord ||
            ChordProProblemKind.textAfterDirective ||
            ChordProProblemKind.unknownChord:
          break;
      }
    }
    final dark = scheme.brightness == Brightness.dark;
    final matchStyle = TextStyle(
      backgroundColor: dark ? _matchDark : _matchLight,
    );
    final currentStyle = TextStyle(
      backgroundColor: dark ? _currentMatchDark : _currentMatchLight,
    );
    for (final (i, (start, end)) in _searchMatches.indexed) {
      if (end > source.length) break;
      overlays.add((
        start,
        end,
        i == _currentMatch ? currentStyle : matchStyle,
      ));
    }
    // Sorted by start, so each token only looks at the overlays near it;
    // a search can have thousands of matches.
    overlays.sort((a, b) => a.$1.compareTo(b.$1));
    final maxLength = overlays.fold(
      0,
      (m, o) => o.$2 - o.$1 > m ? o.$2 - o.$1 : m,
    );
    var first = 0;
    final children = <TextSpan>[];
    for (final token in tokens) {
      final kindStyle = chordProTokenStyle(token.kind, scheme);
      while (first < overlays.length &&
          overlays[first].$1 + maxLength <= token.start) {
        first++;
      }
      final near = <(int, int, TextStyle)>[];
      for (var j = first; j < overlays.length; j++) {
        if (overlays[j].$1 >= token.end) break;
        if (overlays[j].$2 > token.start) near.add(overlays[j]);
      }
      final cuts = <int>{
        token.start,
        for (final (start, end, _) in near) ...[
          if (start > token.start && start < token.end) start,
          if (end > token.start && end < token.end) end,
        ],
        token.end,
      }.toList()..sort();
      for (var i = 0; i + 1 < cuts.length; i++) {
        final start = cuts[i];
        final end = cuts[i + 1];
        var pieceStyle = kindStyle;
        for (final (oStart, oEnd, overlay) in near) {
          if (start >= oStart && end <= oEnd) {
            pieceStyle = (pieceStyle ?? const TextStyle()).merge(overlay);
          }
        }
        children.add(
          TextSpan(text: source.substring(start, end), style: pieceStyle),
        );
      }
    }
    return TextSpan(style: style, children: children);
  }
}

/// Background of search matches and of the current match (light, dark).
const _matchLight = Color(0x66FFD54F);
const _matchDark = Color(0x66B28F00);
const _currentMatchLight = Color(0xFFFFB74D);
const _currentMatchDark = Color(0xFFB26A00);

/// Colour of setDING's own `x_` directives (light, dark).
const _customLight = Color(0xFF00796B);
const _customDark = Color(0xFF80CBC4);

/// Editor style of a token kind; null for plain text. Not only colour:
/// chords are bold, comments italic (colour-blind friendly).
TextStyle? chordProTokenStyle(SourceTokenKind kind, ColorScheme scheme) {
  final muted = scheme.onSurfaceVariant;
  switch (kind) {
    case SourceTokenKind.text || SourceTokenKind.directiveValue:
      return null;
    case SourceTokenKind.chord:
      return TextStyle(color: scheme.primary, fontWeight: FontWeight.bold);
    case SourceTokenKind.annotation:
      return TextStyle(
        color: scheme.primary,
        fontWeight: FontWeight.bold,
        fontStyle: FontStyle.italic,
      );
    case SourceTokenKind.unknownChord:
      return TextStyle(
        color: scheme.onErrorContainer,
        backgroundColor: scheme.errorContainer,
        fontWeight: FontWeight.bold,
        decoration: TextDecoration.underline,
        decorationStyle: TextDecorationStyle.wavy,
        decorationColor: scheme.error,
      );
    case SourceTokenKind.sectionDirective:
      return TextStyle(color: scheme.tertiary, fontWeight: FontWeight.bold);
    case SourceTokenKind.metaDirective:
      return TextStyle(color: scheme.secondary, fontWeight: FontWeight.w600);
    case SourceTokenKind.otherDirective:
      return TextStyle(color: muted);
    case SourceTokenKind.customDirective:
      return TextStyle(
        color: scheme.brightness == Brightness.dark
            ? _customDark
            : _customLight,
        fontWeight: FontWeight.w600,
      );
    case SourceTokenKind.selector:
      return TextStyle(
        color: scheme.onSecondaryContainer,
        backgroundColor: scheme.secondaryContainer,
      );
    case SourceTokenKind.attributeName:
      return TextStyle(color: scheme.secondary, fontStyle: FontStyle.italic);
    case SourceTokenKind.attributeValue:
      return TextStyle(color: scheme.onSurface);
    case SourceTokenKind.comment:
      return TextStyle(color: scheme.outline, fontStyle: FontStyle.italic);
    case SourceTokenKind.markup:
      return TextStyle(color: scheme.outline);
    case SourceTokenKind.tab || SourceTokenKind.grid:
      return TextStyle(color: muted);
    case SourceTokenKind.gridBar:
      return TextStyle(color: scheme.tertiary, fontWeight: FontWeight.bold);
    case SourceTokenKind.delegate:
      return TextStyle(
        color: muted,
        backgroundColor: scheme.surfaceContainerHighest,
      );
    case SourceTokenKind.error:
      return TextStyle(
        color: scheme.error,
        decoration: TextDecoration.underline,
        decorationColor: scheme.error,
      );
  }
}
