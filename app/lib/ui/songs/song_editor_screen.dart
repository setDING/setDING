import 'dart:async';

import 'package:chordpro/chordpro.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database.dart' show SongDraft;
import '../../data/song_drafts.dart';
import '../../data/song_providers.dart';
import '../../data/song_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../render/song_view.dart';
import '../introduction/introduction.dart';
import '../widgets/dialogs.dart';
import '../widgets/docs_link.dart';
import 'auto_close_formatter.dart';
import 'chord_mode.dart';
import 'chordpro_editing_controller.dart';
import 'copy_chords_dialog.dart';
import 'chordpro_problem_text.dart';
import 'editor_autocomplete.dart';
import 'editor_problem_list.dart';
import 'editor_problems.dart';
import 'editor_search.dart';
import 'editor_outline_panel.dart';
import 'editor_settings_panel.dart';
import 'editor_start.dart';
import 'editor_toolbar.dart';
import 'line_number_gutter.dart';
import 'section_backgrounds.dart';
import 'selection_drag.dart';
import 'song_details_dialog.dart';
import 'song_editor_hints.dart';
import 'song_editor_preview.dart';
import 'song_editor_save_button.dart';
import 'transpose_dialog.dart';

export 'song_editor_hints.dart';

const newSongTemplate = '''{title: }
{artist: }
{key: }

{start_of_verse}
[C]
{end_of_verse}

{start_of_chorus}
[F]
{end_of_chorus}
''';

/// Font of the ChordPro editor and its line numbers, in the size of the
/// settings (#1891).
TextStyle editorTextStyle(double fontSize) =>
    TextStyle(fontFamily: 'monospace', fontSize: fontSize, height: 1.4);

/// Text editor for the ChordPro source with live preview (ADR-0003).
/// Delay before the preview follows the text.
const editorPreviewDelay = Duration(milliseconds: 200);

/// Delay before unsaved text is kept as a draft on the device.
const editorDraftDelay = Duration(seconds: 1);

/// Choice in the dialog about problems in the source.
enum _ProblemAction { save, fix, edit }

/// What the panel on the right shows.
enum _EditorPanel { outline, problems, settings }

class SongEditorScreen extends ConsumerStatefulWidget {
  const SongEditorScreen({
    super.key,
    this.songId,
    this.initialSource,
    this.selectFirstProblem = false,
  });

  /// From this width on, the editor and the preview are side by side.
  static const sideBySideWidth = 900.0;

  /// From this size on (no phones, also not in landscape) the toolbar has
  /// its second row (#1973).
  static const commandRowSize = Size(600, 480);

  /// Null for a new song.
  final String? songId;
  final String? initialSource;

  /// Select the first ChordPro problem when the editor opens (#314).
  final bool selectFirstProblem;

  /// The editor that is open, asked by [mayLeaveOpenEditor].
  static _SongEditorScreenState? _open;

  /// Whether the open editor may be left, e.g. by the browser's back
  /// button, which does not ask the editor's [PopScope] (ADR-0065): asks to
  /// discard unsaved changes.
  static Future<bool> mayLeaveOpenEditor() async =>
      await _open?._mayLeave() ?? true;

  @override
  ConsumerState<SongEditorScreen> createState() => _SongEditorScreenState();
}

class _SongEditorScreenState extends ConsumerState<SongEditorScreen> {
  late final ChordProEditingController _controller;

  /// The text as it was last saved (or opened).
  late String _saved;

  /// The edited song; null until a new song is saved the first time.
  late String? _songId = widget.songId;
  late Song _preview;
  final _focus = FocusNode();
  final _fieldKey = GlobalKey();
  final _scaffold = GlobalKey<ScaffoldState>();
  var _panel = _EditorPanel.outline;
  final _scroll = ScrollController();
  final _undo = UndoHistoryController();

