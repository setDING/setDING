import 'dart:math' as math;

import 'package:chordpro/chordpro.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';

import '../../data/attachment_storage.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../settings/song_display.dart';
import 'chord_diagram.dart';
import 'line_marks.dart';
import 'song_blocks.dart';
import 'song_delegates.dart';
import 'song_image.dart';
import 'song_grid.dart';
import 'song_layout.dart';
import 'song_style.dart';

export 'song_blocks.dart';
export 'song_layout.dart';
export 'song_style.dart';

/// Options for rendering a song (combined layers of ADR-0006).
class SongRenderOptions {
  const SongRenderOptions({
    required this.formatter,
    this.lyricsOnly = false,
    this.fontSize = 20,
    this.columns = 1,
    this.pageHeight,
    this.notes,
    this.collapseRecalls = false,
    this.diagramResolver,
    this.diagramsPosition = DiagramsPosition.off,
    this.imageLookup,
    this.layout,
    this.onElementTap,
    this.display,
    this.dimSection,
    this.onRoleTap,
    this.framedRole,
  });

  /// Called with the role of a tapped section, e.g. to edit its style in
  /// the song display editor (#1040); null = sections are not tappable this
  /// way.
  final ValueChanged<SectionRole>? onRoleTap;

  /// Sections of this role are framed, e.g. the role edited in the song
  /// display editor (#1040); null = none. The frame paints only: the layout
  /// stays.
  final SectionRole? framedRole;

  /// Sections shown dimmed, e.g. the parts outside the sequence of a set
  /// (ADR-0007); null = none. Dimming does not change the layout.
  final bool Function(Section section)? dimSection;

  /// Section styles (ADR-0033); null = [SongDisplay.classic], e.g. for the
  /// neutral preview of the editor.
  final SongDisplay? display;

  /// Called with the tapped line, section or delegated environment, e.g.
  /// to move the editor cursor to its source line (#372) and character
  /// (#381); null = lines are not tappable.
  final ValueChanged<SourceTap>? onElementTap;

  final ChordFormatter formatter;
  final bool lyricsOnly;
  final double fontSize;
  final int columns;

  /// Height the columns should not exceed (see [arrangeColumns]); null when
  /// the song may be as tall as it is.
  final double? pageHeight;
  final String? notes;

  /// Show a repeated chorus as a label only.
  final bool collapseRecalls;

  /// Resolves chord diagrams; null = no diagrams.
  final DiagramResolver? diagramResolver;

  /// Where the diagrams of all chords are shown.
  final DiagramsPosition diagramsPosition;

  /// Finds image files for `{image}`; null = images are not available.
  final ImageLookup? imageLookup;

  /// Blocks and measurements from [fitSong] for exactly these options;
  /// null = built and measured when rendering.
  final SongLayout? layout;

  /// Diagrams of all chords for [diagramsPosition].
  List<DiagramData> get songDiagrams =>
      diagramsPosition == DiagramsPosition.off || diagramResolver == null
      ? const []
      : diagramResolver!.allChords();
}

/// Opacity of a section shown dimmed ([SongRenderOptions.dimSection]):
/// slightly faded, still easy to read.
const dimmedSectionOpacity = 0.6;

/// Lines a [SongBlock] counts for [BodyProgress]: a rough measure of what
/// building and laying it out costs.
int songBlockLines(SongBlock block) => math.max(1, block.lines.length);

/// Builds a [SongBody] over several frames, for a page that is not shown
/// yet (live mode, issue #296): only the blocks that start within the first
/// [value] lines (see [songBlockLines]) are built. Raising it builds the
/// next blocks without building the others again; lowering it removes
/// blocks from the end.
class BodyProgress extends ValueNotifier<int> {
  BodyProgress() : super(0);

  /// Lines of the body as last built, set by [SongBody]; null when no body
  /// was built.
  int? total;
}

/// Renders the body of a ChordPro song: sections with chords above lyrics,
/// arranged in [SongRenderOptions.columns] columns. Column breaks in the
/// song (`{column_break}`) start new columns when more than one column is
/// used.
class SongBody extends StatelessWidget {
  const SongBody({
    super.key,
    required this.song,
    required this.options,
    this.progress,
    this.firstLine = 0,
  });

  final Song song;
  final SongRenderOptions options;

  /// Builds the blocks in steps; null builds all at once.
  final BodyProgress? progress;

  /// Lines of the song before this body for [progress], e.g. of the pages
  /// before it: the pages of a song are built one after the other.
  final int firstLine;

