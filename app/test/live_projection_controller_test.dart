import 'package:chordpro/chordpro.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/database.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/ui/live/live_projection.dart';
import 'package:setding/ui/live/live_screen.dart';

import 'projection_controller_test.dart' show FakeProjectionHost;

// The projection coordination of live mode, extracted from live_screen.dart
// (#1202).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  SongEntry song(
    String id,
    String source, {
    String? language,
    String? detected,
    String? label,
    String? title,
  }) => SongEntry(
    id: id,
    libraryId: 'l',
    chordproSource: source,
    title: title ?? id,
    versionLabel: label,
    chordproProblems: 0,
    chordproConversions: 0,
    revision: 0,
    updatedAt: DateTime(2026),
    deleted: false,
    purged: false,
    language: language,
    detectedLanguage: detected,
  );

  const verses =
      '{start_of_verse: V1}\nOne\n{end_of_verse}\n'
      '{start_of_verse: V2}\nTwo\n{end_of_verse}\n';

  late FakeProjectionHost host;
  late AppSettings settings;
  late List<SongEntry> versions;
  late List<String> tokens;
  int? section;

  LiveProjection make(List<LiveItem> items) {
    final projection = LiveProjection(
      host: () => host,
      items: items,
      settings: () => settings,
      l10n: () => lookupAppLocalizations(const Locale('en')),
      token: () => 'token',
      renewToken: () {
        tokens.add('renewed');
        return 'renewed';
      },
      languageVersions: (_) async => versions,
      parse: parseChordPro,
      section: (_) => section,
      template: () async => '<html></html>',
    );
    addTearDown(projection.dispose);
    return projection;
  }

  setUp(() {
    host = FakeProjectionHost();
    settings = const AppSettings();
    versions = const [];
    tokens = [];
    section = null;
  });

  test('starts with the token and shows the items of live mode', () async {
    final projection = make([
      LiveItem.song(song('a', verses)),
      const LiveItem.marker(null, 'Break'),
    ]);
    var notified = 0;
    projection.addListener(() => notified++);
    expect(projection.running, isFalse);
    projection.show(0);
    expect(host.sent, isEmpty, reason: 'not started');

    await projection.start(lang: 'en');
    expect(projection.running, isTrue);
    expect(host.tokens, ['token']);
    projection.show(0);
    expect(host.last['lines'], ['One']);
    expect(notified, greaterThan(0));

    projection.show(1);
    expect(host.last['blank'], isTrue, reason: 'markers blank by default');

    await projection.renew();
    expect(tokens, ['renewed']);
    expect(host.tokens.last, 'renewed');
  });

  test('never shows the notes of a marker (ADR-0087)', () async {
    for (final asText in [false, true]) {
      settings = AppSettings(projectionMarkersAsText: asText);
      final projection = make([
        LiveItem.song(song('a', verses)),
        const LiveItem.marker(null, 'Reading', details: 'Only for the band'),
      ]);
      await projection.start(lang: 'en');
      projection.show(0);
      projection.show(1);
      expect('${host.last}', asText ? contains('Reading') : isNotEmpty);
      expect('${host.sent}', isNot(contains('Only for the band')));
    }
  });

  test('pairs the song with its version in the second language', () async {
    settings = const AppSettings(projectionSecondLanguage: 'de');
    versions = [
      song('b', '{start_of_verse}\nEins\n{end_of_verse}\n', language: 'de'),
    ];
    final projection = make([LiveItem.song(song('a', verses, language: 'en'))]);
    await projection.start(lang: 'en');
    projection.show(0);
    await pumpEventQueue();
    expect(host.last['second'], ['Eins']);
  });

  group('several versions in the second language (ADR-0077, #1513)', () {
    SongEntry de(String id, {String? label, String? title}) =>
        song(id, '', language: 'de', label: label, title: title);
    String? chosen(SongEntry on, List<SongEntry> versions) =>
        secondLanguageVersion(on, versions, 'de')?.id;

    test('the version with the same label as the song on stage wins', () {
      final stage = song('en', '', language: 'en', label: 'Acoustic');
      expect(
        chosen(stage, [
          stage,
          de('plain'),
          de('live', label: 'Live'),
          de('acoustic', label: 'Acoustic'),
        ]),
        'acoustic',
      );
    });

    test('then the version without a label', () {
      final stage = song('en', '', language: 'en', label: 'Acoustic');
      expect(
        chosen(stage, [de('live', label: 'Live'), de('plain'), stage]),
        'plain',
      );
      // A song without a label is paired with the one without a label.
      final unlabelled = song('en', '', language: 'en');
      expect(
        chosen(unlabelled, [de('acoustic', label: 'Acoustic'), de('plain')]),
        'plain',
      );
    });

    test('then the first by title, whatever the order of the versions', () {
      final stage = song('en', '', language: 'en');
      final live = de('1', label: 'Live', title: 'Zebra');
      final short = de('2', label: 'Short', title: 'Alpha');
      expect(chosen(stage, [live, short]), '2');
      expect(chosen(stage, [short, live]), '2');
    });

    test('none without a version in that language, and never the song '
        'itself', () {
      final stage = song('de', '', language: 'de', label: 'Live');
      expect(chosen(stage, [stage, song('fr', '', language: 'fr')]), isNull);
    });

    test('the projection shows the chosen version', () async {
      settings = const AppSettings(projectionSecondLanguage: 'de');
      versions = [
        song(
          'live',
          '{start_of_verse}\nLive\n{end_of_verse}\n',
          language: 'de',
          label: 'Live',
        ),
        song(
          'acoustic',
          '{start_of_verse}\nAkustisch\n{end_of_verse}\n',
          language: 'de',
          label: 'Acoustic',
        ),
      ];
      final projection = make([
        LiveItem.song(song('a', verses, language: 'en', label: 'Acoustic')),
      ]);
      await projection.start(lang: 'en');
      projection.show(0);
      await pumpEventQueue();
      expect(host.last['second'], ['Akustisch']);
    });
  });

  group('a language that is only detected counts (#1528)', () {
    const eins = '{start_of_verse}\nEins\n{end_of_verse}\n';

    test('a version in the detected second language is paired', () async {
      settings = const AppSettings(projectionSecondLanguage: 'de');
      versions = [song('b', eins, detected: 'de')];
      final projection = make([
        LiveItem.song(song('a', verses, detected: 'en')),
      ]);
      await projection.start(lang: 'en');
      projection.show(0);
      await pumpEventQueue();
      expect(host.last['second'], ['Eins']);
    });

    test('a song detected in the second language is shown alone', () async {
      settings = const AppSettings(projectionSecondLanguage: 'de');
      versions = [song('b', eins, language: 'de', label: 'Live')];
      final projection = make([
        LiveItem.song(song('a', verses, detected: 'de')),
      ]);
      await projection.start(lang: 'en');
      projection.show(0);
      await pumpEventQueue();
      expect(host.last['second'], anyOf(isNull, isEmpty));
    });

    test('the language set by hand wins over the detected one', () {
      final stage = song('en', '', language: 'en');
      final byHand = song('1', '', language: 'fr', detected: 'de');
      final found = song('2', '', detected: 'de');
      expect(secondLanguageVersion(stage, [byHand, found], 'de')?.id, '2');
      expect(secondLanguageVersion(stage, [byHand, found], 'fr')?.id, '1');
    });
  });

  test('page turns move the slides when the setting is on (#1181)', () async {
    final projection = make([LiveItem.song(song('a', verses))]);
    await projection.start(lang: 'en');
    projection.show(0);
    expect(projection.turnSlide(forward: true), isFalse, reason: 'off');

    settings = const AppSettings(projectionTurnsSlides: true);
    expect(projection.turnSlide(forward: true), isTrue);
    expect(host.last['lines'], ['Two']);
    expect(projection.turnSlide(forward: true), isFalse, reason: 'last');

    // Turning back into the song ends at its last slide.
    projection.itemShown(0, back: true);
    expect(host.last['lines'], ['Two']);
    projection.itemShown(0, back: false);
    expect(host.last['lines'], ['One']);
  });

  test('a new second language shows the item again', () async {
    final projection = make([LiveItem.song(song('a', verses))]);
    projection.settingsChanged(null, settings, 0);
    expect(host.sent, isEmpty, reason: 'not started');
    await projection.start(lang: 'en');
    final sent = host.sent.length;
    projection.settingsChanged(
      settings,
      settings.copyWith(projectionSecondLanguage: 'fr'),
      0,
    );
    expect(host.sent.length, greaterThan(sent));
  });
}
