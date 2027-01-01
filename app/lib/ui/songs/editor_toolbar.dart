import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../widgets/menu_padding.dart';

/// An entry of the toolbar's insert menus: a snippet or a submenu.
sealed class EditorMenuEntry {
  const EditorMenuEntry(this.label, this.icon);

  final String label;
  final IconData? icon;
}

/// A piece of ChordPro that the editor toolbar inserts around the selection.
class EditorSnippet extends EditorMenuEntry {
  const EditorSnippet({
    required String label,
    required this.before,
    this.after = '',
    this.block = false,
    this.section,
    this.shortcut,
    IconData? icon,
  }) : super(label, icon);

  final String before;
  final String after;

  /// Starts on a line of its own.
  final bool block;

  /// Type of the section whose label depends on the song: it is worked out
  /// when inserting ([newSectionLabel], #1977).
  final String? section;

  final SingleActivator? shortcut;
}

/// A titled group of entries, shown as a menu or submenu.
class EditorSnippetGroup extends EditorMenuEntry {
  const EditorSnippetGroup(super.label, super.icon, this.items);

  /// Snippets and submenus; `null` is a divider.
  final List<EditorMenuEntry?> items;
}

bool get _useMeta =>
    defaultTargetPlatform == TargetPlatform.macOS ||
    defaultTargetPlatform == TargetPlatform.iOS;

// No Ctrl+Alt combinations: on Windows they equal AltGr, which types
// characters such as @ and # on Swiss and German keyboards.
SingleActivator _key(LogicalKeyboardKey key, {bool shift = false}) =>
    SingleActivator(key, control: !_useMeta, meta: _useMeta, shift: shift);

/// Saves the song (Ctrl+S / Cmd+S).
SingleActivator get saveShortcut => _key(LogicalKeyboardKey.keyS);

/// Opens the search bar (Ctrl+F / Cmd+F).
SingleActivator get searchShortcut => _key(LogicalKeyboardKey.keyF);

/// Opens the search bar with the replace row (Ctrl+H; Cmd+Option+F on
/// Apple, where Cmd+H hides the app).
SingleActivator get replaceShortcut => _useMeta
    ? const SingleActivator(LogicalKeyboardKey.keyF, meta: true, alt: true)
    : const SingleActivator(LogicalKeyboardKey.keyH, control: true);

/// Selects the label of the section at the cursor (#1979): F2 renames in many
/// programs.
const renameSectionShortcut = SingleActivator(LogicalKeyboardKey.f2);

/// The submenus of *More* with the [EditorCommand]s (#1862).
enum EditorCommandMenu {
  chords(Icons.swap_horiz),
  lines(Icons.format_line_spacing),
  convert(Icons.auto_fix_high);

  const EditorCommandMenu(this.icon);

  final IconData icon;

  String label(AppLocalizations l10n) => switch (this) {
    chords => l10n.editorGroupMoveChord,
    lines => l10n.editorGroupLines,
    convert => l10n.convert,
  };
}

/// Line and chord editing commands of the editor (#361).
enum EditorCommand {
  moveLinesUp(Icons.move_up),
  moveLinesDown(Icons.move_down),
  moveChordLeft(Icons.chevron_left),
  moveChordRight(Icons.chevron_right),
  nudgeChordLeft(Icons.west),
  nudgeChordRight(Icons.east),
  duplicateLines(Icons.content_copy),
  deleteLines(Icons.delete_sweep_outlined),
  toggleComment(Icons.tag),
  convertChordsOverLyrics(Icons.auto_fix_high),
  convertCcliGrids(Icons.grid_on),
  convertBarMarks(Icons.emergency_outlined),
  splitLongGridRows(Icons.view_week_outlined),
  convertCommentHeadings(Icons.view_agenda_outlined),
  translateSectionLabels(Icons.translate);

  const EditorCommand(this.icon);

  final IconData icon;

  /// The commands of the second row (#1973), in groups. Moving by one
  /// character is only in *More*.
  static const rowGroups = [
    [moveChordLeft, moveChordRight],
    [moveLinesUp, moveLinesDown],
    [duplicateLines, deleteLines, toggleComment],
  ];

