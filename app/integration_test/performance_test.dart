// Performance scenarios on a real device (issue #270), run with `make perf`
// (flutter drive --profile, docs/development/performance.md).
//
// Seeds a large local library on the first run (songs, a set of 30 songs
// with PDF sheet music) and records timelines of the stage-relevant paths:
// song list scrolling and search, live mode page turns in portrait and
// landscape, a running beat, and typing in the editor. The driver
// (test_driver/perf_driver.dart) writes the summaries to build/perf/.
//
// Runs in the app's own data directory: `make perf` builds it as an
// application of its own (app.setding.itest), next to any installation.
import 'dart:io';
import 'dart:math';
import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:setding/app.dart';
import 'package:setding/audio/microphone.dart';
import 'package:setding/bootstrap/platform_services.dart';
import 'package:setding/data/attachment_storage.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/data/storage_providers.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/sync/auth_providers.dart';
import 'package:setding/ui/home_screen.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';
import 'package:setding/ui/songs/songs_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'click_latency.dart';

/// Songs in the library; the set uses the first ones.
const _librarySize = 400;
const _setSize = 30;
const _seedKey = 'perfSeeded';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  final memory = <String, Object>{};

  void recordMemory(String step) => memory[step] = {
    'rssMb': ProcessInfo.currentRss ~/ (1024 * 1024),
    'maxRssMb': ProcessInfo.maxRss ~/ (1024 * 1024),
  };

  testWidgets(
    'performance scenarios',
    (tester) async {
      final services = await openPlatformServices();
      final prefs = await SharedPreferences.getInstance();
      // No demo song and no sync: only the seeded data is measured.
      await prefs.setBool('demoSeeded', true);
      final seed = await _seed(services.db, services.storage, prefs);
      // Personal settings, loaded before the UI as in main() (ADR-0027).
      final userSettings = await UserSettingsStore.open(services.db, prefs);
      recordMemory('afterSeed');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            databaseProvider.overrideWithValue(services.db),
            userSettingsStoreProvider.overrideWithValue(userSettings),
            attachmentStorageProvider.overrideWithValue(services.storage),
            sessionStoreProvider.overrideWithValue(services.sessionStore),
          ],
          child: const SetdingApp(),
        ),
      );
      await _settle(tester);
      recordMemory('start');

      // The song list and the search in portrait (one column on a tablet),
      // whatever position the device was left in: in landscape, the
      // keyboard did not resize the app on the test tablet, so the frames
      // while it opens were not measured (#297).
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
      await tester.pump(const Duration(seconds: 2));
      await _settle(tester);

      if (_runs('song_list_scroll')) {
        // Song list: scroll through the library.
        await tester.tap(find.byKey(const Key('nav-songs')));
        await _settle(tester);
        final list = find
            .descendant(
              of: find.byType(SongsScreen),
              matching: find.byType(Scrollable),
            )
            .first;
        // A fling has many frames: four per part.
        await _trace(binding, 'song_list_scroll', 12, perPart: 4, (i) async {
          // Six flings down, then six up.
          final down = i < 6;
          await tester.fling(list, Offset(0, down ? -1200 : 1200), 4000);
          await _settle(tester);
        });
        recordMemory('songList');
      }

      if (_runs('song_search')) {
        // Search: typed letter by letter, then cleared.
        final field = find.descendant(
          of: find.byType(SearchBar),
          matching: find.byType(EditableText),
        );
        const queries = ['night', 'train home', 'zz', 'love'];
        await _trace(binding, 'song_search', queries.length, (i) async {
          final query = queries[i];
          for (var n = 1; n <= query.length; n++) {
            await tester.enterText(field, query.substring(0, n));
            await tester.pump(const Duration(milliseconds: 120));
          }
          await tester.pump(const Duration(milliseconds: 600));
          await tester.enterText(field, '');
          await tester.pump(const Duration(milliseconds: 600));
        });
        recordMemory('search');
      }

      final context = tester.element(find.byType(HomeScreen));

      // Live mode in portrait and landscape: every page of the whole set.
      for (final (name, orientations) in [
        ('live_portrait', [DeviceOrientation.portraitUp]),
        ('live_landscape', [DeviceOrientation.landscapeLeft]),
      ]) {
        if (!_runs(name)) continue;
        await SystemChrome.setPreferredOrientations(orientations);
        await tester.pump(const Duration(seconds: 2));
        await _settle(tester);
        unawaited(LiveScreen.openSet(context, seed.setId));
        await tester.pump(const Duration(seconds: 2));
        await _settle(tester);
        // Five turns per part: a turn and the preparation of the next song
        // take many frames.
        await _trace(binding, name, _setSize * 3, perPart: 5, (i) async {
          await _press(
            tester,
            LogicalKeyboardKey.arrowRight,
            PhysicalKeyboardKey.arrowRight,
          );
          // Room for the PDF renderer, which works in the background.
          await tester.pump(const Duration(milliseconds: 400));
          await _settle(tester);
        });
        recordMemory(name);
        await _press(
          tester,
          LogicalKeyboardKey.escape,
          PhysicalKeyboardKey.escape,
        );
        await _settle(tester);
      }
      // Far jumps in the set and a turn of the tablet (#2023): the songs
      // of the whole set are fitted ahead, so neither measures songs in
      // its frame.
      if (_runs('live_jump') || _runs('live_rotate')) {
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
        ]);
        await tester.pump(const Duration(seconds: 2));
        await _settle(tester);
        unawaited(LiveScreen.openSet(context, seed.setId));
        // Time for the set to be fitted ahead, as before a first song.
        await tester.pump(const Duration(seconds: 2));
        await _settle(tester);
        if (_runs('live_jump')) {
          // Hold on the bar below the page, release on another item.
          const targets = [27, 3, 18, 9, 29, 0, 14, 22, 6, 25];
          await _trace(binding, 'live_jump', targets.length, perPart: 1, (
            i,
          ) async {
            final at = tester
                .getRect(
                  find.descendant(
                    of: find.byKey(const Key('live-set-progress')),
                    matching: find.byKey(
                      ValueKey('progress-item-${targets[i]}'),
                    ),
                  ),
                )
                .center;
            final gesture = await tester.startGesture(at);
            await tester.pump(
              kLongPressTimeout + const Duration(milliseconds: 100),
            );
            await gesture.up();
            await tester.pump(const Duration(milliseconds: 400));
            await _settle(tester);
          });
          recordMemory('live_jump');
        }
        if (_runs('live_rotate')) {
          // On a desktop the window takes the other shape instead.
          final mobile =
              defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS;
          final size = tester.view.physicalSize / tester.view.devicePixelRatio;
          await _trace(binding, 'live_rotate', 6, perPart: 1, (i) async {
            final portrait = i.isEven;
            if (mobile) {
              await SystemChrome.setPreferredOrientations([
                portrait
                    ? DeviceOrientation.portraitUp
                    : DeviceOrientation.landscapeLeft,
              ]);
            } else {
              await binding.setSurfaceSize(portrait ? size.flipped : size);
            }
            await tester.pump(const Duration(seconds: 2));
            await _settle(tester);
          });
          if (!mobile) await binding.setSurfaceSize(null);
          recordMemory('live_rotate');
        }
        await _press(
          tester,
          LogicalKeyboardKey.escape,
          PhysicalKeyboardKey.escape,
        );
        await _settle(tester);
      }
      // A PDF of 50 pages (#2024): the time until its first page is shown,
      // on the first visit and on the next one, which knows its crop.
      if (_runs('pdf_open')) {
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
        ]);
        await tester.pump(const Duration(seconds: 2));
        final longPdf = await _seedLongPdf(services.db, services.storage);
        final shown = <int>[];
        await _trace(binding, 'pdf_open', 2, perPart: 1, (i) async {
          final watch = Stopwatch()..start();
          unawaited(LiveScreen.openSet(context, longPdf));
          final page = find.byKey(const ValueKey('pdf-spread-page-1'));
          while (page.evaluate().isEmpty && watch.elapsed.inSeconds < 20) {
            await tester.pump(const Duration(milliseconds: 5));
          }
          shown.add(watch.elapsedMilliseconds);
          // The rest of the pages is looked at.
          await tester.pump(const Duration(seconds: 3));
          await _press(
            tester,
            LogicalKeyboardKey.escape,
            PhysicalKeyboardKey.escape,
          );
          await _settle(tester);
        });
        debugPrint('perf: pdf_open first page after $shown ms');
        recordMemory('pdf_open');
      }
      // A running beat (#2020), without the click so that only the display
      // is measured: the dots in the header of the chord sheet, then the
      // drummer view with the ball, which moves on every frame. Landscape,
      // as on a music stand at the drums.
      final settings = ProviderScope.containerOf(context)
          .read(settingsProvider.notifier);
      final settingsBefore = ProviderScope.containerOf(context)
          .read(settingsProvider);
      for (final (name, change)
          in <(String, AppSettings Function(AppSettings))>[
            (
              'beat_chords',
              (s) => s.copyWith(
                beatDisplay: true,
                click: false,
                clickStart: ClickStart.automatic,
                countInBars: 0,
              ),
            ),
            (
              'beat_drums',
              (s) => s.copyWith(
                instrument: 'drums',
                click: false,
                clickStart: ClickStart.automatic,
                countInBars: 0,
                beatSubdivision: BeatSubdivision.eighths,
                beatSubdivisionStyle: BeatSubdivisionStyle.ball,
              ),
            ),
          ]) {
        if (!_runs(name)) continue;
        await settings.update(change);
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
        ]);
        await tester.pump(const Duration(seconds: 2));
        await _settle(tester);
        unawaited(LiveScreen.openSet(context, seed.setId));
        // The beat starts by itself; a ticker runs from here on, so the
        // frames never settle. Time for the pages of the set to be
        // prepared, which would be measured with the beat otherwise.
        await tester.pump(const Duration(seconds: 15));
        // Twenty seconds of the beat, in parts of two.
        final frames = _RequestedFrames(binding);
        await _trace(binding, name, 20, perPart: 2, (i) async {
          await Future<void>.delayed(const Duration(seconds: 1));
        });
        frames.stop();
        recordMemory(name);
        await _press(
          tester,
          LogicalKeyboardKey.escape,
          PhysicalKeyboardKey.escape,
        );
        await tester.pump(const Duration(seconds: 1));
        await _settle(tester);
        // The settings are stored on the device: the next run starts from
        // the ones it found.
        await settings.update((_) => settingsBefore);
      }
      // The click (#2022), only when asked for: it needs a quiet room and the
      // microphone, or plays for minutes.
      if (_asked('click_latency')) {
        final microphone = RecordMicrophone();
        await measureClickLatency(microphone);
        await microphone.dispose();
      }
      if (_asked('click_stress') || _asked('click_touch')) {
        // As on stage, page turns through the set while the click plays.
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
        ]);
        await tester.pump(const Duration(seconds: 2));
        unawaited(LiveScreen.openSet(context, seed.setId));
        await tester.pump(const Duration(seconds: 2));
        await _settle(tester);
        var turns = 0;
        Future<void> turn() async {
          final back = (turns++ ~/ (_setSize * 2)).isOdd;
          await _press(
            tester,
            back ? LogicalKeyboardKey.arrowLeft : LogicalKeyboardKey.arrowRight,
            back
                ? PhysicalKeyboardKey.arrowLeft
                : PhysicalKeyboardKey.arrowRight,
          );
          await tester.pump(const Duration(seconds: 1));
        }

        if (_asked('click_stress')) await measureClickStress(turn);
        if (_asked('click_touch')) await measureTouchDelay(turn);
        await _press(
          tester,
          LogicalKeyboardKey.escape,
          PhysicalKeyboardKey.escape,
        );
        await _settle(tester);
      }
      await SystemChrome.setPreferredOrientations([]);

      if (_runs('editor_typing')) {
        // Editor: typing into a long song with the live preview.
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SongEditorScreen(songId: seed.longSongId),
          ),
        );
        await _settle(tester);
        final editor = find.byType(EditableText).first;
        await tester.tap(editor);
        await _settle(tester);
        final start = tester.widget<EditableText>(editor).controller.text;
        var text = start;
        final typed = '\n[G]typing a new [D]line of [Em]lyrics'.split('');
        await _trace(binding, 'editor_typing', typed.length + 1, (i) async {
          if (i == typed.length) return _settle(tester);
          text += typed[i];
          tester.testTextInput.updateEditingValue(
            TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length),
            ),
          );
          await tester.pump(const Duration(milliseconds: 80));
        });
        recordMemory('editor');
      }

      binding.reportData = {...?binding.reportData, 'memory': memory};
    },
    timeout: const Timeout(Duration(minutes: 20)),
    // Semantics only run with an accessibility service (e.g. TalkBack);
    // the test default would add their cost to every frame.
    semanticsEnabled: false,
  );
}

