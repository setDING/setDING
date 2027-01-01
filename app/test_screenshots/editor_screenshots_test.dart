// Screenshots of the song editor hints and the import report.
// See screenshot_support.dart.
import 'dart:convert';
import 'dart:ui' show PointerDeviceKind;

import 'package:setding/data/import_export.dart';
import 'package:setding/data/song_drafts.dart';
import 'package:setding/ui/songs/import_dialog.dart';
import 'package:setding/data/demo_song.dart';
import 'package:setding/ui/songs/editor_problems.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/test_app.dart';

import 'screenshot_support.dart';

/// Expects the improvement with the key [name] in the bar above the text
/// and opens its list when the song has several (#1863).
Future<void> _expectImprovement(WidgetTester tester, String name) async {
  final bar = find.byKey(const ValueKey('improvements'));
  if (bar.evaluate().isNotEmpty) {
    await tester.tap(
      find.descendant(of: bar, matching: find.byIcon(Icons.expand_more)),
    );
    await tester.pumpAndSettle();
  }
  expect(find.byKey(ValueKey(name)), findsOneWidget);
}

void main() {
  setUpScreenshots();

  // Chorus labels after `{chorus: ` (#758).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('chorus labels $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final (refrain, last) = lang == 'de'
          ? ('Refrain', 'Schlussrefrain')
          : ('Chorus', 'Final chorus');
      final source =
          '{title: Amazing Grace}\n{key: G}\n\n'
          '{start_of_chorus label="$refrain"}\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n'
          '{end_of_chorus}\n\n'
          '{start_of_chorus label="$last"}\n'
          'I [G]once was [D]lost, but [G]now am found\n'
          '{end_of_chorus}\n\n{chorus:}';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField));
      await tester.pump();
      final at = source.length - 1;
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: source.replaceRange(at, at, ' '),
          selection: TextSelection.collapsed(offset: at + 1),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.label_outline), findsNWidgets(2));
      await shot(tester, '${lang}_33_editor_chorus_labels');
      await app.dispose(tester);
    });
  }

  // The command to rename a section (#1979).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('rename section $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{key: G}\n\n'
          '{start_of_verse}\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n'
          '{end_of_verse}\n';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField));
      await tester.pump();
      final controller = tester
          .widget<TextField>(find.byType(TextField))
          .controller!;
      controller.selection = TextSelection.collapsed(
        offset: source.indexOf('mazing ['),
      );
      final menu = find.byKey(const ValueKey('editor-menu-more'));
      final item = find.byKey(const ValueKey('editor-rename-section'));
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
      expect(controller.text, contains('label="Verse 1"'));
      await tester.tap(menu);
      await tester.pumpAndSettle();
      expect(item, findsOneWidget);
      await shot(tester, '${lang}_33d_editor_rename_section');
      await app.dispose(tester);
    });
  }

  // The verses after renumbering, with the message (#1985).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('renumber verses $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{key: G}\n{x_sequence: V1, V3, V2}\n\n'
          '{start_of_verse: label="Verse 1"}\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n'
          '{end_of_verse}\n\n'
          '{start_of_verse: label="Verse 3"}\n'
          'Through [G]many [G7]dangers, [C]toils and [G]snares\n'
          '{end_of_verse}\n\n'
          '{start_of_verse: label="Verse 2"}\n'
          "'Twas [G]grace that [G7]taught my [C]heart to [G]fear\n"
          '{end_of_verse}\n';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const ValueKey('editor-menu-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editor-renumber-verses')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      await shot(tester, '${lang}_33e_editor_renumber_verses');
      await app.dispose(tester);
    });
  }

  // Names for the label of an inserted section (#1977).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('section label $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{key: G}\n\n'
          '{start_of_verse: label="Verse 1"}\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n'
          '{end_of_verse}\n\n';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField));
      await tester.pump();
      final controller = tester
          .widget<TextField>(find.byType(TextField))
          .controller!;
      controller.selection = const TextSelection.collapsed(
        offset: source.length,
      );
      await tester.tap(find.byKey(const ValueKey('editor-menu-sections')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(lang == 'de' ? 'Akkord-Grid' : 'Chord grid').last,
      );
      await tester.pumpAndSettle();
      final sel = controller.selection;
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: controller.text.replaceRange(sel.start, sel.end, 'In'),
          selection: TextSelection.collapsed(offset: sel.start + 2),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.label_outline), findsNWidgets(3));
      await shot(tester, '${lang}_33c_editor_section_label');
      await app.dispose(tester);
    });
  }

  // The tags of the library after `{tag: ` (#1549).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('editor tags $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final tags = lang == 'de'
          ? ['Abendmahl', 'Advent & Weihnachten', 'Aktuelle Songs', 'Archiv']
          : ['Advent & Christmas', 'Archive', 'Communion', 'Current songs'];
      await tester.runAsync(() async {
        for (final (i, tag) in tags.indexed) {
          await app.songs.createSong(source: '{title: Song $i}\n{tag: $tag}\n');
        }
      });
      final source =
          '{title: Amazing Grace}\n{key: G}\n{tag: ${tags.last}}\n{tag:}\n\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField));
      await tester.pump();
      final at = source.indexOf('{tag:}') + 5;
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: source.replaceRange(at, at, ' a'),
          selection: TextSelection.collapsed(offset: at + 2),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.sell_outlined), findsWidgets);
      await shot(tester, '${lang}_33b_editor_tags');
      await app.dispose(tester);
    });
  }

  // Directives suggested by any word of their name (#2154).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('editor directive words $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{key: G}\n\n{}\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField));
      await tester.pump();
      final at = source.indexOf('{}') + 1;
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: source.replaceRange(at, at, 'cho'),
          selection: TextSelection.collapsed(offset: at + 3),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('start_of_chorus'), findsOneWidget);
      await shot(tester, '${lang}_33f_editor_directive_words');
      await app.dispose(tester);
    });
  }

  // Unsaved text offered again when the editor opens (#1860).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('editor draft $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{key: G}\n\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n';
      final id = (await tester.runAsync(() async {
        final id = await app.songs.createSong(source: source);
        await app.songs.saveDraft(
          id,
          source: '${source}That [G]saved a [Em]wretch like [D]me\n',
          baseSource: source,
        );
        return id;
      }))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: SongEditorScreen(songId: id, initialSource: source),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOne);
      await shot(tester, '${lang}_32c_editor_draft');
      await app.dispose(tester);
    });
  }

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('editor follow $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{key: G}\n\n'
          '{start_of_verse: label="Verse 1"}\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n'
          'That [G]saved a [Em]wretch like [D]me\n{end_of_verse}\n\n'
          '{start_of_verse: label="Verse 2"}\n'
          'Twas [G]grace that [G7]taught my [C]heart to [G]fear\n'
          'And [G]grace my [Em]fears re[D]lieved\n{end_of_verse}\n';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField).first);
      field.focusNode!.requestFocus();
      field.controller!.selection = TextSelection.collapsed(
        offset: source.indexOf('heart'),
      );
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_32d_editor_follow');
      await app.dispose(tester);
    });
  }

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('editor without preview $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source = demoSongSource;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField).first);
      field.controller!.selection = const TextSelection.collapsed(offset: 0);
      await tester.tap(find.byKey(const ValueKey('editor-preview-toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editor-menu-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editor-menu-convert')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_32e_editor_no_preview');
      await app.dispose(tester);
    });
  }

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('editor improvements $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{key: G}\n{ccli: 22025}\n\n'
          '{comment: Vers 1}\nA[G]mazing [G7]grace, how [C]sweet the [G]sound\n\n'
          '{start_of_chorus: Refrain}\nI [G]once was [G7]lost, but [C]now am [G]found\n'
          '{end_of_chorus}\n';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField).first);
      field.controller!.selection = const TextSelection.collapsed(offset: 0);
      await tester.tap(
        find.byTooltip(
          lang == 'de'
              ? 'Verbesserungen einzeln anzeigen'
              : 'Show the improvements',
        ),
      );
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_24h_editor_improvements');
      await app.dispose(tester);
    });
  }

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('editor chord mode $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source = demoSongSource;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField).first);
      field.controller!.selection = const TextSelection.collapsed(offset: 0);
      await tester.tap(find.byKey(const ValueKey('editor-chord-mode')));
      await tester.pumpAndSettle();
      final word = find.textContaining('station', findRichText: true).last;
      await tester.tapAt(tester.getTopLeft(word) + const Offset(50, 12));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_32f_editor_chord_mode');
      await app.dispose(tester);
    });
  }

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('editor copy chords $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{key: G}\n\n'
          '{start_of_verse: label="Verse 1"}\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n'
          'That saved a wretch like [D]me\n{end_of_verse}\n\n'
          '{start_of_verse: label="Verse 2"}\n'
          'The Lord has promised good to me\n'
          'His word my hope secures\n{end_of_verse}\n';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField).first);
      field.controller!.selection = const TextSelection.collapsed(offset: 0);
      await tester.tap(find.byKey(const ValueKey('editor-menu-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editor-copy-chords')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_32g_editor_copy_chords');
      await app.dispose(tester);
    });
  }

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('editor outline $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source = demoSongSource;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField).first);
      field.controller!.selection = const TextSelection.collapsed(offset: 0);
      await tester.tap(find.byKey(const ValueKey('editor-menu-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editor-outline')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_32h_editor_outline');
      await app.dispose(tester);
    });
  }

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('editor problems $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{key: G}\n\n'
          '{start_of_verse: label="Verse 1"}\n'
          'A[G]mazing [AB]grace, how [C(4)]sweet the [G]sound\n'
          'That saved a wretch like [D me\n{end_of_verse}\n';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_32i_editor_problems');
      await tester.tap(find.byKey(const ValueKey('editor-problems')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_32j_editor_problem_list');
      await app.dispose(tester);
    });
  }

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('editor start $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source = '';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('editor-start-paste')), findsOneWidget);
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_32k_editor_start');
      await app.dispose(tester);
    });
  }

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('editor transpose $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source = demoSongSource;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField).first);
      field.controller!.selection = const TextSelection.collapsed(offset: 0);
      await tester.tap(find.byKey(const ValueKey('editor-menu-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editor-transpose')));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add).last);
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_32l_editor_transpose');
      await app.dispose(tester);
    });
  }

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('editor settings panel $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{key: G}\n\n{start_of_verse: label="Verse 1"}\nA[G]mazing [C]grace, how [G]sweet\nThat [G]saved a [D]wretch\n{end_of_verse}\n';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField).first);
      field.controller!.selection = const TextSelection.collapsed(offset: 0);
      await tester.tap(find.byKey(const ValueKey('editor-menu-more')));
      await tester.pumpAndSettle();
      final item = find.byKey(const ValueKey('editor-settings'));
      await tester.ensureVisible(item);
      await tester.tap(item);
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getCenter(find.byType(Slider)));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_32m_editor_settings_panel');
      await app.dispose(tester);
    });
  }

  // The second row of the toolbar (#1973).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('editor command row $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source = demoSongSource;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField).first);
      field.controller!.selection = TextSelection.collapsed(
        offset: source.indexOf('[', source.indexOf('{start_of_verse')) + 1,
      );
      await tester.tap(
        find.byKey(const ValueKey('editor-command-moveChordRight')),
      );
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_32n_editor_command_row');
      await app.dispose(tester);
    });
  }

  // An empty or invalid {key} in the save warning (#933).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('invalid key $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{key}\n\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n'
          'That [G]saved a [Em]wretch like [D]me';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(lang == 'de' ? 'Speichern' : 'Save'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOne);
      await shot(tester, '${lang}_48_editor_invalid_key');
      await app.dispose(tester);
    });
  }

  // A chord setDING does not understand in the save warning (#1748).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('unknown chord $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{key: Ab}\n\n'
          'A[Ab]mazing [AB]grace, how [Db]sweet the [Ab]sound\n'
          'That [Ab]saved a [Fm]wretch like [Eb]me';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(lang == 'de' ? 'Speichern' : 'Save'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOne);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.textContaining('[AB]'),
        ),
        findsOne,
      );
      await shot(tester, '${lang}_48c_editor_unknown_chord');
      await app.dispose(tester);
    });
  }

  // The explanation of a marked chord under the mouse (#1854).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('chord problem $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{key: Ab}\n\n'
          'A[Ab]mazing [AB]grace, how [Db]sweet the [Ab]sound\n'
          'That [Ab]saved a [Fm]wretch like [Eb]me';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      final editable = tester
          .state<EditableTextState>(find.byType(EditableText))
          .renderEditable;
      final at = source.indexOf('[AB]');
      final box = editable
          .getBoxesForSelection(
            TextSelection(baseOffset: at, extentOffset: at + 4),
          )
          .first;
      final mouse = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(
        mouse.hover(editable.localToGlobal(box.toRect().center)),
      );
      await tester.pump(EditorProblemHover.delay);
      await tester.pumpAndSettle();
      expect(find.textContaining('[AB]'), findsWidgets);
      await shot(tester, '${lang}_48e_editor_chord_problem');
      await app.dispose(tester);
    });
  }

  // A {key} that does not fit the chords in the save warning (#1751).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('key mismatch $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{key: Ab}\n\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n'
          'That [G]saved a [Em]wretch like [D]me';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(lang == 'de' ? 'Speichern' : 'Save'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOne);
      await shot(tester, '${lang}_48d_editor_key_mismatch');
      await app.dispose(tester);
    });
  }

  // The preview shown in another key than the source (#1402).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('editor preview key $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{key: G}\n\n'
          '{start_of_verse}\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n'
          'That [G]saved a [Em]wretch like [D]me\n'
          'I [G]once was [G7]lost, but [C]now am [G]found\n'
          'Was [Em]blind but [D]now I [G]see\n'
          '{end_of_verse}';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editor-preview-key')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.ancestor(
          of: find.text('A').last,
          matching: find.byType(CheckedPopupMenuItem<int>),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('E7', findRichText: true), findsNothing);
      expect(find.text('A7', findRichText: true), findsWidgets);
      await shot(tester, '${lang}_48b_editor_preview_key');
      await app.dispose(tester);
    });
  }

  // A key suggested from the chords in the song details (#919).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('key suggestion $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n'
          'That [G]saved a [Em]wretch like [D]me\n'
          'I [G]once was [G7]lost, but [C]now am [G]found\n'
          'Was [Em]blind but [D]now I [G]see';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editor-details')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('songDetail-keyGuess-G')), findsOne);
      await shot(tester, '${lang}_47_song_details_key');
      await app.dispose(tester);
    });
  }

  // A tag the library writes differently: the hint above the editor
  // (#1551).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('tag spelling $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final (a, b) = lang == 'de'
          ? ('Abendmahl', 'Aktuelle Songs')
          : ('Communion', 'Current songs');
      await tester.runAsync(() async {
        await app.songs.createSong(source: '{title: Song 1}\n{tag: $a}\n');
        await app.songs.createSong(source: '{title: Song 2}\n{tag: $b}\n');
      });
      final source =
          '{title: Amazing Grace}\n{key: G}\n'
          '{tag: ${a.toLowerCase()}}\n{tag: ${b.toLowerCase()}}\n\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      await _expectImprovement(tester, 'improvement-tagSpelling');
      await shot(tester, '${lang}_24g_editor_tag_spelling');
      await app.dispose(tester);
    });
  }

  // The tags of a song in the song details, with the library's tags as
  // suggestions (#1550).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('song details tags $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final tags = lang == 'de'
          ? ['Abendmahl', 'Advent & Weihnachten', 'Aktuelle Songs', 'Archiv']
          : ['Advent & Christmas', 'Archive', 'Communion', 'Current songs'];
      await tester.runAsync(() async {
        for (final (i, tag) in tags.indexed) {
          await app.songs.createSong(source: '{title: Song $i}\n{tag: $tag}\n');
        }
      });
      final source =
          '{title: Amazing Grace}\n{artist: John Newton}\n{key: G}\n'
          '{tempo: 80}\n{time: 3/4}\n{tag: ${tags.last}}\n\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editor-details')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('tags-input')), 'a');
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.sell_outlined), findsWidgets);
      await shot(tester, '${lang}_47d_song_details_tags');
      await app.dispose(tester);
    });
  }

  // The sources of a song in the song details (#1928).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('song details links $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{artist: John Newton}\n{key: G}\n'
          '{tempo: 80}\n{time: 3/4}\n'
          '{x_link: https://www.youtube.com/watch?v=CDdvReNKKuk | Live 2009}\n'
          '{x_link: https://open.spotify.com/track/1 | Album}\n\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editor-details')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('songDetail-addLink')),
      );
      await tester.pumpAndSettle();
      // Without the cursor of the title field, which scrolled away.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(find.text('Live 2009'), findsOneWidget);
      await shot(tester, '${lang}_47e_song_details_links');
      await app.dispose(tester);
    });
  }

  // A sequence suggested from the song's parts in the song details (#1445).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('sequence suggestion $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{key: G}\n\n'
          '{start_of_verse: label="Intro"}\n[G] [C] [G] [D]\n{end_of_verse}\n\n'
          '{start_of_verse}\nA[G]mazing [G7]grace, how [C]sweet the [G]sound\n'
          '{end_of_verse}\n\n'
          '{start_of_chorus}\nThat [G]saved a [Em]wretch like [D]me\n'
          '{end_of_chorus}\n\n'
          '{start_of_verse}\nI [G]once was [G7]lost, but [C]now am [G]found\n'
          '{end_of_verse}\n\n'
          '{chorus}\n\n'
          '{start_of_bridge}\nWas [Em]blind but [D]now I [G]see\n'
          '{end_of_bridge}\n\n'
          '{chorus}\n{chorus}\n';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editor-details')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('songDetail-sequenceGuess')), findsOne);
      await shot(tester, '${lang}_47c_song_details_sequence');

      // The same suggestion in the sequence dialog (#1448).
      final sequence = find.byKey(const ValueKey('songDetail-x_sequence'));
      await tester.ensureVisible(sequence);
      await tester.tap(sequence);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sequence-suggestion')), findsOne);
      await shot(tester, '${lang}_47d_sequence_dialog_suggestion');
      await app.dispose(tester);
    });
  }

  // One block with two part names in the sequence (#1969).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('section with two names $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      const source =
          '{title: Amazing Grace}\n{key: G}\n'
          '{x_sequence: Intro, V1, C, Inst, C}\n\n'
          '{start_of_grid label="Intro / Instrumental"}\n'
          '| G . D . | C . G . |\n{end_of_grid}\n\n'
          '{start_of_verse label="Verse 1"}\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n'
          '{end_of_verse}\n\n'
          '{start_of_chorus}\nThat [G]saved a [Em]wretch like [D]me\n'
          '{end_of_chorus}\n';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sequence-chip')), findsNWidgets(5));
      await shot(tester, '${lang}_47f_section_two_names');
      await app.dispose(tester);
    });
  }

  // The CCLI footer of SongSelect files (#785): the editor hint that
  // removes it and keeps its values as metadata.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('ccli footer $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: SongEditorScreen(
              initialSource: lang == 'de' ? _ccliFooterDe : _ccliFooter,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _expectImprovement(tester, 'improvement-ccliFooter');
      await shot(tester, '${lang}_24c_editor_ccli_footer');
      await app.dispose(tester);
    });
  }

  // Sections marked with comment headings (#963): the hint that turns
  // them into section environments.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('comment headings $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: SongEditorScreen(
              initialSource: lang == 'de' ? _headingsDe : _headings,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _expectImprovement(tester, 'improvement-commentHeadings');
      await shot(tester, '${lang}_24d_editor_headings');
      await app.dispose(tester);
    });
  }

  // German section labels (#1036): the hint above the editor that
  // translates them to English (#1413). The song is German in both
  // languages.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('english section labels $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: const SongEditorScreen(initialSource: _germanLabels),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _expectImprovement(tester, 'improvement-germanLabels');
      await shot(tester, '${lang}_24e_editor_english_labels');
      await app.dispose(tester);
    });
  }

  // Grid rows of more than four bars (#1426): the hint above the editor
  // that splits them at the bar lines.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('long grid rows $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: const SongEditorScreen(initialSource: _longGridRows),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _expectImprovement(tester, 'improvement-longGridRows');
      await shot(tester, '${lang}_24f_editor_grid_rows');
      await app.dispose(tester);
    });
  }

  // Bar lines in chord brackets between lyrics (#2213): the hint above the
  // editor that writes them as annotations.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('bar marks $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: const SongEditorScreen(initialSource: _barMarks),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _expectImprovement(tester, 'improvement-barMarks');
      await shot(tester, '${lang}_24i_editor_bar_marks');
      await app.dispose(tester);
    });
  }

  // Section labels in the short form (#672): the editor hint and the import
  // report that offer to convert them to label="…"; the CCLI bar line hint
  // (#481).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('section label conversion $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final source = lang == 'de' ? _shortLabelsDe : _shortLabels;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongEditorScreen(initialSource: source)),
        ),
      );
      await tester.pumpAndSettle();
      await _expectImprovement(tester, 'improvement-legacyLabels');
      await shot(tester, '${lang}_23_editor_labels');

      // CCLI bar lines (#481): the hint that converts them to chord grids.
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: SongEditorScreen(
              initialSource: lang == 'de' ? _ccliBarsDe : _ccliBars,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _expectImprovement(tester, 'improvement-ccliGrids');
      expect(
        find.byKey(const ValueKey('improvement-legacyLabels')),
        findsNothing,
      );
      await shot(tester, '${lang}_24_editor_ccli');

      // SongSelect directives outside the specification (#777): the hint
      // that renames {ccli} and {footer} and removes {ccli_license}.
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: const SongEditorScreen(initialSource: _songSelectDirectives),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _expectImprovement(tester, 'improvement-songSelectDirectives');
      await shot(tester, '${lang}_24b_editor_songselect');

      // Typing aids (#747): Enter after a section start adds its end, a
      // typed `[` its `]`. Esc hides the chord suggestions, which would
      // cover the end directive.
      const autoClose =
          '{title: Amazing Grace}\n{key: G}\n\n{start_of_verse}\n'
          'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n'
          '{end_of_verse}\n\n{start_of_chorus}';
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: const SongEditorScreen(initialSource: autoClose),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField));
      await tester.pump();
      final editor = tester.widget<TextField>(find.byType(TextField));
      for (final char in ['\n', '[']) {
        final value = editor.controller!.value;
        final at = char == '\n'
            ? value.text.length
            : value.selection.baseOffset;
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: value.text.replaceRange(at, at, char),
            selection: TextSelection.collapsed(offset: at + 1),
          ),
        );
        await tester.pumpAndSettle();
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(
        editor.controller!.text,
        endsWith('{start_of_chorus}\n[]\n{end_of_chorus}'),
      );
      await shot(tester, '${lang}_31_editor_auto_close');

      // The save button (#748): filled as soon as there are unsaved changes.
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: SongEditorScreen(initialSource: demoSongSource),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final saveField = tester.widget<TextField>(find.byType(TextField));
      saveField.controller!.text = '$demoSongSource\n';
      await shot(tester, '${lang}_32_editor_save');

      ImportFile file(String name, String text) =>
          ImportFile(name, Uint8List.fromList(utf8.encode(text)));
      final files = [
        file('amazing-grace.cho', source),
        file(
          'morning-light.cho',
          '{title: Morning Light}\n{key: D}\n'
              '{sov: ${lang == 'de' ? 'Strophe' : 'Verse'} 1}\n'
              '[D]Morning light on the hill\n{eov}\n',
        ),
        file(
          'washed.cho',
          '{title: Washed}\n{c: Chorus} (a cappella)\n[G]la\n',
        ),
      ];
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: TextButton(
                    onPressed: () => showImportDialog(
                      context,
                      pick: ({extensions}) async => files,
                    ),
                    child: const Text('import'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('import'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(lang == 'de' ? 'Dateien auswählen' : 'Choose files'),
      );
      // The import writes to the database outside the fake clock.
      final report = find.byKey(const Key('import-problems'));
      for (var i = 0; i < 100 && report.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(report, findsOneWidget);
      await shot(tester, '${lang}_23b_import_labels');
      await app.dispose(tester);
    });
  }

  // The import dialog with "Open after import" (#1027).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('import dialog $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: TextButton(
                    onPressed: () => showImportDialog(
                      context,
                      pick: ({extensions}) async => const [],
                    ),
                    child: const Text('import'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('import'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('import-open-after')), findsOneWidget);
      // Tags for every imported song (#1554).
      await tester.enterText(
        find.byKey(const ValueKey('tags-input')),
        lang == 'de' ? 'Weihnachten 2026,' : 'Christmas 2026,',
      );
      await tester.pumpAndSettle();
      expect(find.byType(InputChip), findsOneWidget);
      await shot(tester, '${lang}_47a_import_dialog');
      await app.dispose(tester);
    });
  }

  // Keys suggested from the chords in the import report (#925).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('import key suggestions $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      ImportFile file(String name, String text) =>
          ImportFile(name, Uint8List.fromList(utf8.encode(text)));
      final files = [
        file(
          'amazing-grace.cho',
          '{title: Amazing Grace}\n'
              'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n'
              'That [G]saved a [Em]wretch like [D]me\n'
              'Was [Em]blind but [D]now I [G]see\n',
        ),
        file(
          'house-of-the-rising-sun.cho',
          '{title: House of the Rising Sun}\n'
              'There [Am]is a [C]house in [D]New Or[F]leans\n'
              'They [Am]call the [C]Rising [E]Sun\n'
              'And it\'s [Am]been the [C]ruin of [D]many a poor [F]boy\n'
              'And [Am]God, I [E]know I\'m [Am]one\n',
        ),
        file(
          'morning-light.cho',
          '{title: Morning Light}\n'
              '[Am]Morning [F]light on the [C]hill, the [G]sun is [Am]rising\n',
        ),
      ];
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: TextButton(
                    onPressed: () => showImportDialog(
                      context,
                      pick: ({extensions}) async => files,
                    ),
                    child: const Text('import'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('import'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(lang == 'de' ? 'Dateien auswählen' : 'Choose files'),
      );
      // The import writes to the database outside the fake clock.
      final keys = find.byKey(const Key('import-key-suggestions'));
      for (var i = 0; i < 100 && keys.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(keys, findsOneWidget);
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_47b_import_keys');
      await app.dispose(tester);
    });
  }
}

