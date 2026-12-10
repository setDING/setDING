import 'live_item.dart';

/// Moving one item of live mode (#1732): the item at [from] goes to [to],
/// both indices of the list as it is after the move (the convention of
/// `list.insert(to, list.removeAt(from))`).
typedef LiveMove = ({int from, int to});

/// Where the item at [index] stands after [move].
int movedIndex(int index, LiveMove move) {
  final (:from, :to) = move;
  if (index == from) return to;
  if (from < to && index > from && index <= to) return index - 1;
  if (to < from && index >= to && index < from) return index + 1;
  return index;
}

/// Moves [list] in place.
void moveInList<T>(List<T> list, LiveMove move) =>
    list.insert(move.to, list.removeAt(move.from));

/// Moves the values of [map], kept per index, in place.
void moveInMap<V>(Map<int, V> map, LiveMove move) {
  final moved = {for (final e in map.entries) movedIndex(e.key, move): e.value};
  map
    ..clear()
    ..addAll(moved);
}

/// Whether [items] stand in another order than the set's as loaded: an
/// order for now (#1732).
bool isTemporaryOrder(List<LiveItem> items) {
  for (var i = 0; i < items.length; i++) {
    final position = items[i].setPosition;
    if (position != null && position != i) return true;
  }
  return false;
}

/// The moves that put [items] back into the set's order as loaded, in the
/// order to apply them.
List<LiveMove> movesToSetOrder(List<LiveItem> items) {
  final order = [for (final item in items) item.setPosition];
  final moves = <LiveMove>[];
  for (var target = 0; target < order.length; target++) {
    final from = order.indexWhere((p) => p != null && p == target, target);
    if (from < 0 || from == target) continue;
    final move = (from: from, to: target);
    moveInList(order, move);
    moves.add(move);
  }
  return moves;
}