  /// Whether the command is often run several times in a row, so the menu
  /// stays open (#1973).
  bool get repeats => switch (this) {
    moveLinesUp ||
    moveLinesDown ||
    moveChordLeft ||
    moveChordRight ||
    nudgeChordLeft ||
    nudgeChordRight => true,
    _ => false,
  };

  /// The submenu of *More* that lists the command.
  EditorCommandMenu get menu => switch (this) {
    moveChordLeft ||
    moveChordRight ||
    nudgeChordLeft ||
    nudgeChordRight => EditorCommandMenu.chords,
    moveLinesUp ||
    moveLinesDown ||
    duplicateLines ||
    deleteLines ||
    toggleComment => EditorCommandMenu.lines,
    convertChordsOverLyrics ||
    convertCcliGrids ||
    convertBarMarks ||
    splitLongGridRows ||
    convertCommentHeadings ||
    translateSectionLabels => EditorCommandMenu.convert,
  };

  String label(AppLocalizations l10n) => switch (this) {
    moveLinesUp => l10n.moveLinesUp,
    moveLinesDown => l10n.moveLinesDown,
    moveChordLeft => l10n.moveChordLeft,
    moveChordRight => l10n.moveChordRight,
    nudgeChordLeft => l10n.nudgeChordLeft,
    nudgeChordRight => l10n.nudgeChordRight,
    duplicateLines => l10n.duplicateLines,
    deleteLines => l10n.deleteLines,
    toggleComment => l10n.toggleComment,
    convertChordsOverLyrics => l10n.convertChordsOverLyrics,
    convertCcliGrids => l10n.convertCcliGrids,
    convertBarMarks => l10n.convertBarMarks,
    splitLongGridRows => l10n.splitLongGridRows,
    convertCommentHeadings => l10n.convertCommentHeadings,
    translateSectionLabels => l10n.translateSectionLabels,
  };

  /// The shortcut shown in menus and tooltips. Alt+↑/↓ as in common code
  /// editors; chords move with Alt+←/→, on Apple with Ctrl+Option+←/→
  /// because Option+←/→ moves the cursor by word there. With Shift they
  /// move by one character instead of a syllable (#1864).
  SingleActivator? get shortcut => switch (this) {
    moveLinesUp => const SingleActivator(LogicalKeyboardKey.arrowUp, alt: true),
    moveLinesDown => const SingleActivator(
      LogicalKeyboardKey.arrowDown,
      alt: true,
    ),
    moveChordLeft => SingleActivator(
      LogicalKeyboardKey.arrowLeft,
      alt: true,
      control: _useMeta,
    ),
    moveChordRight => SingleActivator(
      LogicalKeyboardKey.arrowRight,
      alt: true,
      control: _useMeta,
    ),
    nudgeChordLeft => SingleActivator(
      LogicalKeyboardKey.arrowLeft,
      alt: true,
      shift: true,
      control: _useMeta,
    ),
    nudgeChordRight => SingleActivator(
      LogicalKeyboardKey.arrowRight,
      alt: true,
      shift: true,
      control: _useMeta,
    ),
    duplicateLines => _key(LogicalKeyboardKey.keyD),
    deleteLines => _key(LogicalKeyboardKey.keyK, shift: true),
    toggleComment => _key(LogicalKeyboardKey.slash),
    convertChordsOverLyrics ||
    convertCcliGrids ||
    convertBarMarks ||
    splitLongGridRows ||
    convertCommentHeadings ||
    translateSectionLabels => null,
  };

  /// The key combinations of the command: [shortcut] or, for the comment
  /// toggle, also the typed `/`, which needs Shift on Swiss and German
  /// keyboards. One activator, so that a key press matching both runs the
  /// command once.
  ShortcutActivator? get activator => this == toggleComment
      ? _AnyActivator([
          ?shortcut,
          CharacterActivator('/', control: !_useMeta, meta: _useMeta),
        ])
      : shortcut;
}