const _songSelectDirectives = '''{title: Amazing Grace}
{artist: John Newton}
{key: G}
{ccli_license: 1234567}
{ccli: 7654321}
{copyright: Public Domain}
{footer: For use solely with the SongSelect Terms of Use.}

{start_of_verse: label="Verse 1"}
A[G]mazing grace, how [C]sweet the [G]sound
That saved a wretch like [D]me
{end_of_verse}
''';

const _ccliFooter = '''{title: Amazing Grace}
{artist: John Newton}
{key: G}

{start_of_verse: label="Verse 1"}
A[G]mazing grace, how [C]sweet the [G]sound
That saved a wretch like [D]me
{end_of_verse}

CCLI Song # 1234567
© Public Domain
For use solely with the SongSelect® Terms of Use. All rights reserved. www.ccli.com
CCLI License # 7654321
''';

const _ccliFooterDe = '''{title: Amazing Grace}
{artist: John Newton}
{key: G}

{start_of_verse: label="Strophe 1"}
A[G]mazing grace, how [C]sweet the [G]sound
That saved a wretch like [D]me
{end_of_verse}

CCLI-Liednummer 1234567
© Public Domain
Nur zur Verwendung gemäss den SongSelect® Nutzungsbedingungen. Alle Rechte vorbehalten. www.ccli.com
CCLI-Lizenznummer 7654321
''';