  @override
  Widget build(BuildContext context) {
    final style = SongTextStyles.of(
      context,
      options.fontSize,
      display: options.display,
    );
    final blocks =
        options.layout?.blocks ??
        buildSongBlocks(
          song,
          lyricsOnly: options.lyricsOnly,
          labeler: sectionLabeler(AppLocalizations.of(context)),
          notes: options.notes,
          collapseRecalls: options.collapseRecalls,
          diagrams: options.songDiagrams,
          diagramsOnTop: options.diagramsPosition == DiagramsPosition.top,
        );
    Widget contentOf(SongBlock b) => b.delegate != null
        ? markLine(
            b.delegate,
            _tappable(
              options.onElementTap,
              b.delegate!,
              DelegateView(
                delegate: b.delegate!,
                lyrics: style.lyricsFor(b.startFormat),
                label: style.labelFor(b.startFormat),
                mono: style.tabFor(b.startFormat),
                colors: style.colors,
                transpose:
                    options.formatter.transpose +
                    options.formatter.leadingTranspose,
              ),
            ),
          )
        : b.diagrams != null
        ? _DiagramsBlock(diagrams: b.diagrams!, style: style)
        : b.text != null
        ? _NotesCard(text: b.text!, style: style)
        : b.isRecallLabel
        ? _RecallLabel(block: b, style: style)
        : _SectionBlock(block: b, options: options, style: style);
    final dim = options.dimSection;
    Widget blockWidget(SongBlock b) {
      var child = contentOf(b);
      final section = b.shownSection;
      // Opacity paints only: the layout and the measurements stay.
      if (dim != null && section != null && dim(section)) {
        child = Opacity(
          key: const ValueKey('dimmed-section'),
          opacity: dimmedSectionOpacity,
          child: child,
        );
      }
      return _roleTarget(b, options, child);
    }

    // Lines before each block, for building in steps.
    final progress = this.progress;
    final starts = <int>[];
    var lines = firstLine;
    for (final b in blocks) {
      starts.add(lines);
      lines += songBlockLines(b);
    }
    if (progress != null) {
      progress.total = math.max(progress.total ?? 0, lines);
    }
    // Keyed by index, so tests can compare rendered and measured heights.
    Widget render(int i, SongBlock b) => KeyedSubtree(
      key: ValueKey(('song-block', i)),
      child: progress == null
          ? blockWidget(b)
          : ValueListenableBuilder<int>(
              valueListenable: progress,
              // Built once it is reached; blocks already built are kept.
              builder: (context, built, child) =>
                  starts[i] < built ? child! : const SizedBox.shrink(),
              child: blockWidget(b),
            ),
    );

    final columns = forcedColumns(blocks) != null && options.columns > 1
        ? forcedColumns(blocks)!
        : math.min(options.columns, blocks.length);
    if (columns <= 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final (i, b) in blocks.indexed) render(i, b)],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final metrics =
            options.layout?.metrics ??
            measureBlocks(
              blocks,
              formatter: options.formatter,
              lyricsOnly: options.lyricsOnly,
              textScaler: MediaQuery.textScalerOf(context),
              baseStyle: DefaultTextStyle.of(context).style,
              diagramResolver: options.diagramResolver,
              imageLookup: options.imageLookup,
              display: options.display,
            );
        final arranged = arrangeColumns(
          (blocks: blocks, metrics: metrics),
          columns: columns,
          fontSize: options.fontSize,
          width: constraints.maxWidth,
          height: options.pageHeight,
        );
        final children = <Widget>[];
        var start = 0;
        for (final (column, end) in arranged.ends.indexed) {
          if (start > 0) {
            children.add(SizedBox(width: options.fontSize * columnGap));
          }
          children.add(
            Expanded(
              // Shares of the width, so rounding never overflows the row.
              flex: math.max(1, (arranged.widths[column] * 100).round()),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = start; i < end; i++) render(i, blocks[i]),
                ],
              ),
            ),
          );
          start = end;
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        );
      },
    );
  }
}

/// Diagrams of all chords of the song.
class _DiagramsBlock extends StatelessWidget {
  const _DiagramsBlock({required this.diagrams, required this.style});

  final List<DiagramData> diagrams;
  final SongTextStyles style;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      bottom: style.fontSize * SongSpacing.diagramsBlockGap,
    ),
    child: Wrap(
      spacing: style.fontSize * diagramSpacing,
      runSpacing: style.fontSize * diagramRunSpacing,
      children: [
        for (final d in diagrams)
          ChordDiagramView(
            data: d,
            fontSize: style.fontSize,
            color: style.colors.onSurfaceVariant,
            accent: style.colors.primary,
            nameStyle: style.lyrics,
          ),
      ],
    ),
  );
}