/// Accepts a key event when any of [activators] does.
class _AnyActivator extends ShortcutActivator {
  const _AnyActivator(this.activators);

  final List<ShortcutActivator> activators;

  @override
  Iterable<LogicalKeyboardKey>? get triggers => null;

  @override
  bool accepts(KeyEvent event, HardwareKeyboard state) =>
      activators.any((a) => a.accepts(event, state));

  @override
  String debugDescribeKeys() =>
      activators.map((a) => a.debugDescribeKeys()).join(' | ');
}

/// All snippets of the editor toolbar, grouped by task (#1862).
class EditorSnippets {
  EditorSnippets(AppLocalizations l10n)
    : chord = EditorSnippet(
        label: l10n.insertChord,
        before: '[',
        after: ']',
        shortcut: _key(LogicalKeyboardKey.keyK),
        icon: Icons.music_note,
      ) {
    EditorSnippet section(
      String type,
      String label, {
      String? title,
      SingleActivator? shortcut,
    }) => EditorSnippet(
      label: label,
      before: '{start_of_$type${title == null ? '' : ': label="$title"'}}\n',
      after: '\n{end_of_$type}\n',
      block: true,
      section: title == null ? type : null,
      shortcut: shortcut,
    );
    // Section types ChordPro has no environment for: a standard
    // environment labelled with the type's name.
    EditorSnippet labelled(
      String type,
      String label, {
      SingleActivator? shortcut,
    }) => section(type, label, title: label, shortcut: shortcut);

    // In song order, with the shortcuts Ctrl+1 to Ctrl+4 in sequence
    // (#1466).
    sections = EditorSnippetGroup(
      l10n.editorSection,
      Icons.view_agenda_outlined,
      [
        section(
          'verse',
          l10n.sectionVerse,
          shortcut: _key(LogicalKeyboardKey.digit1),
        ),
        labelled(
          'verse',
          l10n.sectionPreChorus,
          shortcut: _key(LogicalKeyboardKey.digit2),
        ),
        section(
          'chorus',
          l10n.sectionChorus,
          shortcut: _key(LogicalKeyboardKey.digit3),
        ),
        section(
          'bridge',
          l10n.sectionBridge,
          shortcut: _key(LogicalKeyboardKey.digit4),
        ),
        EditorSnippet(
          label: l10n.insertChorusRecall,
          before: '{chorus}\n',
          block: true,
        ),
        null,
        labelled('verse', l10n.sectionIntro),
        labelled('verse', l10n.sectionInterlude),
        labelled('verse', l10n.sectionSolo),
        labelled('verse', l10n.sectionInstrumental),
        labelled('verse', l10n.sectionOutro),
        null,
        EditorSnippetGroup(l10n.editorMoreSections, null, [
          labelled('verse', l10n.sectionPostChorus),
          labelled('chorus', l10n.sectionRefrain),
          labelled('verse', l10n.sectionBreakdown),
          labelled('verse', l10n.sectionEnding),
          labelled('verse', l10n.sectionTag),
          labelled('verse', l10n.sectionTurnaround),
          labelled('verse', l10n.sectionVamp),
        ]),
        null,
        EditorSnippet(
          label: l10n.insertGrid,
          before: '{start_of_grid}\n',
          after: '| C . . . | G . . . |\n{end_of_grid}\n',
          block: true,
          section: 'grid',
        ),
        section('tab', l10n.insertTab),
      ],
    );
    insert = EditorSnippetGroup(l10n.editorInsert, Icons.add, [
      EditorSnippet(
        label: l10n.editorComment,
        before: '{comment: ',
        after: '}\n',
        block: true,
        shortcut: _key(LogicalKeyboardKey.keyC, shift: true),
        icon: Icons.notes,
      ),
      EditorSnippetGroup(l10n.editorGroupTextFormat, Icons.text_format, [
        EditorSnippet(
          label: l10n.insertBold,
          before: '<b>',
          after: '</b>',
          shortcut: _key(LogicalKeyboardKey.keyB),
          icon: Icons.format_bold,
        ),
        EditorSnippet(
          label: l10n.insertItalic,
          before: '<i>',
          after: '</i>',
          shortcut: _key(LogicalKeyboardKey.keyI),
          icon: Icons.format_italic,
        ),
        EditorSnippet(
          label: l10n.insertUnderline,
          before: '<u>',
          after: '</u>',
          shortcut: _key(LogicalKeyboardKey.keyU),
          icon: Icons.format_underline,
        ),
        EditorSnippet(
          label: l10n.insertColour,
          before: '<span color="red">',
          after: '</span>',
          icon: Icons.format_color_text,
        ),
        null,
        EditorSnippet(
          label: l10n.insertHighlight,
          before: '{highlight: ',
          after: '}\n',
          block: true,
        ),
        EditorSnippet(
          label: l10n.insertCommentItalic,
          before: '{comment_italic: ',
          after: '}\n',
          block: true,
        ),
        EditorSnippet(
          label: l10n.insertCommentBox,
          before: '{comment_box: ',
          after: '}\n',
          block: true,
        ),
      ]),
      EditorSnippetGroup(l10n.editorGroupSpecialChords, Icons.music_note, [
        EditorSnippet(
          label: l10n.insertOptionalChord,
          before: '[(',
          after: ')]',
        ),
        EditorSnippet(label: l10n.insertNoChord, before: '[N.C.]'),
        null,
        EditorSnippet(
          label: l10n.insertDefine,
          before: '{define: ',
          after: ' base-fret 1 frets x 0 2 2 1 0}\n',
          block: true,
        ),
        EditorSnippet(label: l10n.insertAnnotation, before: '[*', after: ']'),
        EditorSnippet(label: l10n.insertNoChord, before: '[N.C.]'),
        null,
        EditorSnippet(
          label: l10n.insertDefine,
          before: '{define: ',
          after: ' base-fret 1 frets x 0 2 2 1 0}\n',
          block: true,
        ),
        null,
        EditorSnippet(
          label: l10n.insertDefine,
          before: '{define: ',
          after: ' base-fret 1 frets x 0 2 2 1 0}\n',
          block: true,
        ),
        EditorSnippet(
          label: l10n.insertChordDiagram,
          before: '{chord: ',
          after: '}\n',
          block: true,
        ),
        EditorSnippet(
          label: l10n.insertTranspose,
          before: '{transpose: ',
          after: '}\n',
          block: true,
        ),
      ]),
      EditorSnippetGroup(l10n.editorGroupLayout, Icons.view_column_outlined, [
        EditorSnippet(
          label: l10n.insertColumnBreak,
          before: '{column_break}\n',
          block: true,
        ),
        EditorSnippet(
          label: l10n.insertNewPage,
          before: '{new_page}\n',
          block: true,
        ),
        EditorSnippet(
          label: l10n.insertColumns,
          before: '{columns: 2}\n',
          block: true,
        ),
      ]),
      null,
      EditorSnippet(
        label: l10n.insertImage,
        before: '{image: src="',
        after: '"}\n',
        block: true,
      ),
      EditorSnippet(
        label: l10n.insertAbc,
        before: '{start_of_abc}\nX:1\nK:C\n',
        after: '\n{end_of_abc}\n',
        block: true,
      ),
      EditorSnippet(
        label: l10n.insertTextblock,
        before: '{start_of_textblock}\n',
        after: '\n{end_of_textblock}\n',
        block: true,
      ),
      EditorSnippet(
        label: l10n.insertNewSong,
        before: '{new_song}\n{title: ',
        after: '}\n',
        block: true,
      ),
    ]);
  }