const _headings = '''{title: Amazing Grace}
{artist: John Newton}
{key: G}

{comment: Verse 1}
A[G]mazing grace, how [C]sweet the [G]sound
That saved a wretch like [D]me

{comment: Chorus}
I [G]once was [G7]lost, but [C]now am [G]found
Was [Em]blind, but [D]now I [G]see
''';

const _headingsDe = '''{title: Amazing Grace}
{artist: John Newton}
{key: G}

{comment: Strophe 1}
A[G]mazing grace, how [C]sweet the [G]sound
That saved a wretch like [D]me

{comment: Refrain}
I [G]once was [G7]lost, but [C]now am [G]found
Was [Em]blind, but [D]now I [G]see
''';

const _ccliBars = '''{title: Amazing Grace}
{artist: John Newton}
{key: G}

{comment: Intro}
[|][G] [.] [G/B] [.][|][C2] [.] [G] [.][|]

{start_of_verse: label="Verse 1"}
A[G]mazing grace, how [C]sweet the [G]sound
That saved a wretch like [D]me
{end_of_verse}

{comment: Turnaround}
[|][Em] [D] [C] [.][|][G] [.] [.] [.][|]
''';

const _ccliBarsDe = '''{title: Amazing Grace}
{artist: John Newton}
{key: G}

{comment: Intro}
[|][G] [.] [G/B] [.][|][C2] [.] [G] [.][|]

{start_of_verse: label="Strophe 1"}
A[G]mazing grace, how [C]sweet the [G]sound
That saved a wretch like [D]me
{end_of_verse}

{comment: Zwischenspiel}
[|][Em] [D] [C] [.][|][G] [.] [.] [.][|]
''';

