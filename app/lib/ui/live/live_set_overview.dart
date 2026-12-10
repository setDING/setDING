import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../widgets/scope_info.dart';
import 'live_item.dart';
import 'live_reorder.dart';

/// The overview of the set in live mode: the item chosen to turn to, or
/// null. [context] is below the stage theme, which the sheet follows.
///
/// With [onMove] the items can be moved (#1732): in the set itself when
/// [canEditSet], otherwise for now on this device, marked as such, with
/// [onReset] putting the set's order back. [items] and [current] are read
/// again after each move.
Future<int?> showLiveSetOverview(
  BuildContext context, {
  required List<LiveItem> Function() items,
  required int Function() current,
  void Function(LiveMove move)? onMove,
  VoidCallback? onReset,
  bool canEditSet = false,
}) => showModalBottomSheet<int>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.6,
    builder: (context, controller) => _Overview(
      scroll: controller,
      items: items,
      current: current,
      onMove: onMove,
      onReset: onReset,
      canEditSet: canEditSet,
    ),
  ),
);

class _Overview extends StatefulWidget {
  const _Overview({
    required this.scroll,
    required this.items,
    required this.current,
    required this.onMove,
    required this.onReset,
    required this.canEditSet,
  });

  final ScrollController scroll;
  final List<LiveItem> Function() items;
  final int Function() current;
  final void Function(LiveMove move)? onMove;
  final VoidCallback? onReset;
  final bool canEditSet;

  @override
  State<_Overview> createState() => _OverviewState();
}

class _OverviewState extends State<_Overview> {
  void _move(int oldIndex, int to) {
    if (to == oldIndex) return;
    widget.onMove!((from: oldIndex, to: to));
    setState(() {});
  }

  void _reset() {
    widget.onReset?.call();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final items = widget.items();
    final current = widget.current();
    final movable = widget.onMove != null && items.length > 1;
    final temporary = !widget.canEditSet && isTemporaryOrder(items);
    final scope = widget.canEditSet ? SettingScope.set : SettingScope.personal;
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.liveSetOverview, style: theme.textTheme.titleLarge),
          if (movable) ...[
            const SizedBox(height: 4),
            // Whom a move applies to, as with the key (#1602).
            Row(
              key: ValueKey('live-order-scope-${scope.name}'),
              children: [
                Icon(
                  settingScopeIcon(scope),
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.canEditSet
                        ? l10n.liveOrderForSet
                        : l10n.liveOrderForNow,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (temporary) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.liveOrderTemporary,
                    key: const Key('live-order-temporary'),
                    style: theme.textTheme.labelLarge,
                  ),
                ),
                TextButton.icon(
                  key: const Key('live-order-reset'),
                  onPressed: _reset,
                  icon: const Icon(Icons.restart_alt),
                  label: Text(l10n.liveOrderReset),
                ),
              ],
            ),
          ],
        ],
      ),
    );
    Widget tile(int i) => ListTile(
      selected: i == current,
      leading: Text('${i + 1}'),
      title: Text(items[i].title(l10n)),
      subtitle: items[i].song?.songKey == null
          ? null
          : Text(items[i].song!.songKey!),
      trailing: movable
          ? ReorderableDragStartListener(
              index: i,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(
                  Icons.drag_handle,
                  semanticLabel: l10n.liveOrderMove,
                ),
              ),
            )
          : null,
      onTap: () => Navigator.pop(context, i),
    );
    if (!movable) {
      return ListView(
        controller: widget.scroll,
        children: [header, for (var i = 0; i < items.length; i++) tile(i)],
      );
    }
    return CustomScrollView(
      controller: widget.scroll,
      slivers: [
        SliverToBoxAdapter(child: header),
        SliverReorderableList(
          itemCount: items.length,
          onReorderItem: _move,
          itemBuilder: (context, i) => Material(
            key: ValueKey(items[i]),
            type: MaterialType.transparency,
            child: tile(i),
          ),
        ),
      ],
    );
  }
}