  final EditorSnippet chord;
  late final EditorSnippetGroup sections;
  late final EditorSnippetGroup insert;

  /// Snippets that have a keyboard shortcut.
  Iterable<EditorSnippet> get withShortcut sync* {
    Iterable<EditorSnippet> of(EditorSnippetGroup group) sync* {
      for (final item in group.items) {
        switch (item) {
          case final EditorSnippet s when s.shortcut != null:
            yield s;
          case final EditorSnippetGroup g:
            yield* of(g);
          case _:
            break;
        }
      }
    }

    yield chord;
    yield* of(sections);
    yield* of(insert);
  }
}

/// The editor's toolbar: one row at every width, ordered by task (#1862).
/// With less room it shows icons only, and the song details move into
/// *More*.
class EditorToolbar extends StatelessWidget {
  const EditorToolbar({
    super.key,
    required this.snippets,
    required this.onInsert,
    required this.onDetails,
    required this.onCommand,
    required this.onMenuCommand,
    required this.onMoreClosed,
    required this.onOutline,
    required this.onRenameSection,
    required this.onRenumberVerses,
    required this.onCopyChords,
    required this.onTranspose,
    required this.undoController,
    required this.onSearch,
    required this.onReplace,
    required this.onSettings,
    required this.previewShown,
    required this.onTogglePreview,
    this.editing = true,
    this.commandRow = false,
  });