const _shortLabels = '''{title: Amazing Grace}
{artist: John Newton}
{key: G}

{start_of_verse: Verse 1}
A[G]mazing [G7]grace, how [C]sweet the [G]sound
That saved a wretch like [D]me
{end_of_verse}

{soc: Chorus}
I [G]once was [G7]lost, but [C]now am [G]found
Was [Em]blind, but [D]now I [G]see
{eoc}

{start_of_verse: label="Verse 2"}
'Twas [G]grace that [G7]taught my [C]heart to [G]fear
{end_of_verse}
''';

const _shortLabelsDe = '''{title: Amazing Grace}
{artist: John Newton}
{key: G}

{start_of_verse: Strophe 1}
A[G]mazing [G7]grace, how [C]sweet the [G]sound
That saved a wretch like [D]me
{end_of_verse}

{soc: Refrain}
I [G]once was [G7]lost, but [C]now am [G]found
Was [Em]blind, but [D]now I [G]see
{eoc}

{start_of_verse: label="Strophe 2"}
'Twas [G]grace that [G7]taught my [C]heart to [G]fear
{end_of_verse}
''';

const _germanLabels = '''{title: Grosser Gott, wir loben dich}
{key: F}

{start_of_verse: label="Strophe 1"}
[F]Grosser Gott, wir [C]loben [F]dich
{end_of_verse}

{start_of_chorus: label="Refrain"}
[Bb]Herr, wir [F]preisen [C]deine [F]Stärke
{end_of_chorus}

{start_of_verse: label="Strophe 2"}
[F]Alles, was dich [C]preisen [F]kann
{end_of_verse}
''';

const _barMarks = '''{title: Highway Lights}
{key: Bb}
{tempo: 120}

{start_of_verse: label="Verse 1"}
[Bb]Down the highway, [Eb]engine roaring
[F]Every mile a [Bb]new beginning
{end_of_verse}

{start_of_verse: label="Interlude"}
[|:] [Eb]Whoa [Gm7]oh [|] [F]Carry me [Bb]home [:|]
{end_of_verse}
''';

const _longGridRows = '''{title: Highway Lights}
{key: Bb}
{tempo: 120}

{start_of_grid label="Intro"}
| Bb5 . . . | Bb5 . . . | Bb5 . . . | Bb5 . . . | Bb5 . . . | Bb5 . . . | Bb5 . . . | Bb5 . . . |
{end_of_grid}

{start_of_verse: label="Verse 1"}
[Bb5]Down the highway, [Eb]engine roaring
[F]Every mile a [Bb5]new beginning
{end_of_verse}

{start_of_grid label="Outro"}
| Eb . F . | Bb5 . . . | Eb . F . | Bb5 . . . | Gm . . . | F . . . :| x2
{end_of_grid}
''';
