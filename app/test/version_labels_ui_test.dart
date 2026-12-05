import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/database.dart' show SongEntry;
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/ui/songs/language_versions.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

const english = '''
{title: River}
{artist: Ann}
{key: D}
I walk along the river and you are always there with me,
when the wind is in the willows and the night is calling me.
You are my light, and all the stars will shine for you.''';

const german = '''
{title: Fluss}
{artist: Ann}
{key: D}
Ich gehe durch die Nacht und du bist immer bei mir,
wenn der Wind über das Land zieht, singe ich mit dir.
Du bist mein Licht, auch wenn die Sterne nicht mehr scheinen.''';

SongEntry _entry(String title, String? language, [String? label]) => SongEntry(
  id: title,
  libraryId: 'l',
  chordproSource: '',
  title: title,
  chordproProblems: 0,
  chordproConversions: 0,
  revision: 0,
  updatedAt: DateTime(2026),
  deleted: false,
  purged: false,
  detectedLanguage: language,
  versionLabel: label,
);

/// Versions with labels (ADR-0077, #1511): how a version is named, and
/// setting the label in the versions picker.
void main() {
  group('versionName', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    List<String> names(List<SongEntry> versions) => [
      for (final v in versions) versionName(l10n, v, versions),
    ];

    test('the language alone when no other version has it', () {
      expect(
        names([_entry('Fluss', 'de', 'Acoustic'), _entry('River', 'en')]),
        ['German', 'English'],
      );
    });

    test('the label alone when all versions share one language', () {
      expect(
        names([
          _entry('River', 'en'),
          _entry('River (acoustic)', 'en', 'Acoustic'),
          _entry('River (short)', 'en', 'Short'),
        ]),
        ['River', 'Acoustic', 'Short'],
      );
    });

    test('language and label when some versions share a language; the one '
        'without a label is the language', () {
      expect(
        names([
          _entry('Fluss', 'de'),
          _entry('Fluss (akustisch)', 'de', 'Akustik'),
          _entry('River', 'en'),
        ]),
        ['German', 'German · Akustik', 'English'],
      );
    });

    test('the title when neither language nor label sets it apart', () {
      expect(
        names([
          _entry('Fluss', 'de'),
          _entry('Fluss 2', 'de'),
          _entry('Fluss 3', 'de', 'Live'),
          _entry('Fluss 4', 'de', 'Live'),
          _entry('River', 'en'),
        ]),
        ['Fluss', 'Fluss 2', 'Fluss 3', 'Fluss 4', 'English'],
      );
    });

    test('versions without a known language are named by their label', () {
      expect(
        names([
          _entry('A', null, 'Short'),
          _entry('B', 'other'),
          _entry('River', 'en'),
        ]),
        ['Short', 'B', 'English'],
      );
      expect(
        versionName(l10n, _entry('', null), [_entry('', null)]),
        'Untitled',
      );
    });
  });

  test('within a language the version without a label comes first', () {
    final ordered = orderedLanguageVersions([
      _entry('C', 'en', 'Short'),
      _entry('B', 'en', 'acoustic'),
      _entry('A', 'en'),
      _entry('D', 'de', 'Live'),
    ], 'de');
    expect([for (final s in ordered) s.title], ['D', 'A', 'B', 'C']);
  });

  Future<void> openPicker(WidgetTester tester, String title) async {
    await tester.tap(find.text('Songs').first);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining(title).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('song-link-version')));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('language-versions-save')));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
  }

  testWidgets(
    'labels are set in the picker, name the versions and are undone',
    (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'});
      final (en, acoustic) = (await tester.runAsync(() async {
        final en = await app.songs.createSong(source: english);
        final acoustic = await app.songs.createSong(
          source: english.replaceFirst('River', 'River unplugged'),
        );
        await app.songs.linkLanguageVersions(en, acoustic);
        return (en, acoustic);
      }))!;
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      await openPicker(tester, 'River');

      final saveButton = find.byKey(const Key('language-versions-save'));
      expect(tester.widget<TextButton>(saveButton).onPressed, isNull);
      // The song itself is listed with the linked versions.
      expect(find.byKey(const Key('language-version-self')), findsOneWidget);
      expect(find.text('This song'), findsOneWidget);

      // A suggestion fills the field.
      await tester.tap(find.byKey(ValueKey('version-label-$acoustic')));
      await tester.pumpAndSettle();
      expect(find.text('Label for River unplugged'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('text-suggestion-Acoustic')));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(ValueKey('version-label-$acoustic')),
          matching: find.text('Acoustic'),
        ),
        findsOneWidget,
      );
      expect(tester.widget<TextButton>(saveButton).onPressed, isNotNull);

      // The song's own label is typed and trimmed.
      await tester.tap(find.byKey(ValueKey('version-label-$en')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '  Band ');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      await save(tester);
      expect(find.text('Versions saved'), findsOneWidget);
      Future<(String?, String?)> labels() async => (await tester.runAsync(
        () async => (
          (await app.songs.getSong(en))!.versionLabel,
          (await app.songs.getSong(acoustic))!.versionLabel,
        ),
      ))!;
      expect(await labels(), ('Band', 'Acoustic'));
      await tester.pumpAndSettle();
      // Both are English: the chips name the versions by their labels.
      final chips = find.byKey(const Key('language-versions'));
      expect(
        find.descendant(of: chips, matching: find.text('Band')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: chips, matching: find.text('Acoustic')),
        findsOneWidget,
      );
      // One language: not the translate icon.
      expect(
        find.descendant(of: chips, matching: find.byIcon(Icons.translate)),
        findsNothing,
      );

      // Undo writes several times outside the test clock, and each write
      // refreshes the lists on it: wait and pump in turns until all is done.
      await tester.runAsync(() async {
        await tester.tap(find.text('Undo'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      for (var i = 0; i < 5; i++) {
        await tester.pumpAndSettle();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      }
      await tester.pumpAndSettle();
      expect(await labels(), (null, null));
      await app.dispose(tester);
    },
  );

  testWidgets('Create version asks for the label and opens the new version '
      'in the editor (#1516)', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final en = (await tester.runAsync(
      () => app.songs.createSong(source: english),
    ))!;
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Songs').first);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('River').first);
    await tester.pumpAndSettle();

    Future<void> openDialog() async {
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const Key('song-create-version')));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();
    }

    // Cancelled: nothing is created.
    await openDialog();
    expect(find.text('New version of River'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(
      await tester.runAsync(() => app.db.select(app.db.songs).get()),
      hasLength(1),
    );

    await openDialog();
    await tester.tap(find.byKey(const ValueKey('text-suggestion-Acoustic')));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    for (var i = 0; i < 5; i++) {
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
    }
    await tester.pumpAndSettle();
    expect(find.byType(SongEditorScreen), findsOneWidget);

    final all = (await tester.runAsync(
      () => app.db.select(app.db.songs).get(),
    ))!;
    expect(all, hasLength(2));
    final created = all.firstWhere((s) => s.id != en);
    final original = all.firstWhere((s) => s.id == en);
    expect(created.versionLabel, 'Acoustic');
    expect(created.chordproSource, english);
    expect(original.workId, isNotNull);
    expect(created.workId, original.workId);
    await app.dispose(tester);
  });

  testWidgets('a label is removed again, and the label used in the library '
      'is suggested', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final (en, de) = (await tester.runAsync(() async {
      final en = await app.songs.createSong(source: english);
      final de = await app.songs.createSong(source: german);
      await app.songs.linkLanguageVersions(en, de);
      await app.songs.setVersionLabel(de, 'Unplugged');
      return (en, de);
    }))!;
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    await openPicker(tester, 'River');

    await tester.tap(find.byKey(ValueKey('version-label-$en')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('text-suggestion-Unplugged')),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ValueKey('version-label-$de')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(ValueKey('version-label-$de')),
        matching: find.text('Label …'),
      ),
      findsOneWidget,
    );
    await save(tester);
    expect(
      (await tester.runAsync(() => app.songs.getSong(de)))!.versionLabel,
      isNull,
    );
    await app.dispose(tester);
  });

  testWidgets('on a phone, a tap on a chip names the version', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final (en, de) = (await tester.runAsync(() async {
      final en = await app.songs.createSong(source: english);
      final de = await app.songs.createSong(source: german);
      await app.songs.linkLanguageVersions(en, de);
      return (en, de);
    }))!;
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    await openPicker(tester, 'River');

    await tester.tap(find.byKey(const Key('language-version-self')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('text-suggestion-Short')));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('This song · Short'), findsOneWidget);

    await tester.tap(find.byKey(ValueKey('language-version-chosen-$de')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('text-suggestion-Live')));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Fluss · Live'), findsOneWidget);

    await save(tester);
    expect(
      (await tester.runAsync(() => app.songs.getSong(en)))!.versionLabel,
      'Short',
    );
    expect(
      (await tester.runAsync(() => app.songs.getSong(de)))!.versionLabel,
      'Live',
    );
    await app.dispose(tester);
  });

  testWidgets('the song list shows the label as a tag and marks versions in '
      'one language with a neutral icon (#1512)', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.runAsync(() async {
      final en = await app.songs.createSong(source: english);
      final acoustic = await app.songs.createSong(
        source: english.replaceFirst('River', 'River unplugged'),
      );
      await app.songs.linkLanguageVersions(en, acoustic);
      await app.songs.setVersionLabel(acoustic, 'Acoustic');
    });
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Songs').first);
    await tester.pumpAndSettle();
    // One language in the library: no language tags, but the label.
    expect(find.byKey(const ValueKey('song-language-tag')), findsNothing);
    final tag = find.byKey(const ValueKey('song-version-label-tag'));
    expect(tag, findsOneWidget);
    expect(
      find.descendant(of: tag, matching: find.text('Acoustic')),
      findsOneWidget,
    );
    expect(find.byTooltip('Label: Acoustic'), findsOneWidget);
    final hints = find.byKey(const ValueKey('song-status-versions'));
    expect(hints, findsNWidgets(2));
    expect(
      find.descendant(of: hints, matching: find.byIcon(Icons.layers_outlined)),
      findsNWidgets(2),
    );
    expect(find.byTooltip('One other version'), findsNWidgets(2));
    await app.dispose(tester);
  });
}
