import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/database.dart';
import 'package:setding/ui/live/live_item.dart';
import 'package:setding/ui/live/live_renew.dart';
import 'package:setding/ui/live/live_reorder.dart';

/// Matching the items of live mode after a sync by hand (ADR-0089).
void main() {
  LiveItem marker(String id, {int? position, String? label}) => LiveItem.marker(
    null,
    label ?? id,
    markerItemId: id,
    setPosition: position,
  );
  List<LiveItem> set(String ids) => [
    for (final (i, id) in ids.split('').indexed) marker(id, position: i),
  ];
  String order(RenewedItems r) => [for (final i in r.items) i.itemId].join();

  test('takes the order of the set and knows where the items stood', () {
    final r = renewItems(set('abc'), set('cxab'), current: 0);
    expect(order(r), 'cxab');
    expect(r.from, [2, null, 0, 1]);
    final to = newIndexOf(r.from);
    expect([to(0), to(1), to(2)], [2, 3, 0]);
  });

  test('an item that is gone leaves, the current one stays', () {
    expect(order(renewItems(set('abcd'), set('acd'), current: 0)), 'acd');
    // Next to the neighbour that follows it, wherever that is now.
    expect(order(renewItems(set('abcd'), set('dca'), current: 1)), 'dbca');
    // The last one: after the one before it.
    final last = renewItems(set('abc'), set('ab'), current: 2);
    expect(order(last), 'abc');
    expect(last.items.last.setPosition, isNull);
    expect(isTemporaryOrder(last.items), isFalse);
    // It stays with the next sync as well.
    final again = renewItems(last.items, set('ba'), current: 2);
    expect(order(again), 'bca');
  });

  test('an order for now stays; new items follow the one before them', () {
    final moved = set('abcd');
    moveInList(moved, (from: 3, to: 0));
    expect(isTemporaryOrder(moved), isTrue);
    final r = renewItems(
      moved,
      set('axyc') + [marker('d', position: 4)],
      current: 1,
      keepOrder: true,
    );
    expect(order(r), 'daxyc');
    // Back to the order the set has now.
    final items = [...r.items];
    for (final move in movesToSetOrder(items)) {
      moveInList(items, move);
    }
    expect([for (final i in items) i.itemId].join(), 'axycd');
  });

  test('going back to the set\'s order leaves an item that is gone', () {
    final items = [
      marker('b', position: 1),
      marker('gone'),
      marker('a', position: 0),
    ];
    expect(isTemporaryOrder(items), isTrue);
    for (final move in movesToSetOrder(items)) {
      moveInList(items, move);
    }
    expect([for (final i in items) i.itemId], ['a', 'gone', 'b']);
  });

  test('a set that is gone stays on stage', () {
    final r = renewItems(set('abc'), const [], current: 1);
    expect(order(r), 'abc');
    expect(r.from, [0, 1, 2]);
  });

  test('a key for now sounds as before, until the set has it', () {
    final song = SongEntry(
      id: 's',
      libraryId: 'l',
      chordproSource: '',
      title: 'S',
      chordproProblems: 0,
      chordproConversions: 0,
      revision: 0,
      updatedAt: DateTime(2026),
      deleted: false,
      purged: false,
    );
    BandArrangement band(int transpose) => BandArrangement(
      bandId: 'b',
      songId: 's',
      transpose: transpose,
      revision: 0,
      deleted: false,
    );
    LiveItem item({int inBand = 0, int inSet = 0, int? forNow}) =>
        LiveItem.song(
          song,
          setItemId: 'i1',
          setPosition: 0,
          arrangement: band(inBand),
          setTranspose: inSet,
          temporaryTranspose: forNow,
        );
    LiveItem renewed(LiveItem old, LiveItem now) =>
        renewItems([old], [now], current: 0).items.single;

    // D for now in a song in C; the band moves it to E.
    final kept = renewed(item(forNow: 2), item(inBand: 4));
    expect(kept.temporaryTranspose, -2);
    expect(kept.transposeWith(0), 2);
    // The set has the key now.
    final same = renewed(item(forNow: 2), item(inSet: 2));
    expect(same.temporaryTranspose, isNull);
    expect(same.transposeWith(0), 2);
  });

  test('values kept per item move with it; the others are returned', () {
    final map = {0: 'a', 1: 'b', 2: 'c'};
    expect(renewMap(map, newIndexOf([2, null, 0])), ['b']);
    expect(map, {0: 'c', 2: 'a'});
  });
}
