import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/attachment_storage_io.dart';
import 'package:setding/data/backup.dart';
import 'package:setding/data/band_copy.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/other_band_sets.dart';
import 'package:setding/data/play_history.dart';
import 'package:setding/data/set_archive.dart';
import 'package:setding/data/set_dates.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/sync/band_service.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/sync_engine.dart';
import 'package:setding/ui/sets/set_screen.dart';

import 'fake_backend.dart';
import 'test_app.dart';

const _leo = AuthUser(id: 'leo', email: 'leo@example.test', name: 'Leo');

/// Several dates for one set (ADR-0088, #1840).
void main() {
  late AppDatabase db;
  late Directory dir;
  late FileAttachmentStorage storage;
  late SongRepository songs;
  late SetRepository sets;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    dir = Directory.systemTemp.createTempSync('setding_set_dates');
    storage = FileAttachmentStorage(dir);
    songs = SongRepository(db, storage);
    sets = SetRepository(db, storage);
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  final early = DateTime(2026, 12, 20, 9, 30);
  final late = DateTime(2026, 12, 20, 11);
  final week = DateTime(2026, 12, 27);

  group('dates of a set', () {
    test('are kept sorted: the earliest is the gig date', () async {
      final id = await sets.createSet(
        name: 'Services',
        gigDate: week,
        extraDates: [late, early, late],
      );
      var set = (await sets.getSet(id))!;
      expect(set.gigDate, early);
      expect(set.extraDates, [late, week]);
      expect(set.dates, [early, late, week]);
      expect(set.lastDate, week);

      await sets.updateSet(id, name: 'Services', gigDate: late);
      set = (await sets.getSet(id))!;
      expect(set.dates, [late]);
      expect(set.extraDates, isEmpty);

      // No further dates without a gig date.
      await sets.updateSet(id, name: 'Services', extraDates: [week]);
      set = (await sets.getSet(id))!;
      expect(set.gigDate, isNull);
      expect(set.dates, isEmpty);
    });

    test('the next date is the first one from today on', () async {
      final id = await sets.createSet(
        name: 'Services',
        gigDate: early,
        extraDates: [late, week],
      );
      final set = (await sets.getSet(id))!;
      expect(set.nextDate(DateTime(2026, 12, 19)), early);
      // A gig today is still upcoming.
      expect(set.nextDate(DateTime(2026, 12, 20, 23)), early);
      expect(set.nextDate(DateTime(2026, 12, 21)), week);
      expect(set.nextDate(DateTime(2026, 12, 28)), isNull);
      expect(set.playedDates(DateTime(2026, 12, 21)), [early, late]);
    });

    test('a set is upcoming while one of its dates is, sorted by the next '
        'date; a past one by its last date', () async {
      await sets.createSet(
        name: 'Series',
        gigDate: DateTime(2026, 12, 1),
        extraDates: [DateTime(2026, 12, 30)],
      );
      await sets.createSet(name: 'Christmas', gigDate: DateTime(2026, 12, 24));
      await sets.createSet(name: 'Advent', gigDate: DateTime(2026, 12, 6));
      await sets.createSet(
        name: 'Autumn',
        gigDate: DateTime(2026, 9, 1),
        extraDates: [DateTime(2026, 12, 13)],
      );
      final groups = groupSets(
        await sets.watchSets().first,
        DateTime(2026, 12, 20),
      );
      expect(groups.upcoming.map((s) => s.set.name), ['Christmas', 'Series']);
      expect(groups.past.map((s) => s.set.name), ['Autumn', 'Advent']);
    });

    test('duplicate and set archives keep every date', () async {
      final id = await sets.createSet(
        name: 'Services',
        gigDate: early,
        extraDates: [late],
      );
      final copy = (await sets.getSet(
        await sets.duplicateSet(id, name: 'Copy'),
      ))!;
      expect(copy.dates, [early, late]);

      final zip = await SetArchiveService(
        BackupService(db, storage, appVersion: '1.2.3'),
      ).export(id);
      final other = AppDatabase(NativeDatabase.memory());
      addTearDown(other.close);
      final archive = (await SetArchiveService.read(zip))!;
      final result =
          await SetArchiveService(
            BackupService(other, storage, appVersion: '1.2.3'),
          ).import(
            archive,
            bandId: localBandId,
            canCreateSongs: true,
            missingNote: (t) => t,
            copyName: (n, i) => n,
          );
      final imported = (await SetRepository(
        other,
        storage,
      ).getSet(result.setId))!;
      expect(imported.dates, [early, late]);
    });

    test('an archive of an older version has one date', () {
      expect(readExtraDates(null), isEmpty);
      expect(readExtraDates(['2026-12-20T11:00:00.000', 'soon', 3]), [
        DateTime(2026, 12, 20, 11),
      ]);
    });
  });

  group('play history', () {
    test('every past date of a set is a play', () async {
      final song = await songs.createSong(source: '{title: Hymn}\n[C]x');
      final id = await sets.createSet(
        name: 'Services',
        gigDate: early,
        extraDates: [late, DateTime(2027, 1, 3)],
      );
      await sets.addSongs(id, [song]);
      final history = PlayHistoryRepository(db);
      final today = DateTime(2026, 12, 28);

      final plays = await history
          .watchSongPlays(localBandId, song, today: today)
          .first;
      expect(plays.plays.map((p) => p.date), [late, early]);

      final last = await history
          .watchLastPlayed(localBandId, today: today)
          .first;
      expect(last[song], late);

      final repertoire = await history
          .watchRepertoire(localBandId, localBandId, today: today)
          .first;
      final stats = repertoire.songs.singleWhere((s) => s.songId == song);
      expect(stats.dates, unorderedEquals([early, late]));
    });
  });

  group('sync', () {
    late FakeSyncBackend server;
    late SyncEngine engine;

    setUp(() {
      server = FakeSyncBackend(user: _leo);
      server.addBand('b1', 'Rock', admin: _leo, organizationId: 'o1');
      engine = SyncEngine(
        db,
        server,
        BandService(db, server),
        copies: BandCopyService(db, storage),
      );
    });

    SetRepository bandSets() =>
        SetRepository(db, storage, bandId: 'b1', userId: 'leo');

    test('the dates reach the server and come back sorted', () async {
      await engine.sync();
      final id = await bandSets().createSet(
        name: 'Services',
        gigDate: early,
        extraDates: [late],
      );
      await engine.sync();
      expect(server.sets[id]!.gigDate!.isAtSameMomentAs(early), isTrue);
      expect(server.sets[id]!.extraDates.single.isAtSameMomentAs(late), isTrue);

      // An older app moved the first date after the further one.
      final stored = server.sets[id]!;
      server.putSet(
        RemoteSet(
          id: stored.id,
          bandId: stored.bandId,
          name: stored.name,
          gigDate: week.toUtc(),
          extraDates: stored.extraDates,
          items: stored.items,
        ),
        by: 'ann',
      );
      await engine.sync();
      final set = (await bandSets().getSet(id))!;
      expect(set.gigDate, late);
      expect(set.extraDates, [week]);
    });
  });

  test('sets of other bands read their further dates', () {
    final set = OtherBandSet.fromJson({
      'id': 's1',
      'band': 'b2',
      'name': 'Services',
      'gig_date': early.toUtc().toIso8601String().replaceFirst('T', ' '),
      'extra_dates': [
        late.toUtc().toIso8601String().replaceFirst('T', ' '),
        'not a date',
      ],
    });
    expect(set.dates, [early, late]);
    expect(set.nextDate(DateTime(2026, 12, 20, 10)), early);
    expect(OtherBandSet.fromJson(set.toJson()).dates, [early, late]);
  });

  testWidgets('the set dialog adds a second date and the set shows both', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final id = (await tester.runAsync(
      () => app.sets.createSet(name: 'Service', gigDate: early),
    ))!;
    await tester.pumpWidget(app.build(home: SetScreen(setId: id)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dec 20, 2026, 9:30 AM'), findsWidgets);

    await tester.tap(find.byKey(const Key('edit-set')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('set-dialog-add-date')));
    await tester.pumpAndSettle();
    // The new date is on the same day, without a time yet.
    expect(find.byKey(const ValueKey('set-dialog-date-1')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('set-dialog-time-1')));
    await tester.pumpAndSettle();
    // The time picker starts at 10:00; typed in: 11:00.
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(fields.evaluate().length - 2), '11');
    await tester.enterText(fields.last, '00');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    var set = await tester.runAsync(() => app.sets.getSet(id));
    expect(set!.dates, [early, late]);
    expect(
      find.textContaining('Dec 20, 2026, 9:30 AM and 11:00 AM'),
      findsWidgets,
    );

    // Removing the first date moves the second one up.
    await tester.tap(find.byKey(const Key('edit-set')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove this date').first);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('set-dialog-date-1')), findsNothing);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    set = await tester.runAsync(() => app.sets.getSet(id));
    expect(set!.dates, [late]);
    await app.dispose(tester);
  });
}