class _NotesCard extends StatelessWidget {
  const _NotesCard({required this.text, required this.style});

  final String text;
  final SongTextStyles style;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: EdgeInsets.only(bottom: style.fontSize * SongSpacing.blockGap),
    padding: EdgeInsets.all(style.fontSize * SongSpacing.notesPadding),
    decoration: BoxDecoration(
      color: style.colors.tertiaryContainer,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.sticky_note_2_outlined,
          size: style.fontSize * SongSpacing.notesIcon,
          color: style.colors.onTertiaryContainer,
        ),
        SizedBox(width: style.fontSize * SongSpacing.notesIconGap),
        Expanded(
          child: Text(
            text,
            style: style.lyrics.copyWith(
              fontSize: style.fontSize * SongSpacing.smallText,
              color: style.colors.onTertiaryContainer,
            ),
          ),
        ),
      ],
    ),
  );
}

/// A section label (upper case, markup allowed, `\n` for several lines).
class _Label extends StatelessWidget {
  const _Label({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) =>
      Text.rich(markupSpan(text, style, transform: (s) => s.toUpperCase()));
}

class _RecallLabel extends StatelessWidget {
  const _RecallLabel({required this.block, required this.style});

  final SongBlock block;
  final SongTextStyles style;

  @override
  Widget build(BuildContext context) {
    final labelStyle = style.labelFor(block.startFormat, role: block.role);
    return Padding(
      padding: EdgeInsets.only(bottom: style.fontSize * SongSpacing.blockGap),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.repeat,
            size: style.fontSize * SongSpacing.recallIcon,
            color: labelStyle.color,
          ),
          SizedBox(width: style.fontSize * SongSpacing.iconGap),
          _Label(text: block.label!, style: labelStyle),
        ],
      ),
    );
  }
}

class _SectionBlock extends StatelessWidget {
  const _SectionBlock({
    required this.block,
    required this.options,
    required this.style,
  });

  final SongBlock block;
  final SongRenderOptions options;
  final SongTextStyles style;

