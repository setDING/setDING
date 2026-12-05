import 'package:material_ui/material_ui.dart';

/// Lays out short tiles (people, contacts) in two columns where the width
/// allows it and in one otherwise (docs/development/ui-design.md, "Layout
/// and spacing", #1568). The entries run down the first column, then down
/// the second, so the order reads like in one column.
class TileColumns extends StatelessWidget {
  const TileColumns({
    super.key,
    required this.children,
    this.minColumnWidth = 300,
  });

  final List<Widget> children;

  /// Two columns only when each gets at least this width.
  final double minColumnWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 2 * minColumnWidth || children.length < 2) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        );
      }
      final first = (children.length + 1) ~/ 2;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children.sublist(0, first),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children.sublist(first),
            ),
          ),
        ],
      );
    },
  );
}
