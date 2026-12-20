import 'package:chordpro/chordpro.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../render/line_marks.dart';
import '../render/song_header.dart';
import '../render/song_view.dart';
import '../widgets/key_picker.dart';

/// The live preview next to (or behind a tab of) the ChordPro editor
/// (ADR-0003). Tapping a line or section shows its source in the editor.
///
/// A key picker above it shows the song in another key (#1402), e.g. to
/// compare it with the key the band plays; the source is not changed.
///
/// It follows the cursor (#1861): the line of [cursorLine] is marked and
/// scrolled into view when it is not visible.
class SongEditorPreview extends ConsumerStatefulWidget {
  const SongEditorPreview({
    super.key,
    required this.song,
    required this.onTap,
    required this.cursorLine,
    this.transpose = 0,
    this.onTransposeChanged,
  });

  final Song song;

  /// A line or section was tapped: the editor shows its source.
  final ValueChanged<SourceTap> onTap;

  /// The source line of the editor's cursor; null without a cursor.
  final ValueListenable<int?> cursorLine;

  /// Semitones the preview is transposed by (−5 … +6); view only.
  final int transpose;

  /// A key was chosen; without it, no key picker is shown.
  final ValueChanged<int>? onTransposeChanged;

  @override
  ConsumerState<SongEditorPreview> createState() => _SongEditorPreviewState();
}

class _SongEditorPreviewState extends ConsumerState<SongEditorPreview> {
  final _scroll = ScrollController();
  final _viewKey = GlobalKey();
  final _bodyKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    widget.cursorLine.addListener(_follow);
    _follow();
  }

  @override
  void didUpdateWidget(SongEditorPreview old) {
    super.didUpdateWidget(old);
    if (old.cursorLine != widget.cursorLine) {
      old.cursorLine.removeListener(_follow);
      widget.cursorLine.addListener(_follow);
    }
    // The preview shows the text a moment later than the editor.
    if (old.song != widget.song) _follow();
  }

  @override
  void dispose() {
    widget.cursorLine.removeListener(_follow);
    _scroll.dispose();
    super.dispose();
  }

  /// Brings the cursor's line into view once it is laid out.
  void _follow() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _reveal() {
    final cursor = widget.cursorLine.value;
    final body = _bodyKey.currentContext?.findRenderObject();
    final view = _viewKey.currentContext?.findRenderObject();
    if (!mounted ||
        cursor == null ||
        body == null ||
        view is! RenderBox ||
        !view.hasSize ||
        !_scroll.hasClients) {
      return;
    }
    final lines = collectLines(body, view);
    // Directives and empty lines are not shown: the shown line before them.
    int? shown;
    for (final l in lines) {
      final line = l.mark.line;
      if (line <= cursor && (shown == null || line > shown)) shown = line;
    }
    if (shown == null) return _scrollTo(0);
    final rects = [
      for (final l in lines)
        if (l.mark.line == shown) l.rect,
    ];
    // A repeated chorus shows the line more than once: one is enough.
    final height = view.size.height;
    if (rects.any((r) => r.top >= 0 && r.bottom <= height)) return;
    _scrollTo(_scroll.offset + rects.first.top - height / 3);
  }

  void _scrollTo(double offset) {
    final position = _scroll.position;
    final target = offset.clamp(0.0, position.maxScrollExtent);
    if ((target - position.pixels).abs() < 1) return;
    _scroll.animateTo(
      target,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final SongEditorPreview(:song, :onTap, :transpose, :onTransposeChanged) =
        widget;
    final l10n = AppLocalizations.of(context);
    final (notation, fontSize, style, superscript) = ref.watch(
      settingsProvider.select(
        (s) => (s.notation, s.fontSize, s.chordStyle, s.chordSuperscript),
      ),
    );
    final formatter = ChordFormatter.forSong(
      song,
      transpose: transpose,
      notation: notation,
      style: style,
      superscript: superscript,
    );
    return SingleChildScrollView(
      key: _viewKey,
      controller: _scroll,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (onTransposeChanged case final onChanged?) ...[
            KeyPicker(
              key: const ValueKey('editor-preview-key'),
              // The key the song starts in, as the song view shows it.
              baseKey: song.key?.transpose(song.leadingTranspose),
              transpose: transpose,
              notation: notation,
              tooltip: l10n.keyPickerPreview,
              onChanged: onChanged,
            ),
            const SizedBox(height: 16),
          ],
          SongHeader(
            title: song.title ?? l10n.untitled,
            artist: song.artist,
            song: song,
            formatter: formatter,
          ),
          const SizedBox(height: 16),
          CustomPaint(
            foregroundPainter: _CursorLinePainter(
              bodyKey: _bodyKey,
              line: widget.cursorLine,
              color: Theme.of(context).colorScheme.primary,
            ),
            child: SongBody(
              key: _bodyKey,
              song: song,
              options: SongRenderOptions(
                formatter: formatter,
                fontSize: fontSize,
                onElementTap: (tap) {
                  // On narrow screens, switch to the editor tab first.
                  DefaultTabController.maybeOf(context)?.index = 0;
                  onTap(tap);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Marks the line of the editor's cursor. It reads the positions from the
/// laid-out lines when it paints, so it is right after every resize.
class _CursorLinePainter extends CustomPainter {
  _CursorLinePainter({
    required this.bodyKey,
    required this.line,
    required this.color,
  }) : super(repaint: line);

  final GlobalKey bodyKey;
  final ValueListenable<int?> line;
  final Color color;

  static const _outset = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final body = bodyKey.currentContext?.findRenderObject();
    if (line.value == null || body is! RenderBox || !body.hasSize) return;
    for (final l in collectLines(body, body)) {
      if (l.mark.line != line.value) continue;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          l.rect.inflate(_outset),
          const Radius.circular(4),
        ),
        Paint()..color = color.withValues(alpha: 0.1),
      );
    }
  }

  @override
  bool shouldRepaint(_CursorLinePainter old) => true;
}
