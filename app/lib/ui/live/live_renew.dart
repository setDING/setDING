import 'live_item.dart';

/// The items of live mode after a sync started there (ADR-0089), and where
/// each stood before (null: new).
typedef RenewedItems = ({List<LiveItem> items, List<int?> from});

/// Takes the items [loaded] from the database over into the ones on stage
/// ([old], with [current] shown), matched by their set item:
///
/// - Every item gets its new song, arrangement and set values; a key for now
///   sounds as before.
/// - The order is the set's. With [keepOrder], an order for now stays and
///   new items come after the item they follow in the set.
/// - An item that is gone leaves, except the current one: it stays next to
///   the neighbour it had, so the next turn leads there.
/// - When nothing is left of the set, or a single song is gone, everything
///   stays and can be played to the end.
RenewedItems renewItems(
  List<LiveItem> old,
  List<LiveItem> loaded, {
  required int current,
  bool keepOrder = false,
}) {
  RenewedItems unchanged() =>
      (items: [...old], from: [for (var i = 0; i < old.length; i++) i]);
  if (loaded.isEmpty) return unchanged();
  // A single song.
  if (old.length == 1 && old.single.itemId == null) {
    return (items: [loaded.first], from: [0]);
  }

  final before = {for (final (i, item) in old.indexed) ?item.itemId: i};
  final after = {for (final (i, item) in loaded.indexed) ?item.itemId: i};
  // Indices of [loaded]; the current item that is gone is -1.
  final order = <int>[];
  if (keepOrder) {
    for (final item in old) {
      if (after[item.itemId] case final i?) order.add(i);
    }
    for (final (i, item) in loaded.indexed) {
      if (before.containsKey(item.itemId)) continue;
      order.insert(i == 0 ? 0 : order.indexOf(i - 1) + 1, i);
    }
  } else {
    order.addAll([for (var i = 0; i < loaded.length; i++) i]);
  }
  if (!after.containsKey(old[current].itemId)) {
    int? place(Iterable<LiveItem> neighbours) {
      for (final item in neighbours) {
        if (after[item.itemId] case final i?) return order.indexOf(i);
      }
      return null;
    }

    final next = place(old.skip(current + 1));
    final previous = place(old.take(current).toList().reversed);
    order.insert(next ?? (previous == null ? 0 : previous + 1), -1);
  }

  return (
    items: [
      for (final i in order)
        if (i < 0)
          old[current].withoutSetPosition()
        else
          _withKeyForNow(loaded[i], switch (before[loaded[i].itemId]) {
            final index? => old[index],
            null => null,
          }),
    ],
    from: [for (final i in order) i < 0 ? current : before[loaded[i].itemId]],
  );
}

/// [item] with the key for now of [old] (#1602), which sounds as before also
/// when the band's key changed; none when the set has that key now.
LiveItem _withKeyForNow(LiveItem item, LiveItem? old) {
  final forNow = old?.temporaryTranspose;
  if (old == null || forNow == null || item.song == null) return item;
  final transpose = old.bandTranspose + forNow - item.bandTranspose;
  return transpose == item.setTranspose
      ? item
      : item.withTemporaryKey(transpose);
}

/// Where the item at an index before stands now, from [RenewedItems.from];
/// null when it is gone.
int? Function(int index) newIndexOf(List<int?> from) {
  final to = {for (final (i, old) in from.indexed) ?old: i};
  return (index) => to[index];
}

/// Moves the values of [map], kept per index, to where [to] says, in place;
/// returns those whose item is gone.
List<V> renewMap<V>(Map<int, V> map, int? Function(int index) to) {
  final gone = <V>[];
  final kept = <int, V>{};
  for (final e in map.entries) {
    if (to(e.key) case final index?) {
      kept[index] = e.value;
    } else {
      gone.add(e.value);
    }
  }
  map
    ..clear()
    ..addAll(kept);
  return gone;
}