  @override
  Widget build(BuildContext context) {
    final format = block.startFormat.copy();
    final chorus = block.isChorus;
    final role = block.role;
    final section = style.sectionStyle(role);
    (GridGeometry, double)? grid;
    final children = <Widget>[
      if (block.label != null && section.showLabel)
        markLine(
          block.section,
          _tappable(
            options.onElementTap,
            block.section,
            _Label(
              text: block.label!,
              style: style.labelFor(format, role: role),
            ),
          ),
        ),
    ];
    for (final line in block.lines) {
      final before = children.length;
      switch (line) {
        case final FormatLine l:
          format.apply(l);
        case final LyricLine l when !options.lyricsOnly && l.hasChords:
          children.add(
            _ChordLyricLine(
              line: l,
              formatter: options.formatter,
              lyricStyle: style.lyricsFor(format, inChorus: chorus, role: role),
              chordStyle: style.chordFor(format, role: role),
            ),
          );
        case final StackedLine l:
          // Stacked verses (#521): each row is marked as its verse's line.
          children.add(
            _StackedLines(
              line: l,
              formatter: options.formatter,
              lyricsOnly: options.lyricsOnly,
              lyricStyle: style.lyricsFor(format, inChorus: chorus, role: role),
              chordStyle: style.chordFor(format, role: role),
              labelColor: style.labelFor(format, role: role).color,
              markRow: (row, child) => markLine(
                row.line,
                _tappable(options.onElementTap, row.line, child),
              ),
            ),
          );
        case final LyricLine l:
          children.add(
            const _TextAt(0).wrap(
              Text.rich(
                markupSpan(
                  l.text,
                  style.lyricsFor(format, inChorus: chorus, role: role),
                ),
              ),
            ),
          );
        case final CommentLine c:
          children.add(
            const _TextAt(0).wrap(
              _Comment(
                comment: c,
                textStyle: style.lyricsFor(format),
                colors: style.colors,
              ),
            ),
          );
        case final RawLine r:
          children.add(
            Text(r.text, style: style.tabFor(format), softWrap: false),
          );
        case final GridLine g:
          final text = style.gridFor(format);
          final chordStyle = style.gridChordFor(format, role: role);
          grid ??= _gridGeometry(context, block.lines, text, chordStyle);
          children.add(
            GridRowView(
              row: g.row,
              geometry: grid.$1,
              gridWidth: grid.$2,
              formatter: options.formatter,
              textStyle: text,
              chordStyle: chordStyle,
              barColor: style.colors.outline,
            ),
          );
        case final ImageLine i when _image(i) != null:
          final (file, box) = _image(i)!;
          children.add(
            SongImageView(box: box, fontSize: style.fontSize, file: file),
          );
        case final ImageLine i:
          children.add(
            _Placeholder(
              icon: Icons.image_outlined,
              text: i.src ?? '',
              style: style.labelFor(format),
              size: style.fontSize,
            ),
          );
        case final ChordDiagramLine c:
          final data = options.diagramResolver?.forDefinition(c.definition);
          children.add(
            data == null
                ? _Placeholder(
                    icon: Icons.grid_on,
                    text: c.definition.display ?? c.definition.name,
                    style: style.labelFor(format),
                    size: style.fontSize,
                  )
                : Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: style.fontSize * SongSpacing.lineItemPadding,
                    ),
                    child: ChordDiagramView(
                      data: data,
                      fontSize: style.fontSize,
                      color: style.colors.onSurfaceVariant,
                      accent: style.colors.primary,
                      nameStyle: style.lyrics,
                    ),
                  ),
          );
        case BreakLine():
          break;
        case EmptyLine():
          children.add(
            SizedBox(height: style.fontSize * SongSpacing.emptyLine),
          );
      }
      for (var i = before; i < children.length; i++) {
        // Anchors for freehand annotations (ADR-0032).
        children[i] = markLine(
          line,
          _tappable(options.onElementTap, line, children[i]),
        );
      }
    }
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: style.fontSize * SongSpacing.blockGap),
      child: _sectionFrame(section, style.barColor(role), content),
    );
  }

  /// Bar, indent and tint of the section style (ADR-0033); measured the
  /// same way in song_layout.dart.
  Widget _sectionFrame(SectionStyle section, Color barColor, Widget content) {
    final f = style.fontSize;
    final bar = section.bar ? section.barWidth.units * f : 0.0;
    final left = SongSpacing.sectionLeft(section) * f - bar;
    final right = SongSpacing.sectionRight(section) * f;
    final vertical = SongSpacing.sectionVertical(section) * f / 2;
    if (bar == 0 && left == 0 && right == 0 && vertical == 0) return content;
    final dark = style.colors.brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.fromLTRB(left, vertical, right, vertical),
      decoration: BoxDecoration(
        color: section.tint
            ? barColor.withValues(
                alpha: dark
                    ? SongSpacing.tintAlphaDark
                    : SongSpacing.tintAlphaLight,
              )
            : null,
        border: bar == 0
            ? null
            : Border(
                left: BorderSide(color: barColor, width: bar),
              ),
      ),
      child: content,
    );
  }

  (StoredFile, ImageBox)? _image(ImageLine line) =>
      resolveImage(line, options.imageLookup);

  /// Geometry of the grid lines in [lines] and the width of the widest
  /// row, in units of the grid font size.
  (GridGeometry, double) _gridGeometry(
    BuildContext context,
    List<Line> lines,
    TextStyle text,
    TextStyle chordStyle,
  ) {
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    );
    final size = text.fontSize ?? 14;
    double width(String s, {bool chord = false}) {
      painter.text = TextSpan(text: s, style: chord ? chordStyle : text);
      painter.layout();
      return painter.width / size;
    }

    final geometry = GridGeometry.of(lines, options.formatter, width);
    var widest = 0.0;
    for (final line in lines) {
      if (line is! GridLine) continue;
      widest = math.max(
        widest,
        geometry.rowWidth(line.row, options.formatter, width),
      );
    }
    painter.dispose();
    return (geometry, widest);
  }
}

/// Images and chord diagrams until they are rendered (ADR-0012, phases 4–5).
class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.icon,
    required this.text,
    required this.style,
    required this.size,
  });

  final IconData icon;
  final String text;
  final TextStyle style;
  final double size;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: size * SongSpacing.lineItemPadding),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: size, color: style.color),
        SizedBox(width: size * SongSpacing.iconGap),
        Text(text, style: style),
      ],
    ),
  );
}

class _Comment extends StatelessWidget {
  const _Comment({
    required this.comment,
    required this.textStyle,
    required this.colors,
  });

