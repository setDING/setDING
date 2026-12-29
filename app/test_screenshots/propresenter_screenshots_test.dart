// Screenshots of the export of a set to ProPresenter (ADR-0086). See
// screenshot_support.dart.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/marker_icons.dart';
import 'package:setding/propresenter/propresenter_client.dart';
import 'package:setding/ui/sets/set_screen.dart';

import '../test/propresenter_fake.dart';
import '../test/test_app.dart';

import 'screenshot_support.dart';

void main() {
  setUpScreenshots();

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    final de = lang == 'de';
    final prefs = <String, Object>{
      'language': lang,
      'themeMode': dark ? 'dark' : 'light',
      'proPresenterEnabled': true,
      'proPresenterAddress': '192.168.1.50:1025',
      'proPresenterPlaylistName': '{yyyy}-{mm}-{dd}-{name}',
    };
    FakeProPresenter proPresenter() => FakeProPresenter()
      ..version = 'ProPresenter 22.1'
      ..presentations = [
        'Amazing Grace',
        'Be Thou My Vision',
        'Holy, Holy, Holy (1861)',
        'Morning Light',
        'Morning Has Broken',
      ];

    screenshotTest('propresenter settings $lang', (tester) async {
      tester.view.physicalSize = const Size(1600, 1500);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(prefs: prefs);
      final pro = proPresenter();
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            extra: [
              proPresenterHttpProvider.overrideWithValue(() => pro.client),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-category-live')));
      await tester.pumpAndSettle();
      final button = find.byKey(
        const Key('settings-propresenter-connection-test'),
      );
      await tester.scrollUntilVisible(
        button,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Scrollable.ensureVisible(
          tester.element(find.byKey(const Key('settings-propresenter'))),
        ),
      );
      await shot(tester, '${lang}_72_settings_propresenter');
      await app.dispose(tester);
    });

    screenshotTest('propresenter export $lang', (tester) async {
      tester.view.physicalSize = const Size(1600, 1800);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(prefs: prefs);
      final set = (await tester.runAsync(() async {
        final set = await app.sets.createSet(
          name: de ? 'Gottesdienst' : 'Service',
          gigDate: DateTime(2027, 6, 20),
        );
        final songs = [
          for (final title in [
            'Morning Light',
            'Holy, Holy, Holy',
            'Amazing Grace',
            'Song of the River',
          ])
            await app.songs.createSong(source: '{title: $title}'),
        ];
        await app.sets.addSongs(set, songs.sublist(0, 2));
        await app.sets.addMarker(
          set,
          MarkerIcons.announcement,
          de ? 'Predigt' : 'Sermon',
        );
        await app.sets.addSongs(set, songs.sublist(2));
        return set;
      }))!;
      final pro = proPresenter();
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: SetScreen(setId: set),
            extra: [
              proPresenterHttpProvider.overrideWithValue(() => pro.client),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(PopupMenuButton<String>),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('set-export-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('export-format-proPresenter')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_72b_propresenter_format');
      await tester.tap(find.byKey(const Key('set-export-start')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_72c_propresenter_preview');
      await tester.tap(find.byKey(const Key('propresenter-entry-4')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('propresenter-search')),
        'morning',
      );
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_72d_propresenter_choose');
      await tester.tap(find.byType(TextButton).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('propresenter-export')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_72e_propresenter_done');
      await app.dispose(tester);
    });
  }
}