  final EditorSnippets snippets;
  final ValueChanged<EditorSnippet> onInsert;

  /// Opens the song details form (title, key, tempo, …).
  final VoidCallback onDetails;

  /// Runs a line or chord command.
  final ValueChanged<EditorCommand> onCommand;

  /// Runs a command that [EditorCommand.repeats] from *More*, which stays
  /// open: the focus must not move, as that closes the submenu (#1973).
  final ValueChanged<EditorCommand> onMenuCommand;

  /// *More* was closed.
  final VoidCallback onMoreClosed;

  /// Opens the list of the sections (#1867).
  final VoidCallback onOutline;

  /// Selects the label of the section at the cursor (#1979).
  final VoidCallback onRenameSection;

  /// Numbers the verses in order (#1985).
  final VoidCallback onRenumberVerses;

  /// Takes the chords of a section over to others (#1866).
  final VoidCallback onCopyChords;

  /// Transposes the chords in the text (#1869).
  final VoidCallback onTranspose;

  /// Undo history of the editor, for the undo and redo buttons.
  final UndoHistoryController undoController;

  /// Opens the search bar (#368).
  final VoidCallback onSearch;
  final VoidCallback onReplace;

  /// Opens the settings of the editor (#1893).
  final VoidCallback onSettings;

  final bool previewShown;
  final VoidCallback onTogglePreview;

  /// False while only the preview is shown (phones): without the buttons
  /// that need the text.
  final bool editing;

  /// Whether a second row offers the line and chord commands (#1973).
  final bool commandRow;

  static const _iconWidth = 40.0;

  /// From this width on (no phones), the song details have a button.
  static const _detailsWidth = 480.0;

  /// Icon, gap and padding of a button around its label.
  static const _labelPadding = 56.0;
  static const _arrowWidth = 24.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // Measured, as the labels are much longer in some languages, and
      // larger text needs more room.
      final l10n = AppLocalizations.of(context);
      final painter = TextPainter(
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      );
      double labelled(String label) {
        painter
          ..text = TextSpan(
            text: label,
            style: Theme.of(context).textTheme.labelLarge,
          )
          ..layout();
        return painter.width + _labelPadding;
      }