  final CommentLine comment;
  final TextStyle textStyle;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    final size = textStyle.fontSize ?? 14;
    final style = textStyle.copyWith(
      fontSize: size * SongSpacing.smallText,
      fontStyle: comment.style == CommentStyle.italic ? FontStyle.italic : null,
    );
    return Container(
      margin: EdgeInsets.symmetric(vertical: size * SongSpacing.commentMargin),
      padding: EdgeInsets.symmetric(
        horizontal: size * SongSpacing.commentPaddingHorizontal,
        vertical: size * SongSpacing.commentPaddingVertical,
      ),
      decoration: BoxDecoration(
        color: comment.style == CommentStyle.box
            ? null
            : colors.surfaceContainerHighest,
        border: comment.style == CommentStyle.box
            ? Border.all(color: colors.outline)
            : null,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text.rich(markupSpan(comment.text, style)),
    );
  }
}

class _ChordLyricLine extends StatelessWidget {
  const _ChordLyricLine({
    required this.line,
    required this.formatter,
    required this.lyricStyle,
    required this.chordStyle,
  });

  final LyricLine line;
  final ChordFormatter formatter;
  final TextStyle lyricStyle;
  final TextStyle chordStyle;

  @override
  Widget build(BuildContext context) {
    final size = lyricStyle.fontSize ?? 14;
    // Where each piece starts in the text of the line, for taps (#381).
    final pieces = chordLinePieces(line, formatter);
    final plain = line.plainText;
    final starts = <int>[];
    var pos = 0;
    for (final piece in pieces) {
      final text = piece.text;
      final at = text.isEmpty ? -1 : plain.indexOf(text, pos);
      final start = at < 0 ? pos : at;
      starts.add(start);
      pos = start + text.length;
    }
    // A chord over a space: the word starts behind the root (#1379).
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    );
    double measureSpan(InlineSpan span) {
      painter.text = span;
      painter.layout();
      return painter.width;
    }

    double measure(String text, TextStyle style) =>
        measureSpan(TextSpan(text: text, style: style));