/// The scenarios to run, e.g. `beat_chords,beat_drums` (`make perf
/// ONLY=…`); all of them when empty.
const _only = String.fromEnvironment('PERF_ONLY');

bool _runs(String scenario) =>
    _only.isEmpty || _only.split(',').contains(scenario);

/// Whether a scenario was named in `ONLY=`, for those that never run on
/// their own.
bool _asked(String scenario) => _only.split(',').contains(scenario);

/// Until [stop], only the frames that the app asks for are drawn (#2020). The
/// test binding asks for another one after every frame, as if an animation
/// always ran; it does not with the policy `benchmark`, which is set for
/// just that moment, as it also ignores what the app asks for.
class _RequestedFrames {
  _RequestedFrames(this._binding) : _policy = _binding.framePolicy {
    _next();
  }

  final LiveTestWidgetsFlutterBinding _binding;
  final LiveTestWidgetsFlutterBindingFramePolicy _policy;
  var _stopped = false;

  void _next() => _binding.addPostFrameCallback((_) {
    if (_stopped) return;
    _binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.benchmark;
    scheduleMicrotask(() => _binding.framePolicy = _policy);
    _next();
  });

  void stop() {
    _stopped = true;
    _binding.scheduleFrame();
  }
}

/// Timeline streams for the frame summaries: frames, build/layout events and
/// the markers of the app, garbage collection. Not 'all': the API stream alone
/// would fill half of the VM's timeline buffer.
const _streams = ['Dart', 'Embedder', 'GC'];