      // Undo, redo, search, More and the preview are always icons.
      final insert =
          8 +
          5 * _iconWidth +
          labelled(l10n.editorChordButton) +
          labelled(snippets.sections.label) +
          labelled(snippets.insert.label) +
          2 * _arrowWidth;
      final details = labelled(l10n.songDetails);
      painter.dispose();
      final width = constraints.maxWidth;
      final row = _row(
        context,
        labels: width >= insert + _iconWidth,
        details: width >= _detailsWidth,
        detailsLabel: width >= insert + details,
      );
      if (!commandRow || !editing) return row;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [row, _commandRow(l10n)],
      );
    },
  );

  Widget _commandRow(AppLocalizations l10n) => Padding(
    key: const ValueKey('editor-command-row'),
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
    child: Row(
      children: [
        for (final (i, group) in EditorCommand.rowGroups.indexed) ...[
          if (i > 0)
            const SizedBox(height: 24, child: VerticalDivider(width: 16)),
          for (final command in group)
            IconButton(
              key: ValueKey('editor-command-${command.name}'),
              visualDensity: VisualDensity.compact,
              tooltip: _withShortcut(command.label(l10n), command.shortcut),
              icon: Icon(command.icon),
              onPressed: () => onCommand(command),
            ),
        ],
      ],
    ),
  );

  Widget _row(
    BuildContext context, {
    required bool labels,
    required bool details,
    required bool detailsLabel,
  }) {
    final l10n = AppLocalizations.of(context);
    Widget icon(Key key, IconData icon, String tooltip, VoidCallback? run) =>
        IconButton(
          key: key,
          visualDensity: VisualDensity.compact,
          tooltip: tooltip,
          icon: Icon(icon),
          onPressed: run,
        );
    Widget button(
      Key key,
      IconData data,
      String label,
      String tooltip,
      VoidCallback run, {
      bool menu = false,
      bool? labelled,
    }) => !(labelled ?? labels)
        ? icon(key, data, tooltip, run)
        : Tooltip(
            message: tooltip == label ? '' : tooltip,
            child: TextButton.icon(
              key: key,
              onPressed: run,
              icon: Icon(data, size: 18),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label),
                  if (menu) const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
          );
    Widget menu(
      List<Widget> children,
      Widget Function(VoidCallback toggle) build, {
      VoidCallback? onClose,
    }) => MenuAnchor(
      onClose: onClose,
      reservedPadding: menuReservedPadding(context),
      menuChildren: children,
      builder: (context, controller, _) => build(
        () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );
    Widget insertMenu(Key key, EditorSnippetGroup group) => menu(
      _insertItems(group),
      (toggle) => button(
        key,
        group.icon!,
        group.label,
        group.label,
        toggle,
        menu: true,
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          ValueListenableBuilder(
            valueListenable: undoController,
            builder: (context, value, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                icon(
                  const ValueKey('editor-undo'),
                  Icons.undo,
                  l10n.undo,
                  value.canUndo ? undoController.undo : null,
                ),
                icon(
                  const ValueKey('editor-redo'),
                  Icons.redo,
                  l10n.redo,
                  value.canRedo ? undoController.redo : null,
                ),
              ],
            ),
          ),
          if (editing) ...[
            // A label that says what it inserts, not "[ ]" (#1466).
            button(
              const ValueKey('editor-chord'),
              snippets.chord.icon!,
              l10n.editorChordButton,
              _withShortcut(l10n.insertChord, snippets.chord.shortcut),
              () => onInsert(snippets.chord),
            ),
            insertMenu(
              const ValueKey('editor-menu-sections'),
              snippets.sections,
            ),
            insertMenu(const ValueKey('editor-menu-insert'), snippets.insert),
          ],
          const Spacer(),
          if (editing) ...[
            if (details)
              button(
                const ValueKey('editor-details'),
                Icons.edit_note,
                l10n.songDetails,
                l10n.songDetailsTooltip,
                onDetails,
                labelled: detailsLabel,
              ),
            icon(
              const ValueKey('editor-search-button'),
              Icons.search,
              _withShortcut(l10n.searchInSong, searchShortcut),
              onSearch,
            ),
            menu(
              _moreItems(l10n, details: !details),
              (toggle) => icon(
                const ValueKey('editor-menu-more'),
                Icons.more_vert,
                l10n.editorGroupMore,
                toggle,
              ),
              onClose: onMoreClosed,
            ),
          ],
          IconButton(
            key: const ValueKey('editor-preview-toggle'),
            visualDensity: VisualDensity.compact,
            tooltip: previewShown ? l10n.hidePreview : l10n.showPreview,
            isSelected: previewShown,
            icon: const Icon(Icons.visibility_outlined),
            selectedIcon: const Icon(Icons.visibility),
            onPressed: onTogglePreview,
          ),
        ],
      ),
    );
  }

  List<Widget> _insertItems(EditorSnippetGroup group) => [
    for (final item in group.items)
      switch (item) {
        null => const Divider(height: 8),
        EditorSnippet() => MenuItemButton(
          leadingIcon: Icon(item.icon, size: 20),
          shortcut: item.shortcut,
          onPressed: () => onInsert(item),
          child: Text(item.label),
        ),
        EditorSnippetGroup() => SubmenuButton(
          leadingIcon: Icon(item.icon, size: 20),
          menuChildren: _insertItems(item),
          child: Text(item.label),
        ),
      },
  ];

  List<Widget> _moreItems(AppLocalizations l10n, {required bool details}) => [
    if (details) ...[
      MenuItemButton(
        key: const ValueKey('editor-details'),
        leadingIcon: const Icon(Icons.edit_note, size: 20),
        onPressed: onDetails,
        child: Text(l10n.songDetails),
      ),
      const Divider(height: 8),
    ],
    MenuItemButton(
      key: const ValueKey('editor-outline'),
      leadingIcon: const Icon(Icons.toc, size: 20),
      onPressed: onOutline,
      child: Text(l10n.editorOutline),
    ),
    MenuItemButton(
      key: const ValueKey('editor-rename-section'),
      leadingIcon: const Icon(Icons.drive_file_rename_outline, size: 20),
      shortcut: renameSectionShortcut,
      onPressed: onRenameSection,
      child: Text(l10n.renameSection),
    ),
    MenuItemButton(
      key: const ValueKey('editor-renumber-verses'),
      leadingIcon: const Icon(Icons.format_list_numbered, size: 20),
      onPressed: onRenumberVerses,
      child: Text(l10n.renumberVerses),
    ),
    MenuItemButton(
      key: const ValueKey('editor-copy-chords'),
      leadingIcon: const Icon(Icons.copy_all_outlined, size: 20),
      onPressed: onCopyChords,
      child: Text(l10n.copyChords),
    ),
    MenuItemButton(
      key: const ValueKey('editor-transpose'),
      leadingIcon: const Icon(Icons.swap_vert, size: 20),
      onPressed: onTranspose,
      child: Text(l10n.transposeText),
    ),
    const Divider(height: 8),
    for (final menu in EditorCommandMenu.values)
      SubmenuButton(
        key: ValueKey('editor-menu-${menu.name}'),
        leadingIcon: Icon(menu.icon, size: 20),
        menuChildren: [
          for (final command in EditorCommand.values)
            if (command.menu == menu)
              MenuItemButton(
                leadingIcon: Icon(command.icon, size: 20),
                shortcut: command.shortcut,
                closeOnActivate: !command.repeats,
                onPressed: () => command.repeats
                    ? onMenuCommand(command)
                    : onCommand(command),
                child: Text(command.label(l10n)),
              ),
        ],
        child: Text(menu.label(l10n)),
      ),
    const Divider(height: 8),
    MenuItemButton(
      key: const ValueKey('editor-replace'),
      leadingIcon: const Icon(Icons.find_replace, size: 20),
      shortcut: replaceShortcut,
      onPressed: onReplace,
      child: Text(l10n.replace),
    ),
    MenuItemButton(
      key: const ValueKey('editor-settings'),
      leadingIcon: const Icon(Icons.tune, size: 20),
      onPressed: onSettings,
      child: Text(l10n.editorSettings),
    ),
  ];
}

String _withShortcut(String text, SingleActivator? shortcut) {
  if (shortcut == null) return text;
  final keys = [
    if (shortcut.control) 'Ctrl',
    if (shortcut.meta) '⌘',
    if (shortcut.alt) _useMeta ? '⌥' : 'Alt',
    if (shortcut.shift) 'Shift',
    _keyLabels[shortcut.trigger] ?? shortcut.trigger.keyLabel,
  ];
  return '$text (${keys.join('+')})';
}

final _keyLabels = {
  LogicalKeyboardKey.arrowUp: '↑',
  LogicalKeyboardKey.arrowDown: '↓',
  LogicalKeyboardKey.arrowLeft: '←',
  LogicalKeyboardKey.arrowRight: '→',
};
