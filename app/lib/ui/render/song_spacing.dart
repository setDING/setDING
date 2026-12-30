import '../../settings/song_display.dart';

/// Spacing of the rendered song, in units of the font size. The widgets
/// (song_view.dart), the layout measurement (song_layout.dart) and the song
/// PDF (song_pdf.dart, ADR-0074) all use these values, so measured heights
/// match the rendered ones and a change reaches the paper too.
abstract final class SongSpacing {
  /// Space below every block (section, notes card, chorus label).
  static const blockGap = 0.8;

  /// Height of an empty line.
  static const emptyLine = 0.6;

  /// Space above a line with chords, and between a chord and the next one.
  static const chordLineTop = 0.1;
  static const chordGap = 0.35;

  /// Stacked verses (#521): width of the column of verse numbers in front
  /// of the rows, and the gap after it (in units of the lyrics size).
  static const stackedLabel = 1.6;
  static const stackedLabelGap = 0.3;

  /// Stacked verses: space on each side of the hyphen between the syllables
  /// of a word split by a chord (#532).
  static const stackedHyphenPadding = 0.2;

  /// Stacked lines: how far the verse numbers below a chord only some
  /// verses have, `(A/C#)₂.` (#1913), drop below the chord's baseline (in
  /// units of the chord size; their size is [stackedMarkScale]).
  static const stackedMarkDrop = 0.25;

  /// Line with chords: least space on each side of the hyphen between the
  /// syllables of a word pulled apart by a chord; a smaller gap stays
  /// empty (#1542).
  static const hyphenMinPadding = 0.1;

  /// Size of comments and notes relative to the lyrics.
  static const smallText = 0.85;

  /// Comment box: margin above and below, padding inside.
  static const commentMargin = 0.15;
  static const commentPaddingVertical = 0.1;
  static const commentPaddingHorizontal = 0.4;

  /// Notes card: padding, icon and the gap after it.
  static const notesPadding = 0.5;
  static const notesIcon = 1.0;
  static const notesIconGap = 0.4;

  /// Icon of the label of a repeated chorus.
  static const recallIcon = 0.9;

  /// Gap after the icon of a chorus label or a placeholder.
  static const iconGap = 0.3;

  /// Space above and below a chord diagram, an image or a placeholder.
  static const lineItemPadding = 0.15;

  /// Space below the chord diagrams of the song.
  static const diagramsBlockGap = 0.2;

  /// Padding inside a tinted section (ADR-0033): left and right, top and
  /// bottom.
  static const tintPaddingHorizontal = 0.3;
  static const tintPaddingVertical = 0.15;

  /// Opacity of the tint of a section on light and on dark backgrounds.
  static const tintAlphaLight = 0.08;
  static const tintAlphaDark = 0.12;

  /// Space left of the content of a section in [style] (bar, indent and
  /// tint padding), per unit of font size.
  static double sectionLeft(SectionStyle style) =>
      style.leftUnits + (style.tint ? tintPaddingHorizontal : 0);

  /// Space right of the content of a section in [style].
  static double sectionRight(SectionStyle style) =>
      style.tint ? tintPaddingHorizontal : 0;

  /// Space above and below the content of a section in [style].
  static double sectionVertical(SectionStyle style) =>
      style.tint ? 2 * tintPaddingVertical : 0;
}