/// Runs [count] steps of a scenario and records their timeline as [key].
///
/// The VM keeps the timeline in a ring buffer (about 32,000 events), so
/// scenarios are recorded in parts of [perPart] steps, reported as `key#1`,
/// `key#2`, …, which the driver joins again (test_driver/perf_driver.dart);
/// otherwise only the end of a long scenario would be measured.
Future<void> _trace(
  IntegrationTestWidgetsFlutterBinding binding,
  String key,
  int count,
  Future<void> Function(int step) step, {
  int perPart = 10,
}) async {
  for (var start = 0, part = 1; start < count; start += perPart, part++) {
    await binding.traceAction(
      () async {
        for (var i = start; i < min(start + perPart, count); i++) {
          await step(i);
        }
      },
      streams: _streams,
      reportKey: '$key#$part',
    );
  }
}

/// A key press as a page turner sends it; the physical key is given because
/// the simulator has no Android mapping for every logical key.
Future<void> _press(
  WidgetTester tester,
  LogicalKeyboardKey key,
  PhysicalKeyboardKey physical,
) async {
  await tester.sendKeyDownEvent(key, physicalKey: physical);
  await tester.sendKeyUpEvent(key, physicalKey: physical);
}

/// [WidgetTester.pumpAndSettle] that tolerates endless animations
/// (progress indicators) instead of failing.
Future<void> _settle(WidgetTester tester) async {
  try {
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
  } on FlutterError {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

typedef _Seed = ({String setId, String longSongId});

/// The size of the large seeded PDF. Not the limit of a PDF (ADR-0070), so the
/// results stay comparable with earlier ones.
const _scanBytes = 1024 * 1024;

Future<_Seed> _seed(
  AppDatabase db,
  AttachmentStorage storage,
  SharedPreferences prefs,
) async {
  final songs = SongRepository(db, storage);
  final sets = SetRepository(db, storage);
  final stored = prefs.getStringList(_seedKey);
  if (stored != null) return (setId: stored[0], longSongId: stored[1]);

  final random = Random(270);
  final ids = <String>[];
  for (var i = 0; i < _librarySize; i++) {
    final long = i % 10 == 3;
    ids.add(await songs.createSong(source: _songSource(random, i, long: long)));
  }
  // Sheet music: a scanned-looking PDF close to 1 MB and a small one,
  // as PDF-only songs in the set.
  final bigPdf = await songs.createSong(title: 'Scanned Sheet Music');
  await songs.addAttachment(
    bigPdf,
    name: 'scan.pdf',
    bytes: await _scannedPdf(random, maxBytes: _scanBytes),
  );
  final smallPdf = await songs.createSong(title: 'Lead Sheet');
  await songs.addAttachment(
    smallPdf,
    name: 'lead.pdf',
    bytes: await _scannedPdf(random, pages: 2, maxBytes: _scanBytes ~/ 3),
  );

  final setIds = [...ids.take(_setSize - 2)];
  setIds.insert(9, bigPdf);
  setIds.insert(19, smallPdf);
  final setId = await sets.createSet(
    name: 'Performance Test',
    gigDate: DateTime.now().add(const Duration(days: 1)),
    venue: 'Device',
  );
  await sets.addSongs(setId, setIds);
  final longSongId = ids[3];
  await prefs.setStringList(_seedKey, [setId, longSongId]);
  return (setId: setId, longSongId: longSongId);
}

/// A set with one song whose PDF has 50 pages of vector notes.
Future<String> _seedLongPdf(AppDatabase db, AttachmentStorage storage) async {
  final songs = SongRepository(db, storage);
  final sets = SetRepository(db, storage);
  final doc = pw.Document();
  for (var p = 1; p <= 50; p++) {
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (_) => pw.Column(
          children: [
            for (var staff = 0; staff < 10; staff++) ...[
              for (var line = 0; line < 5; line++) pw.Divider(height: 6),
              pw.Text('Page $p, staff $staff'),
            ],
          ],
        ),
      ),
    );
  }
  final id = await songs.createSong(title: 'Long Score');
  await songs.addAttachment(id, name: 'long.pdf', bytes: await doc.save());
  final setId = await sets.createSet(name: 'Long PDF');
  await sets.addSongs(setId, [id]);
  return setId;
}