    final indents = [
      for (final piece in pieces)
        piece.root == null
            ? 0.0
            : math.max(
                measure(
                  piece.root!,
                  applyMarkupStyle(chordStyle, piece.chordMarkup),
                ),
                measure(piece.leadText, lyricStyle),
              ),
    ];
    // A word pulled apart by a chord: a hyphen in the gap behind the
    // syllable, where the gap has room for one (#1542).
    final hyphens = [
      for (final (i, piece) in pieces.indexed)
        piece.joinsNext &&
            piece.chordParts != null &&
            hyphenOffset(
                  pieceWidth:
                      chordPartsWidth(
                        piece.chordParts!,
                        applyMarkupStyle(chordStyle, piece.chordMarkup),
                        measure,
                      ) +
                      size * SongSpacing.chordGap,
                  textWidth:
                      indents[i] +
                      measureSpan(
                        TextSpan(
                          style: lyricStyle,
                          children: [
                            for (final run in piece.runs)
                              runSpan(run, lyricStyle, (s) => s, false),
                          ],
                        ),
                      ),
                  hyphenWidth: measure('-', lyricStyle),
                  padding: size * SongSpacing.hyphenMinPadding,
                ) !=
                null,
    ];
    painter.dispose();
    return Padding(
      padding: EdgeInsets.only(top: size * SongSpacing.chordLineTop),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          for (final (i, piece) in pieces.indexed)
            _piece(
              hyphens[i],
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ChordAt(starts[i], hasChord: piece.chord != null).wrap(
                    Padding(
                      padding: EdgeInsets.only(
                        right: piece.chord == null
                            ? 0
                            : size * SongSpacing.chordGap,
                      ),
                      child: ChordText(
                        piece.chordParts ?? const [ChordPart(' ')],
                        style: applyMarkupStyle(chordStyle, piece.chordMarkup),
                      ),
                    ),
                  ),
                  if (piece.runs.isEmpty)
                    _TextAt(starts[i]).wrap(Text(' ', style: lyricStyle))
                  else
                    _withHyphen(
                      hyphens[i],
                      _TextAt(starts[i]).wrap(
                        Padding(
                          padding: EdgeInsets.only(left: indents[i]),
                          child: _TextAt(starts[i] + piece.leadText.length)
                              .wrap(
                                Text.rich(
                                  TextSpan(
                                    style: lyricStyle,
                                    children: [
                                      for (final run in piece.runs)
                                        runSpan(
                                          run,
                                          lyricStyle,
                                          (s) => s,
                                          false,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// A piece with a hyphen is as wide as its chord, so the hyphen sits in
  /// the middle of the gap behind the syllable.
  Widget _piece(bool hyphen, Widget column) =>
      hyphen ? IntrinsicWidth(child: column) : column;

  /// [syllable] followed by a hyphen centred in the rest of its piece, as
  /// wide as the chord above (#1542): `wür - dig`.
  Widget _withHyphen(bool hyphen, Widget syllable) => hyphen
      ? Row(
          children: [
            syllable,
            Expanded(
              child: Center(child: Text('-', style: lyricStyle)),
            ),
          ],
        )
      : syllable;
}

/// Lines of stacked verses (#521): the chords once, then a row per verse,
/// numbered, with its words in columns under the chords. The columns wrap
/// together, so every verse stays under its chords. Verses without chords
/// follow with their text in one piece.
class _StackedLines extends StatelessWidget {
  const _StackedLines({
    required this.line,
    required this.formatter,
    required this.lyricsOnly,
    required this.lyricStyle,
    required this.chordStyle,
    required this.labelColor,
    required this.markRow,
  });

  final StackedLine line;
  final ChordFormatter formatter;
  final bool lyricsOnly;
  final TextStyle lyricStyle;
  final TextStyle chordStyle;
  final Color? labelColor;

  /// Marks a row's widget as the line of its verse (annotations, taps).
  final Widget Function(StackedRow row, Widget child) markRow;

  @override
  Widget build(BuildContext context) {
    final size = lyricStyle.fontSize ?? 14;
    final labelStyle = lyricStyle.copyWith(
      color: labelColor,
      fontWeight: FontWeight.bold,
    );
    Widget label(StackedRow row) => markRow(
      row,
      SizedBox(
        width: size * SongSpacing.stackedLabel,
        child: Text('${row.verse}.', style: labelStyle, softWrap: false),
      ),
    );
    Widget text(String raw) => raw.isEmpty
        ? Text(' ', style: lyricStyle)
        : Text.rich(markupSpan(raw, lyricStyle));
    Widget plainRow(StackedRow row) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        label(row),
        SizedBox(width: size * SongSpacing.stackedLabelGap),
        Expanded(child: text(row.line.text)),
      ],
    );

    if (lyricsOnly) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final row in line.rows) plainRow(row)],
      );
    }
    final chorded = [
      for (final row in line.rows)
        if (row.cells != null) row,
    ];
    return Padding(
      padding: EdgeInsets.only(top: size * SongSpacing.chordLineTop),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // As high as the chords.
                  ChordText(const [ChordPart(' ')], style: chordStyle),
                  for (final row in chorded) label(row),
                ],
              ),
              SizedBox(width: size * SongSpacing.stackedLabelGap),
              Expanded(
                child: Wrap(
                  children: [
                    for (final i in stackedColumns(line))
                      _column(size, chorded.any((r) => r.splitsWord(i)), [
                        _chord(i, labelStyle),
                        for (final row in chorded)
                          row.splitsWord(i)
                              ? _syllable(text(row.cells![i]), size)
                              : text(row.cells![i]),
                      ]),
                  ],
                ),
              ),
            ],
          ),
          for (final row in line.rows)
            if (row.cells == null) plainRow(row),
        ],
      ),
    );
  }

  /// A column of cells; with a split word as wide as its widest cell, so
  /// the hyphen sits in the middle of the gap.
  Widget _column(double size, bool hyphens, List<Widget> children) {
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: hyphens
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.start,
      children: children,
    );
    return hyphens ? IntrinsicWidth(child: column) : column;
  }

  /// A syllable followed by a hyphen in the rest of its column (#532):
  /// `A  -  mazing` when another verse makes the column wider.
  Widget _syllable(Widget text, double size) => Row(
    children: [
      text,
      Expanded(
        child: Align(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: size * SongSpacing.stackedHyphenPadding,
            ),
            child: Text('-', style: lyricStyle),
          ),
        ),
      ),
    ],
  );

  /// The chord of column [i]; one only some verses have in parentheses
  /// with their numbers below it, in the style of the row numbers (#1913).
  Widget _chord(int i, TextStyle labelStyle) {
    final chord = line.chords[i];
    if (chord == null) {
      return ChordText(const [ChordPart(' ')], style: chordStyle);
    }
    final size = lyricStyle.fontSize ?? 14;
    final style = applyMarkupStyle(chordStyle, chordMarkupStyle(chord));
    final text = ChordText(stackedChordParts(line, i, formatter), style: style);
    final mark = stackedChordMark(line, i);
    final chordSize = style.fontSize ?? size;
    return Padding(
      padding: EdgeInsets.only(right: size * SongSpacing.chordGap),
      child: mark == null
          ? text
          : Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                text,
                Transform.translate(
                  offset: Offset(0, chordSize * SongSpacing.stackedMarkDrop),
                  child: Text(
                    mark,
                    style: stackedMarkStyle(style, labelStyle.color),
                    softWrap: false,
                  ),
                ),
              ],
            ),
    );
  }
}

