// The items of a set are JSON that other people can write through the API: a
// malformed one must not stop the sync of everyone who reads the set.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketbase/pocketbase.dart';
import 'package:setding/data/database.dart' show SetItemType;
import 'package:setding/data/other_band_sets.dart';
import 'package:setding/sync/pocketbase_records.dart';

const _good = {'id': 'i1', 'type': 'song', 'song': 's1', 'transpose': 2};
const _wrong = {
  'id': 1,
  'type': 'song',
  'song': 2,
  'transpose': 'high',
  'sequence': <Object>[],
  'note': true,
  'icon': 3,
  'details': 4,
  'played': 'D',
};

void main() {
  test('malformed items are left out, wrong values are ignored', () {
    final set = setlist(
      RecordModel.fromJson({
        'id': 'set1',
        'band': 'b1',
        'name': 'Gig',
        'items': [1, null, 'x', <Object>[], _wrong, _good],
      }),
    );
    expect(set.items, hasLength(2));
    final wrong = set.items.first;
    expect(
      (wrong.id, wrong.type, wrong.songId, wrong.transpose),
      ('', SetItemType.song, null, 0),
    );
    expect((wrong.sequence, wrong.note, wrong.played), (null, null, null));
    expect((set.items.last.songId, set.items.last.transpose), ('s1', 2));
  });

  test('items that are no list are no items', () {
    for (final items in [null, 'x', 1, <String, Object>{}]) {
      final set = setlist(RecordModel.fromJson({'id': 's', 'items': items}));
      expect(set.items, isEmpty, reason: '$items');
    }
  });

  test('the sets of other bands read malformed items, too', () {
    final item = OtherBandSetItem.fromJson(_wrong);
    expect((item.id, item.songId, item.transpose), ('', null, 0));
    expect(OtherBandSetItem.fromJson({..._wrong, 'type': 'pause'}).note, null);
  });
}