const _words = [
  'night',
  'train',
  'home',
  'river',
  'light',
  'heart',
  'road',
  'love',
  'morning',
  'city',
  'rain',
  'fire',
  'song',
  'dream',
  'dance',
  'star',
  'summer',
  'winter',
  'shadow',
  'golden',
  'wild',
  'blue',
  'open',
  'sky',
];
const _chords = ['G', 'D', 'Em', 'C', 'Am', 'F', 'Bm', 'A7', 'D/F#', 'Esus4'];
const _keys = ['G', 'D', 'A', 'E', 'C', 'F', 'Bb', 'Am', 'Em'];

String _songSource(Random random, int index, {required bool long}) {
  String word() => _words[random.nextInt(_words.length)];
  String line() {
    final buffer = StringBuffer();
    for (var w = 0; w < 6 + random.nextInt(4); w++) {
      if (w % 2 == 0) {
        buffer.write('[${_chords[random.nextInt(_chords.length)]}]');
      }
      buffer.write('${word()} ');
    }
    return buffer.toString().trimRight();
  }

  String section(String kind, String label, int lines) => [
    '{start_of_$kind: $label}',
    for (var l = 0; l < lines; l++) line(),
    '{end_of_$kind}',
  ].join('\n');

  final verses = long ? 6 : 3;
  return [
    '{title: ${word()} ${word()} $index}',
    '{artist: ${word()} band}',
    '{key: ${_keys[index % _keys.length]}}',
    '{tempo: ${70 + index % 80}}',
    for (var v = 1; v <= verses; v++) ...[
      section('verse', 'Verse $v', long ? 6 : 4),
      if (v == 1) section('chorus', 'Chorus', 4) else '{chorus}',
    ],
    if (long) section('bridge', 'Bridge', 4),
    '{chorus}',
  ].join('\n\n');
}

/// A PDF of grey noise pages, which compress badly like scans, below
/// [maxBytes].
Future<Uint8List> _scannedPdf(
  Random random, {
  int pages = 6,
  required int maxBytes,
}) async {
  var width = 1240, height = 1754; // A4 at 150 dpi
  while (true) {
    final doc = pw.Document();
    for (var p = 0; p < pages; p++) {
      final rgba = Uint8List(width * height * 4);
      for (var i = 0; i < rgba.length; i += 4) {
        final v = 200 + random.nextInt(56);
        rgba[i] = v;
        rgba[i + 1] = v;
        rgba[i + 2] = v;
        rgba[i + 3] = 255;
      }
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Image(
            pw.RawImage(bytes: rgba, width: width, height: height),
            fit: pw.BoxFit.fill,
          ),
        ),
      );
    }
    final bytes = await doc.save();
    if (bytes.length <= maxBytes) return bytes;
    // Fewer pages first, then a coarser scan: the PDF must fit
    // [maxBytes].
    if (pages > 2) {
      pages--;
    } else {
      width = width * 4 ~/ 5;
      height = height * 4 ~/ 5;
    }
  }
}