/// A tap on the rendered song: the [element] (line, section, delegated
/// environment) and, where known, the index of the tapped character in
/// the text of the line without chords and markup ([textIndex]) and
/// whether the chord above it was tapped ([onChord]).
class SourceTap {
  const SourceTap(this.element, {this.textIndex, this.onChord = false});

  final Object element;
  final int? textIndex;
  final bool onChord;
}

/// Marks text that starts at [start] of its line's text, for taps.
class _TextAt {
  const _TextAt(this.start);

  final int start;

  Widget wrap(Widget child) => MetaData(metaData: this, child: child);
}

/// Marks the chord above the text that starts at [start].
class _ChordAt {
  const _ChordAt(this.start, {required this.hasChord});

  final int start;
  final bool hasChord;

  Widget wrap(Widget child) => MetaData(metaData: this, child: child);
}

/// [block], tappable for [SongRenderOptions.onRoleTap] and framed when it
/// has the [SongRenderOptions.framedRole]. Only sections and the labels of
/// repeated choruses have a role of their own.
Widget _roleTarget(SongBlock block, SongRenderOptions options, Widget child) {
  final onTap = options.onRoleTap;
  final framed = options.framedRole;
  final hasRole = block.section != null || block.isRecallLabel;
  if (!hasRole || (onTap == null && framed == null)) return child;
  final role = block.role;
  // Full width, so the frame and the tap target span the column; the block
  // itself keeps its own width (a tinted section is not stretched).
  Widget result = SizedBox(
    width: double.infinity,
    child: Align(alignment: AlignmentDirectional.topStart, child: child),
  );
  if (framed == role) {
    final content = result;
    result = Builder(
      builder: (context) => CustomPaint(
        key: const ValueKey('framed-section'),
        foregroundPainter: _FramePainter(
          color: Theme.of(context).colorScheme.primary,
          gap: options.fontSize * SongSpacing.blockGap,
        ),
        child: content,
      ),
    );
  }
  if (onTap != null) {
    result = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        key: ValueKey(('role-target', role)),
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(role),
        child: result,
      ),
    );
  }
  return result;
}

/// A frame around a block, outside its content and above the gap below it;
/// it paints only, so the layout stays.
class _FramePainter extends CustomPainter {
  const _FramePainter({required this.color, required this.gap});

  final Color color;

  /// Space below the block (its bottom padding), left out of the frame.
  final double gap;

  static const _outset = 4.0;
  static const _width = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    final bottom = math.max(0.0, size.height - gap) + _outset;
    final rect = Rect.fromLTRB(
      -_outset,
      -_outset,
      size.width + _outset,
      bottom,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(8)),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = _width,
    );
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.color != color || old.gap != gap;
}

/// [child], tappable as [element] when [onTap] is set.
Widget _tappable(
  ValueChanged<SourceTap>? onTap,
  Object? element,
  Widget child,
) {
  if (onTap == null || element == null) return child;
  return Builder(
    builder: (context) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) {
        final box = context.findRenderObject();
        onTap(
          box is RenderBox
              ? _tapAt(element, box, details.globalPosition)
              : SourceTap(element),
        );
      },
      child: child,
    ),
  );
}

/// The character under [global] in the line rendered by [box].
SourceTap _tapAt(Object element, RenderBox box, Offset global) {
  final result = BoxHitTestResult();
  box.hitTest(result, position: box.globalToLocal(global));
  RenderParagraph? paragraph;
  for (final entry in result.path) {
    final target = entry.target;
    if (target is RenderParagraph) {
      paragraph ??= target;
    } else if (target is RenderMetaData) {
      switch (target.metaData) {
        case _ChordAt(:final start, :final hasChord):
          return SourceTap(element, textIndex: start, onChord: hasChord);
        case _TextAt(:final start):
          final offset = paragraph == null
              ? 0
              : paragraph
                    .getPositionForOffset(paragraph.globalToLocal(global))
                    .offset;
          return SourceTap(element, textIndex: start + offset);
      }
    }
  }
  return SourceTap(element);
}

/// A place on the rendered song for the chord mode of the editor (#1865):
/// the source line number, the character of its text without chords and
/// markup, and whether a chord above it is meant, the [nth] one there.
typedef SongPlace = ({int line, int textIndex, bool onChord, int nth});

/// The chords and lyrics of one rendered line with their positions.
class _LineParts {
  _LineParts(this.line);

  final int line;
  final texts = <({int start, RenderParagraph paragraph, Rect rect})>[];
  final chords = <({int start, int nth, Rect rect})>[];
}

