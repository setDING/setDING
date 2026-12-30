import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/ui/settings/settings_layout.dart';
import 'package:setding/ui/settings/settings_search.dart';
import 'package:setding/ui/settings_screen.dart';

import 'test_app.dart';

/// The search in the settings (#1462).
void main() {
  group('the index', () {
    // The categories with settings; the account and the organizations and
    // bands list the account and its organizations instead.
    const exempt = {SettingsCategory.account, SettingsCategory.bands};

    // Every option shown, as in settings_layout_test.dart.
    final setups = <String, Map<String, Object>>{
      'drums': {
        'instrument': 'drums',
        'click': true,
        'developerMode': true,
        'proPresenterEnabled': true,
        'projectionEnabled': true,
      },
      'keyboard': {'instrument': 'keyboard', 'midiEnabled': true},
      'bass': {'instrument': 'bass', 'bassStrings': 5},
      'violin': {'instrument': 'violin', 'violinChords': 'fullChord'},
    };

    for (final MapEntry(key: name, value: prefs) in setups.entries) {
      testWidgets('$name: every option can be found', (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        final app = await TestApp.create(prefs: {'language': 'de', ...prefs});
        await tester.pumpWidget(app.build(home: const SettingsScreen()));
        await tester.pumpAndSettle();
        final l10n = AppLocalizations.of(
          tester.element(find.byType(SettingsScreen)),
        );
        final index = {
          for (final e in settingsSearchEntries(l10n)) (e.category, e.title),
        };
        // Tiles that show a state, not an option.
        final states = {
          l10n.settingsMidiNotConnected,
          l10n.settingsDevelopmentNoteTitle,
        };

        for (final category in SettingsCategory.values) {
          if (exempt.contains(category) ||
              (category == SettingsCategory.development && name != 'drums') ||
              (category == SettingsCategory.midi && name != 'keyboard')) {
            continue;
          }
          await openSettingsCategory(tester, category);
          final listed = find
              .descendant(
                of: find.byType(SettingsScreen),
                matching: find.byType(ListTile),
              )
              .evaluate()
              .toSet();
          for (final e in find.byType(ListTile).evaluate()) {
            if (listed.contains(e)) continue;
            final title = (e.widget as ListTile).title;
            if (title is! Text || title.data == null) continue;
            final text = title.data!;
            var inSection = false;
            e.visitAncestorElements((a) {
              inSection = a.widget is SettingsSection;
              return !inSection;
            });
            if (!inSection ||
                states.contains(text) ||
                text.startsWith(l10n.settingsStorageUsed(''))) {
              continue;
            }
            expect(
              index.contains((category, text)),
              isTrue,
              reason: '$category: "$text" is missing in settingsSearchEntries',
            );
          }
          tester.state<NavigatorState>(find.byType(Navigator).last).pop();
          await tester.pumpAndSettle();
        }
        await app.dispose(tester);
      });
    }
  });

  testWidgets('matches every word, ignoring case and accents', (tester) async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final fr = await AppLocalizations.delegate.load(const Locale('fr'));
    bool all(SettingsCategory _) => true;

    final font = searchSettings(en, 'FONT size', visible: all);
    expect(font.options.map((e) => (e.category, e.title)), [
      (SettingsCategory.general, en.settingsEditorFontSize),
      (SettingsCategory.live, en.settingsFontSize),
    ]);
    // A category whose hint names the option: Nashville is a chord view.
    expect(searchSettings(en, 'nashville', visible: all).categories, [
      SettingsCategory.display,
    ]);
    // "theme" finds "Thème" in French.
    expect(
      searchSettings(fr, 'theme', visible: all).options.map((e) => e.title),
      contains(fr.settingsTheme),
    );
    // Hidden categories are left out.
    expect(
      searchSettings(
        en,
        'midi',
        visible: (c) => c != SettingsCategory.midi,
      ).options.where((e) => e.category == SettingsCategory.midi),
      isEmpty,
    );
    expect(searchSettings(en, '  ', visible: all).options, isEmpty);
  });

  Future<TestApp> pumpSettings(WidgetTester tester, Size size) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'projectionEnabled': true},
    );
    await tester.pumpWidget(app.build(home: const SettingsScreen()));
    await tester.pumpAndSettle();
    return app;
  }

  Future<void> search(WidgetTester tester, String query) async {
    await tester.tap(find.byKey(const Key('settings-search')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, query);
    await tester.pumpAndSettle();
  }

  /// Whether the tile titled [title] is on the screen.
  bool onScreen(WidgetTester tester, String title) {
    final tile = find.ancestor(
      of: find.text(title),
      matching: find.byType(ListTile),
    );
    if (tile.evaluate().isEmpty) return false;
    final rect = tester.getRect(tile.first);
    final view = tester.view.physicalSize / tester.view.devicePixelRatio;
    return rect.top >= 0 && rect.bottom <= view.height;
  }

  testWidgets('on a phone a result opens its category at the option', (
    tester,
  ) async {
    final app = await pumpSettings(tester, const Size(360, 780));
    await search(tester, 'turning pages');
    const option = 'Turning pages moves the slides';
    await tester.tap(
      find.byKey(const Key('settings-search-option-live-$option')),
    );
    await tester.pumpAndSettle();
    // The category's page, scrolled to the option far down.
    expect(find.text('Screen & live mode'), findsWidgets);
    expect(onScreen(tester, option), isTrue);
    await app.dispose(tester);
  });

  testWidgets('on a tablet a result selects its category at the option', (
    tester,
  ) async {
    final app = await pumpSettings(tester, const Size(1280, 800));
    await search(tester, 'copyright');
    await tester.tap(
      find.byKey(const Key('settings-search-option-live-Copyright')),
    );
    await tester.pumpAndSettle();
    final live = tester.widget<ListTile>(
      find.byKey(const Key('settings-category-live')),
    );
    expect(live.selected, isTrue);
    expect(onScreen(tester, 'Copyright'), isTrue);
    await app.dispose(tester);
  });

  testWidgets('says so when nothing matches', (tester) async {
    final app = await pumpSettings(tester, const Size(360, 780));
    await search(tester, 'xylophone');
    expect(find.byKey(const Key('settings-search-empty')), findsOneWidget);
    await app.dispose(tester);
  });
}