  @override
  void initState() {
    super.initState();
    SongEditorScreen._open = this;
    _saved = widget.initialSource ?? '';
    _controller = ChordProEditingController(text: _saved);
    // The undo history starts with the first valid selection: now, so that
    // undo leads back to the text as opened, also when the first change is a
    // command and nobody tapped the text before (#1868, #1985).
    _controller.startAtTop();
    _preview = _parse(_saved);
    _previewSource = _saved;
    _controller.addListener(_onChanged);
    _focus.addListener(_onFocus);
    // The first time on this device: how ChordPro works (ADR-0076).
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      unawaited(offerFirstVisitHint(context, ref, FirstVisitHint.editor));
      await _offerDraft();
    });
    // The system may end the app in the background without a warning.
    _lifecycle = AppLifecycleListener(onHide: _storeDraft);
    if (widget.selectFirstProblem) {
      final first = validateChordPro(_saved).firstOrNull;
      if (first != null) {
        _controller.selection = TextSelection(
          baseOffset: first.start,
          extentOffset: first.end,
        );
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _focus.requestFocus();
        });
      }
    }
  }

  /// Tapping the very start of the text does not move the cursor.
  void _onFocus() {
    if (_focus.hasFocus) _controller.cursorPlaced = true;
  }

  /// Source of [_preview].
  late String _previewSource;

  /// The preview shows the song transposed by these semitones (#1402):
  /// only while the editor is open, the source stays as written.
  int _previewTranspose = 0;
  Timer? _previewDebounce;

  /// The controller also notifies on cursor and selection moves; the
  /// preview is parsed again only when the text changed, shortly after the
  /// last keystroke.
  void _onChanged() {
    final sel = _controller.placedSelection;
    _cursorLine.value = sel.isValid
        ? '\n'
              .allMatches(_controller.text.substring(0, sel.extentOffset))
              .length
        : null;
    _unsaved.value = _dirty;
    _scheduleDraft();
    _checkPaste();
    if (_controller.text == _previewSource) {
      _previewDebounce?.cancel();
      return;
    }
    _previewDebounce?.cancel();
    _previewDebounce = Timer(editorPreviewDelay, () {
      if (mounted) _refreshPreview();
    });
  }

  /// Shows the text in the preview now. The selected place of the chord mode
  /// is one in the text shown, so a change of the text ends it.
  void _refreshPreview({ChordSpot? spot}) {
    _previewDebounce?.cancel();
    final source = _controller.text;
    setState(() {
      if (source != _previewSource) {
        _previewSource = source;
        _preview = _parse(source);
      }
      _chordSpot = spot;
    });
  }

  /// Taps in the preview set and change chords instead of showing their
  /// source (#1865).
  bool _chordMode = false;
  ChordSpot? _chordSpot;

  void _toggleChordMode() {
    _chordMode = !_chordMode;
    _refreshPreview();
  }

  void _selectChordSpot(ChordSpot? spot) {
    // Typed a moment ago: the tap was on the text before.
    if (_controller.text != _previewSource) return _refreshPreview();
    setState(() => _chordSpot = spot);
    // The cursor shows the place in the text too.
    if (spot != null) {
      _controller.selection = TextSelection.collapsed(offset: spot.end);
    }
  }

  /// Takes over a change of one chord, as one step to undo.
  void _editChord((String, ChordSpot)? Function(String text) change) {
    if (_controller.text != _previewSource) return _refreshPreview();
    final changed = change(_controller.text);
    if (changed == null) return;
    final (text, spot) = changed;
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: spot.end),
    );
    _refreshPreview(spot: spot);
  }

  (String, ChordSpot)? _nudgeChord(
    String text,
    ChordSpot spot, {
    required bool right,
  }) {
    // A place inside the brackets means this chord, not one next to it.
    final inside = spot.start + 1;
    final edit = moveChords(text, inside, inside, right: right);
    if (edit == null) return null;
    final start = edit.base - 1;
    return (edit.text, ChordSpot(start, start + spot.end - spot.start));
  }

  late final AppLifecycleListener _lifecycle;

  /// Read once: drafts are also written while the editor closes.
  late final SongRepository _drafts = ref.read(songRepositoryProvider);
  Timer? _draftDebounce;

  /// The stored draft was looked up; before, it must not be overwritten.
  bool _draftChecked = false;

  /// The text in the stored draft; null without one.
  String? _draftText;

  /// Draft changes run one after the other, so that a late write cannot
  /// bring back a draft that saving just removed.
  Future<void> _draftQueue = Future.value();

  void _scheduleDraft() {
    if (!_draftChecked || _controller.text == (_draftText ?? _saved)) return;
    _draftDebounce?.cancel();
    _draftDebounce = Timer(editorDraftDelay, _storeDraft);
  }

  /// Keeps the unsaved text on this device, or removes the draft when there
  /// is nothing unsaved (any more).
  void _storeDraft() {
    _draftDebounce?.cancel();
    if (!_draftChecked) return;
    final text = _dirty && !_leaving ? _controller.text : null;
    if (text == _draftText) return;
    _draftText = text;
    final (songId, base) = (_songId, _saved);
    _queueDraft(
      () => text == null
          ? _drafts.deleteDraft(songId)
          : _drafts.saveDraft(songId, source: text, baseSource: base),
    );
  }

  void _queueDraft(Future<void> Function() change) {
    _draftQueue = _draftQueue.then((_) => change()).catchError((Object e) {
      // The draft is a safety net: editing and saving go on without it.
      debugPrint('Draft not stored: $e');
    });
  }

  /// Offers the text that was not saved when the editor was last open.
  Future<void> _offerDraft() async {
    SongDraft? draft;
    try {
      draft = await _drafts.getDraft(_songId);
    } on Exception catch (e) {
      debugPrint('Draft not read: $e');
    }
    if (!mounted) return;
    if (draft != null && draft.source != _saved) {
      final l10n = AppLocalizations.of(context);
      final changed = _songId != null && draft.baseSource != _saved;
      final restore = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(l10n.draftTitle),
            content: Text(
              changed ? l10n.draftMessageChanged : l10n.draftMessage,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.discard),
              ),
              FilledButton(
                autofocus: true,
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.restore),
              ),
            ],
          ),
        ),
      );
      if (!mounted) return;
      if (restore ?? false) {
        _controller.value = TextEditingValue(
          text: draft.source,
          selection: TextSelection.collapsed(offset: draft.source.length),
        );
        _focus.requestFocus();
      }
    }
    _draftChecked = true;
    _draftText = draft?.source;
    _storeDraft();
  }

  /// Text before the last change, to recognise pasted text.
  late String _lastText = _saved;

  /// Offers to convert pasted chords-over-lyrics text to ChordPro (#362).
  void _checkPaste() {
    final before = _lastText;
    final after = _controller.text;
    if (after == before) return;
    _lastText = after;
    if (after.length - before.length < 8) return;
    var prefix = 0;
    final shorter = before.length;
    while (prefix < shorter && before[prefix] == after[prefix]) {
      prefix++;
    }
    var suffix = 0;
    while (suffix < shorter - prefix &&
        before[before.length - 1 - suffix] ==
            after[after.length - 1 - suffix]) {
      suffix++;
    }
    final inserted = after.substring(prefix, after.length - suffix);
    if (!inserted.contains('\n') || !looksLikeChordsOverLyrics(inserted)) {
      return;
    }
    final start = prefix;
    final end = after.length - suffix;
    final l10n = AppLocalizations.of(context);
    showMessageWithAction(
      context,
      l10n.pastedChordsOverLyrics,
      actionLabel: l10n.convert,
      onAction: () {
        // Only if the text is still as pasted.
        if (!mounted || _controller.text != after) return;
        final edit = convertChordsOverLyricsIn(after, start, end);
        if (edit == null) return;
        _controller.value = TextEditingValue(
          text: edit.text,
          selection: TextSelection(
            baseOffset: edit.base,
            extentOffset: edit.extent,
          ),
        );
      },
    );
  }

  Song _parse(String source) =>
      parseChordPro(source, selectors: ref.read(settingsProvider).selectors);

  @override
  void dispose() {
    if (SongEditorScreen._open == this) SongEditorScreen._open = null;
    _previewDebounce?.cancel();
    _storeDraft();
    _lifecycle.dispose();
    _controller.dispose();
    _cursorLine.dispose();
    _unsaved.dispose();
    _wasSaved.dispose();
    _focus.dispose();
    _scroll.dispose();
    _undo.dispose();
    super.dispose();
  }

  /// A new song without any text has nothing to lose.
  bool get _dirty =>
      _controller.text != _saved && !(_songId == null && _isBlank);

  bool get _isBlank => _controller.text.trim().isEmpty;

  /// Starts a new song with the text of the clipboard (#1868).
  Future<void> _startWithClipboard() async {
    String? text;
    try {
      text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    } on Exception catch (e) {
      // E.g. a browser that does not let the page read it.
      debugPrint('Clipboard not read: $e');
    }
    if (!mounted || !_isBlank) return;
    final song = songFromText(text ?? '');
    if (song.isEmpty) {
      showMessage(context, AppLocalizations.of(context).editorStartNoText);
      _focus.requestFocus();
      return;
    }
    _start(song);
  }

  /// The template is no change of the author, so leaving does not ask.
  void _startWithTemplate() {
    _saved = newSongTemplate;
    _start(newSongTemplate);
  }

  /// Puts [source] in with the cursor where the title belongs.
  void _start(String source) {
    const title = '{title: }';
    final cursor = source.startsWith(title) ? title.length - 1 : 0;
    _lastText = source;
    _applyEdit(SourceEdit(source, cursor, cursor));
  }

  /// [_dirty] for the save button; notifies only when it flips, not on
  /// every controller notification (cursor, search matches).
  final _unsaved = ValueNotifier(false);

  /// The source line of the cursor, which the preview follows (#1861).
  final _cursorLine = ValueNotifier<int?>(null);

  /// The song was saved at least once since the editor opened.
  final _wasSaved = ValueNotifier(false);

  bool _saving = false;

  /// Saves the song; the editor stays open (#1860).
  Future<void> _save() async {
    if (_saving) return;
    _saving = true;
    try {
      await _saveSong();
    } finally {
      _saving = false;
    }
  }

  Future<void> _saveSong() async {
    final repo = ref.read(songRepositoryProvider);
    final l10n = AppLocalizations.of(context);
    final source = _controller.text;
    final problems = _controller.problems;
    if (problems.isNotEmpty && !await _confirmProblems(problems)) return;
    final id = _songId;
    final stored = id == null ? null : await repo.getSong(id);
    if (!mounted) return;
    // Someone else's change came in with the sync while the editor was open.
    if (stored != null &&
        stored.chordproSource != _saved &&
        stored.chordproSource != source &&
        !await confirm(
          context,
          title: l10n.songChangedMeanwhileTitle,
          message: l10n.songChangedMeanwhileMessage,
          action: l10n.overwrite,
        )) {
      return;
    }
    if (stored == null) {
      // A new song, or one deleted in the meantime: the text is kept.
      final newId = await repo.createSong(source: source, title: l10n.untitled);
      _queueDraft(() => _drafts.deleteDraft(id));
      _draftText = null;
      _songId = newId;
    } else {
      await repo.updateSource(stored.id, source);
    }
    if (!mounted) return;
    setState(() => _saved = source);
    _wasSaved.value = true;
    _unsaved.value = _dirty;
    _storeDraft();
  }

  String _describeProblem(ChordProProblem problem) => chordProProblemText(
    AppLocalizations.of(context),
    problem,
    source: _controller.text,
    notation: ref.read(settingsProvider).notation,
  );

  /// Warns about problems in the source (#109). Returns whether to save
  /// anyway; otherwise the first problem is selected in the editor.
  Future<bool> _confirmProblems(List<ChordProProblem> problems) async {
    final l10n = AppLocalizations.of(context);
    const shown = 5;
    final fixable = problems.any(canFixChordProProblem);
    final action = await showDialog<_ProblemAction>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.warning_amber),
        title: Text(l10n.invalidChordProTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.invalidChordProMessage),
            const SizedBox(height: 8),
            for (final p in problems.take(shown))
              Text('• ${_describeProblem(p)}'),
            if (problems.length > shown)
              Text(l10n.moreProblems(problems.length - shown)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _ProblemAction.save),
            child: Text(l10n.saveAnyway),
          ),
          if (fixable)
            TextButton(
              onPressed: () => Navigator.pop(context, _ProblemAction.fix),
              child: Text(l10n.fixProblems),
            ),
          FilledButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, _ProblemAction.edit),
            child: Text(l10n.keepEditing),
          ),
        ],
      ),
    );
    if (action == _ProblemAction.save) return true;
    if (action == _ProblemAction.fix && mounted) {
      // Fixes what can be fixed and stays in the editor, so the author
      // sees the result in the text and the preview before saving (#309).
      _fixProblems();
      return false;
    }
    if (mounted) {
      final first = problems.first;
      _controller.selection = TextSelection(
        baseOffset: first.start,
        extentOffset: first.end,
      );
      _focus.requestFocus();
    }
    return false;
  }

  /// Inserts [snippet] around the selection. The label of a section is
  /// selected afterwards: typing replaces it, Enter or Tab goes on to the
  /// content ([leaveSectionStart], #1977).
  void _insert(EditorSnippet snippet) {
    final text = _controller.text;
    final sel = _controller.placedSelection;
    var start = sel.isValid ? sel.start : text.length;
    var end = sel.isValid ? sel.end : text.length;
    // A section wraps the whole lines the selection touches (#756).
    if (snippet.block &&
        end > start &&
        snippet.before.startsWith('{start_of_')) {
      if (text[end - 1] == '\n') end--;
      start = start == 0 ? 0 : text.lastIndexOf('\n', start - 1) + 1;
      final nl = text.indexOf('\n', end);
      end = end > start ? (nl < 0 ? text.length : nl) : end;
    }
    final selected = text.substring(start, end);
    var before = snippet.before;
    if (snippet.section case final type?) {
      final label = newSectionLabel(text, type, start);
      before = '{start_of_$type: label="$label"}\n';
    }
    var after = snippet.after;
    if (snippet.block) {
      // Blocks start on a line of their own.
      if (start > 0 && text[start - 1] != '\n') before = '\n$before';
      if (selected.endsWith('\n') && after.startsWith('\n')) {
        after = after.substring(1);
      }
      // No empty line after the block when a line break follows anyway.
      if (after.endsWith('\n') && end < text.length && text[end] == '\n') {
        after = after.substring(0, after.length - 1);
      } else if (after.isEmpty &&
          before.endsWith('\n') &&
          end < text.length &&
          text[end] == '\n') {
        before = before.substring(0, before.length - 1);
      }
    }
    final label = before.contains('{start_of_')
        ? RegExp('label="([^"]*)"').firstMatch(before)
        : null;
    _controller.value = TextEditingValue(
      text: text.replaceRange(start, end, '$before$selected$after'),
      selection: label == null
          ? TextSelection.collapsed(
              offset: start + before.length + selected.length,
            )
          : TextSelection(
              baseOffset: start + label.end - 1 - label.group(1)!.length,
              extentOffset: start + label.end - 1,
            ),
    );
    _focus.requestFocus();
  }

  /// Narrow screens: the preview is shown instead of the text. Wide ones
  /// show it next to the text ([editorPreviewProvider]).
  bool _previewOnly = false;

  void _togglePreview({required bool wide}) {
    if (wide) {
      unawaited(ref.read(editorPreviewProvider.notifier).toggle());
      return;
    }
    setState(() => _previewOnly = !_previewOnly);
    // Without the keyboard, the preview has the whole screen.
    _previewOnly ? _focus.unfocus() : _focus.requestFocus();
  }

  bool _searching = false;
  bool _replacing = false;
  bool _caseSensitive = false;

  /// Recreates the search bar, so Ctrl+F in an open bar takes the new
  /// selection and focuses the field again.
  int _searchGeneration = 0;

  /// Opens the search bar (#368), with the selected text of one line as
  /// the search text.
  void _openSearch({bool replace = false}) {
    setState(() {
      _searching = true;
      _replacing = replace;
      _searchGeneration++;
    });
  }

  void _closeSearch() {
    _controller.setSearchMatches(const [], null);
    setState(() => _searching = false);
    _focus.requestFocus();
  }

  String get _selectedQuery {
    final sel = _controller.placedSelection;
    if (!sel.isValid || sel.isCollapsed) return '';
    final selected = sel.textInside(_controller.text);
    return selected.contains('\n') ? '' : selected;
  }

  /// Moves the cursor to the source of [tap] in the preview (#372): its
  /// line and, where known, the tapped character (#381). The preview may
  /// lag a moment behind the text; the position is then clamped.
  void _jumpToSource(SourceTap tap) {
    if (_previewOnly) setState(() => _previewOnly = false);
    final line = sourceLineOf(tap.element);
    if (line == null) return;
    final text = _controller.text;
    var offset = 0;
    for (var i = 0; i < line; i++) {
      final nl = text.indexOf('\n', offset);
      if (nl < 0) break;
      offset = nl + 1;
    }
    if (tap.textIndex case final index?) {
      final lineEnd = text.indexOf('\n', offset);
      final source = text.substring(
        offset,
        lineEnd < 0 ? text.length : lineEnd,
      );
      offset += sourceColumn(source, index, atChord: tap.onChord);
    }
    // After the next frame, when on narrow screens the editor tab is
    // built again; with the focus, the editor scrolls to the cursor.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focus.requestFocus();
      _controller.selection = TextSelection.collapsed(
        offset: offset.clamp(0, _controller.text.length),
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// While a line or chord command changes the text.
  bool _running = false;

  /// Whether a command ran while its menu stayed open (#1973).
  bool _ranInMenu = false;

  void _menuCommand(EditorCommand command) {
    _ranInMenu = true;
    _run(command);
  }

  /// Gives the text its focus back once the menu is closed.
  void _focusAfterMenu() {
    if (!_ranInMenu || !mounted) return;
    _ranInMenu = false;
    _focus.requestFocus();
  }

  void _command(EditorCommand command) {
    _run(command);
    _focus.requestFocus();
  }

  /// Runs a line or chord command on the selection (#361).
  void _run(EditorCommand command) {
    final text = _controller.text;
    final sel = _controller.placedSelection;
    final base = sel.isValid ? sel.baseOffset : text.length;
    final extent = sel.isValid ? sel.extentOffset : text.length;
    final edit = switch (command) {
      EditorCommand.moveLinesUp => moveLines(text, base, extent, up: true),
      EditorCommand.moveLinesDown => moveLines(text, base, extent, up: false),
      EditorCommand.moveChordLeft || EditorCommand.nudgeChordLeft => moveChords(
        text,
        base,
        extent,
        right: false,
        fine: command == EditorCommand.nudgeChordLeft,
        tokens: _controller.tokens,
      ),
      EditorCommand.moveChordRight ||
      EditorCommand.nudgeChordRight => moveChords(
        text,
        base,
        extent,
        right: true,
        fine: command == EditorCommand.nudgeChordRight,
        tokens: _controller.tokens,
      ),
      EditorCommand.duplicateLines => duplicateLines(text, base, extent),
      EditorCommand.deleteLines => deleteLines(text, base, extent),
      EditorCommand.toggleComment => toggleComment(text, base, extent),
      EditorCommand.convertChordsOverLyrics => convertChordsOverLyricsIn(
        text,
        base,
        extent,
      ),
      EditorCommand.convertCcliGrids => convertCcliGridsIn(text, base, extent),
      EditorCommand.convertBarMarks => convertBarMarksIn(text, base, extent),
      EditorCommand.splitLongGridRows => splitLongGridRowsIn(
        text,
        base,
        extent,
      ),
      EditorCommand.convertCommentHeadings => convertCommentHeadingsIn(
        text,
        base,
        extent,
      ),
      EditorCommand.translateSectionLabels => translateSectionLabelsIn(
        text,
        base,
        extent,
      ),
    };
    if (edit != null) {
      _running = true;
      _controller.value = TextEditingValue(
        text: edit.text,
        selection: TextSelection(
          baseOffset: edit.base,
          extentOffset: edit.extent,
        ),
      );
      _running = false;
    }
  }

  void _openPanel(_EditorPanel panel) {
    setState(() => _panel = panel);
    _scaffold.currentState?.openEndDrawer();
  }

  /// Closes the panel and selects the place in the text, also when only the
  /// preview was shown.
  void _leavePanel(int start, int end) {
    _scaffold.currentState?.closeEndDrawer();
    if (_previewOnly) setState(() => _previewOnly = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focus.requestFocus();
      _controller.selection = TextSelection(
        baseOffset: start,
        extentOffset: end,
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Corrects the problems with a clear correction; the cursor goes to the
  /// line of the first one.
  void _fixProblems() {
    final text = _controller.text;
    final first = _controller.problems.where(canFixChordProProblem).firstOrNull;
    if (first == null) return;
    final lineStart = text.lastIndexOf('\n', first.start) + 1;
    _applyEdit(SourceEdit(fixChordProProblems(text), lineStart, lineStart));
  }

  /// Selects the label of the section at the cursor, or adds one (#1979).
  void _renameSection() {
    final sel = _controller.placedSelection;
    final edit = renameSection(
      _controller.text,
      sel.isValid ? sel.extentOffset : _controller.text.length,
    );
    if (edit == null) {
      showMessage(context, AppLocalizations.of(context).renameSectionNone);
      _focus.requestFocus();
      return;
    }
    if (_previewOnly) setState(() => _previewOnly = false);
    _applyEdit(edit);
  }

  /// Numbers the verses in order, with the song sequence (#1985). A band's
  /// own sequence (ADR-0025) is not in the text and stays as it is.
  void _renumberVerses() {
    final l10n = AppLocalizations.of(context);
    final sel = _controller.placedSelection;
    final result = renumberVerses(
      _controller.text,
      sel.isValid ? sel.extentOffset : _controller.text.length,
    );
    if (result != null) _applyEdit(result.edit);
    showMessage(context, switch (result) {
      null => l10n.renumberVersesNone,
      _ when result.moved && _songId != null => l10n.renumberVersesBands,
      _ => l10n.renumberVersesDone,
    });
    _focus.requestFocus();
  }

  /// Takes the chords of a section over to others (#1866).
  Future<void> _copyChords() async {
    final text = _controller.text;
    final l10n = AppLocalizations.of(context);
    if (!canCopyChords(text)) return showMessage(context, l10n.copyChordsNone);
    final sel = _controller.placedSelection;
    final edit = await askCopyChords(
      context,
      text,
      cursor: sel.isValid ? sel.extentOffset : 0,
    );
    if (!mounted || edit == null) return;
    _applyEdit(edit);
  }

  /// Transposes the chords in the text for good (#1869). A key chosen in
  /// the preview is the suggestion.
  Future<void> _transposeText() async {
    final text = _controller.text;
    final sel = _controller.placedSelection;
    final song = _parse(text);
    final choice = await askTranspose(
      context,
      songKey: song.key ?? guessKey(song)?.key,
      notation: ref.read(settingsProvider).notation,
      selection: sel.isValid && !sel.isCollapsed,
      semitones: _previewTranspose,
      stored: _songId != null,
    );
    if (!mounted || choice == null) return;
    final edit = transposeSource(
      text,
      choice.semitones,
      start: choice.selection ? sel.start : null,
      end: choice.selection ? sel.end : null,
      cursor: sel.isValid ? sel.extentOffset : 0,
    );
    if (edit == null) {
      return showMessage(context, AppLocalizations.of(context).transposeNone);
    }
    // The text is now in the key the preview showed.
    if (!choice.selection) setState(() => _previewTranspose = 0);
    _applyEdit(edit);
  }

  /// Takes [edit] over as one step to undo.
  void _applyEdit(SourceEdit edit) {
    _controller.value = TextEditingValue(
      text: edit.text,
      selection: TextSelection(
        baseOffset: edit.base,
        extentOffset: edit.extent,
      ),
    );
    _focus.requestFocus();
  }

  /// Applies the conversions of the bar above the text, as one step to undo.
  void _improve(List<EditorImprovement> improvements) {
    final before = _controller.text;
    final tags = ref.read(tagsProvider).value ?? const <String>[];
    final sel = _controller.placedSelection;
    var text = before;
    var offset = sel.isValid ? sel.baseOffset : 0;
    for (final improvement in improvements) {
      (text, offset) = improvement.apply(text, offset, tags);
    }
    if (text != before) {
      _controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: offset),
      );
    }
    _focus.requestFocus();
  }

  /// Edits title, key, tempo and more in a form instead of the text (#189).
  Future<void> _editDetails() async {
    final before = _controller.text;
    final source = await editSongDetails(
      context,
      before,
      notation: ref.read(settingsProvider).notation,
      parts: songParts(_parse(before)),
      tags: ref.read(tagsProvider).value ?? const [],
    );
    if (source == null || !mounted) return;
    if (source != before && _controller.text == before) {
      final sel = _controller.placedSelection;
      final offset = sel.isValid ? sel.baseOffset : source.length;
      _controller.value = TextEditingValue(
        text: source,
        selection: TextSelection.collapsed(
          offset: offset.clamp(0, source.length),
        ),
      );
    }
    _focus.requestFocus();
  }

  /// Set once the editor is being closed on purpose (saved, or changes
  /// discarded), so leaving does not ask again.
  bool _leaving = false;

  Future<bool> _mayLeave() async {
    if (_leaving || !_dirty) return true;
    final discard = await _confirmDiscard();
    if (discard) _leaving = true;
    return discard;
  }

  Future<bool> _confirmDiscard() async {
    if (!_dirty) return true;
    final l10n = AppLocalizations.of(context);
    return confirm(
      context,
      title: l10n.discardChangesTitle,
      message: l10n.discardChangesMessage,
      action: l10n.discard,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= SongEditorScreen.sideBySideWidth;
    final commandRow =
        size.width >= SongEditorScreen.commandRowSize.width &&
        size.height >= SongEditorScreen.commandRowSize.height &&
        ref.watch(settingsProvider.select((s) => s.editorCommandRow));
    final snippets = EditorSnippets(l10n);
    final textStyle = editorTextStyle(
      ref.watch(settingsProvider.select((s) => s.editorFontSize)),
    );
    final typingAids = ref.watch(
      settingsProvider.select((s) => s.editorTypingAids),
    );

    final previewShown = wide ? ref.watch(editorPreviewProvider) : _previewOnly;
    final toolbar = EditorToolbar(
      snippets: snippets,
      editing: wide || !previewShown,
      commandRow: commandRow,
      onInsert: _insert,
      onDetails: _editDetails,
      onCommand: _command,
      onMenuCommand: _menuCommand,
      onMoreClosed: _focusAfterMenu,
      onOutline: () => _openPanel(_EditorPanel.outline),
      onRenameSection: _renameSection,
      onRenumberVerses: _renumberVerses,
      onCopyChords: _copyChords,
      onTranspose: _transposeText,
      undoController: _undo,
      onSearch: _openSearch,
      onReplace: () => _openSearch(replace: true),
      onSettings: () => _openPanel(_EditorPanel.settings),
      previewShown: previewShown,
      onTogglePreview: () => _togglePreview(wide: wide),
    );
    final editor = Column(
      children: [
        if (wide) toolbar,
        const Divider(height: 1),
        if (_searching) ...[
          EditorSearchBar(
            key: ValueKey(_searchGeneration),
            controller: _controller,
            fieldKey: _fieldKey,
            scrollController: _scroll,
            initialQuery: _selectedQuery,
            replace: _replacing,
            caseSensitive: _caseSensitive,
            onCaseSensitiveChanged: (value) => _caseSensitive = value,
            onClose: _closeSearch,
          ),
          const Divider(height: 1),
        ],
        EditorImprovementBar(
          controller: _controller,
          tags: ref.watch(tagsProvider).value ?? const [],
          onApply: _improve,
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LineNumberGutter(
                fieldKey: _fieldKey,
                controller: _controller,
                scrollController: _scroll,
                style: textStyle,
                focusNode: _focus,
              ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: EditorAutocomplete(
                        typingAids: typingAids,
                        isTyping: () => !_running,
                        tags: ref.watch(tagsProvider).value ?? const [],
                        controller: _controller,
                        focusNode: _focus,
                        fieldKey: _fieldKey,
                        child: EditorProblemHover(
                          fieldKey: _fieldKey,
                          controller: _controller,
                          scrollController: _scroll,
                          describe: _describeProblem,
                          child: SectionBackgrounds(
                            fieldKey: _fieldKey,
                            controller: _controller,
                            scrollController: _scroll,
                            child: SelectionDragDrop(
                              fieldKey: _fieldKey,
                              controller: _controller,
                              scrollController: _scroll,
                              focusNode: _focus,
                              child: TextField(
                                key: _fieldKey,
                                focusNode: _focus,
                                controller: _controller,
                                scrollController: _scroll,
                                undoController: _undo,
                                expands: true,
                                maxLines: null,
                                keyboardType: TextInputType.multiline,
                                inputFormatters: [
                                  AutoCloseFormatter(typingAids: typingAids),
                                ],
                                textAlignVertical: TextAlignVertical.top,
                                style: textStyle,
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.fromLTRB(
                                    4,
                                    16,
                                    16,
                                    16,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (_songId == null)
                      ValueListenableBuilder(
                        valueListenable: _controller,
                        builder: (context, value, _) => value.text.isEmpty
                            ? EditorStart(
                                onPaste: _startWithClipboard,
                                onTemplate: _startWithTemplate,
                              )
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        EditorProblemLine(
          fieldKey: _fieldKey,
          controller: _controller,
          describe: _describeProblem,
        ),
      ],
    );
    final preview = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SongEditorPreview(
            song: _preview,
            onTap: _jumpToSource,
            cursorLine: _cursorLine,
            transpose: _previewTranspose,
            onTransposeChanged: (value) =>
                setState(() => _previewTranspose = value),
            chordMode: !_chordMode
                ? null
                : ChordMode(
                    source: _previewSource,
                    spot: _chordSpot,
                    onSelect: _selectChordSpot,
                    onMove: (from, to) =>
                        _editChord((text) => moveChordTo(text, from, to)),
                  ),
            onToggleChordMode: _toggleChordMode,
          ),
        ),
        if (_chordMode)
          ChordBar(
            source: _previewSource,
            spot: _chordSpot,
            notation: ref.watch(settingsProvider.select((s) => s.notation)),
            onSet: (name) =>
                _editChord((text) => setChord(text, _chordSpot!, name)),
            onRemove: () =>
                _editChord((text) => removeChord(text, _chordSpot!)),
            onNudge: ({required right}) => _editChord(
              (text) => _nudgeChord(text, _chordSpot!, right: right),
            ),
            onDone: _toggleChordMode,
          ),
      ],
    );

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && context.mounted) {
          _leaving = true;
          Navigator.pop(context);
        }
      },
      child: CallbackShortcuts(
        bindings: {
          saveShortcut: _save,
          searchShortcut: _openSearch,
          replaceShortcut: () => _openSearch(replace: true),
          renameSectionShortcut: _renameSection,
          for (final snippet in snippets.withShortcut)
            snippet.shortcut!: () => _insert(snippet),
          for (final command in EditorCommand.values)
            ?command.activator: () => _command(command),
        },
        child: Scaffold(
          key: _scaffold,
          endDrawerEnableOpenDragGesture: false,
          // The text behind stays readable, as it changes with the panel.
          drawerScrimColor: Colors.black12,
          endDrawer: switch (_panel) {
            _EditorPanel.outline => EditorOutlinePanel(
              controller: _controller,
              onJump: (offset) => _leavePanel(offset, offset),
              onEdit: _applyEdit,
            ),
            _EditorPanel.problems => EditorProblemsPanel(
              controller: _controller,
              describe: _describeProblem,
              onSelect: (problem) => _leavePanel(problem.start, problem.end),
              onFix: _fixProblems,
            ),
            _EditorPanel.settings => EditorSettingsPanel(
              sampleStyle: wide ? null : textStyle,
            ),
          },
          appBar: AppBar(
            title: Text(
              _songId == null ? l10n.editorTitleNew : l10n.editorTitleEdit,
            ),
            actions: [
              EditorProblemsButton(
                key: const ValueKey('editor-problems'),
                controller: _controller,
                onPressed: () => _openPanel(_EditorPanel.problems),
              ),
              // The ChordPro syntax and the editor's aids (#993).
              DocsHelpButton(
                key: const ValueKey('editor-docs'),
                page: DocsPage.editor,
                topic: l10n.editorDocsTopic,
              ),
              SongEditorSaveButton(
                unsaved: _unsaved,
                saved: _wasSaved,
                wide: wide,
                onPressed: _save,
              ),
            ],
          ),
          // Esc leaves the editor like the back button, so unsaved changes
          // still ask (#749). The text field swallows Esc before
          // `EscapeGoesBack` sees it: it only hides its toolbar and
          // otherwise hands the `DismissIntent` up to here. Inside the
          // Scaffold, whose drawer action would stop it otherwise.
          // Autocomplete and search see Esc first and close themselves.
          body: Actions(
            actions: {
              DismissIntent: CallbackAction<DismissIntent>(
                onInvoke: (_) => Navigator.maybePop(context),
              ),
            },
            // The app draws edge to edge: keep the text and the preview
            // off the system navigation bar, which takes the taps (#1418).
            // The app bar already keeps them below the status bar.
            child: SafeArea(
              top: false,
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: editor),
                        if (previewShown) ...[
                          const VerticalDivider(width: 1),
                          Expanded(child: preview),
                        ],
                      ],
                    )
                  // Phones show one of both. The text stays built, so it
                  // keeps its undo history and its place.
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        toolbar,
                        Expanded(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Offstage(offstage: previewShown, child: editor),
                              if (previewShown) ...[
                                const Align(
                                  alignment: Alignment.topCenter,
                                  child: Divider(height: 1),
                                ),
                                preview,
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