List<_LineParts> _collectParts(RenderBox body) {
  final lines = <_LineParts>[];
  Rect rectOf(RenderBox box) => MatrixUtils.transformRect(
    box.getTransformTo(body),
    Offset.zero & box.size,
  );
  void visit(RenderObject o, _LineParts? line, int? textStart) {
    if (o is RenderMetaData) {
      switch (o.metaData) {
        case final LineMark mark:
          line = _LineParts(mark.line);
          lines.add(line);
        case _ChordAt(:final start, :final hasChord):
          if (hasChord && line != null) {
            line.chords.add((
              start: start,
              nth: line.chords.where((c) => c.start == start).length,
              rect: rectOf(o),
            ));
          }
          return;
        case _TextAt(:final start):
          textStart = start;
      }
    } else if (o is RenderParagraph && line != null && textStart != null) {
      line.texts.add((start: textStart, paragraph: o, rect: rectOf(o)));
      return;
    }
    o.visitChildren((child) => visit(child, line, textStart));
  }

  visit(body, null, null);
  return lines;
}

/// The place at [point] (in the coordinates of [body], the rendered
/// [SongBody]): the chord there, else the nearest letter; right of the
/// last word, the end of the line. Null when the nearest line is more than
/// [reach] above or below.
SongPlace? songPlaceAt(
  RenderBox body,
  Offset point, {
  double reach = double.infinity,
}) {
  final lines = _collectParts(body);
  for (final line in lines) {
    for (final chord in line.chords) {
      if (chord.rect.inflate(4).contains(point)) {
        return (
          line: line.line,
          textIndex: chord.start,
          onChord: true,
          nth: chord.nth,
        );
      }
    }
  }
  SongPlace? place;
  var best = double.infinity;
  for (final line in lines) {
    for (final (i, text) in line.texts.indexed) {
      final rect = text.rect;
      // The room of the chords above belongs to the words below them.
      final above = rect.top - (line.chords.isEmpty ? 0 : rect.height);
      final dy = math.max(
        0.0,
        math.max(above - point.dy, point.dy - rect.bottom),
      );
      final dx = math.max(
        0.0,
        math.max(rect.left - point.dx, point.dx - rect.right),
      );
      if (dy > reach || dy * 1000 + dx >= best) continue;
      best = dy * 1000 + dx;
      final paragraph = text.paragraph;
      final length = paragraph.text.toPlainText().length;
      final local = Offset(point.dx - rect.left, rect.height / 2);
      var index = paragraph.getPositionForOffset(local).offset;
      // The letter under the point, not the nearest gap between letters.
      if (index > 0 &&
          paragraph
                  .getOffsetForCaret(TextPosition(offset: index), Rect.zero)
                  .dx >
              local.dx) {
        index--;
      }
      final last = i == line.texts.length - 1;
      if (!last || dx < rect.height / 2) index = math.min(index, length - 1);
      place = (
        line: line.line,
        textIndex: text.start + math.max(0, index),
        onChord: false,
        nth: 0,
      );
    }
  }
  return place;
}

/// Where [body] shows the characters from [start] to [end] of the source
/// line number [line], or the [nth] chord above [start] when [chord]; a
/// repeated chorus shows them more than once. An empty range is a narrow
/// mark.
List<Rect> songPlaceRects(
  RenderBox body, {
  required int line,
  required int start,
  required int end,
  required bool chord,
  int nth = 0,
}) {
  final rects = <Rect>[];
  for (final parts in _collectParts(body)) {
    if (parts.line != line) continue;
    if (chord) {
      for (final c in parts.chords) {
        if (c.start == start && c.nth == nth) rects.add(c.rect);
      }
      continue;
    }
    for (final (i, text) in parts.texts.indexed) {
      final length = text.paragraph.text.toPlainText().length;
      final from = start - text.start;
      final to = end - text.start;
      if (start == end && from >= 0 && from <= length) {
        // At the end of a piece the next one starts there too.
        if (from == length && i < parts.texts.length - 1) continue;
        final x = text.paragraph
            .getOffsetForCaret(TextPosition(offset: from), Rect.zero)
            .dx;
        rects.add(
          Rect.fromLTWH(text.rect.left + x, text.rect.top, 8, text.rect.height),
        );
      } else if (from < length && to > 0) {
        for (final box in text.paragraph.getBoxesForSelection(
          TextSelection(
            baseOffset: math.max(0, from),
            extentOffset: math.min(to, length),
          ),
        )) {
          rects.add(box.toRect().shift(text.rect.topLeft));
        }
      }
    }
  }
  return rects;
}
