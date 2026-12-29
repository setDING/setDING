import 'package:material_ui/material_ui.dart';

import '../../settings/settings.dart';
import 'live_beat.dart';
import 'live_item.dart';

/// The pages of live mode with the drum panel (ADR-0026): on wide stages
/// ([wide]) below the beat band and beside the set, in the panel on small
/// ones ([compact], with the song map when [compactMap]), or alone. Empty
/// areas of the set are tap zones ([onStageTap]); the beat area is the button
/// that starts and stops the beat (#2010).
class LiveStageLayout extends StatelessWidget {
  const LiveStageLayout({
    super.key,
    required this.page,
    required this.items,
    required this.current,
    required this.onSelect,
    required this.onStageTap,
    required this.compact,
    required this.compactMap,
    required this.wide,
    required this.landscape,
    required this.panelWidth,
    required this.drumView,
    required this.onView,
    required this.onControls,
    this.fontScale = 1.0,
  });

  /// The pages of the set.
  final Widget page;
  final List<LiveItem> items;
  final int current;
  final ValueChanged<int> onSelect;

  /// A tap at this horizontal position of the stage.
  final ValueChanged<double> onStageTap;
  final bool compact;
  final bool compactMap;
  final bool wide;

  /// The small stage is in landscape: beat and set side by side.
  final bool landscape;

  /// The width of the set on wide stages.
  final double panelWidth;
  final DrumPanelView drumView;
  final ValueChanged<DrumPanelView> onView;

  /// Shows or hides the live controls (small stages).
  final VoidCallback onControls;

  /// The font scale of the drummer view for the set list (#1757).
  final double fontScale;

  /// The height of the beat band of a wide stage [height] high: a quarter,
  /// at least room for the tempo and the dots.
  static double beatBandHeight(double height) =>
      (height * 0.25).clamp(140.0, 280.0);

  /// The part of a [stage] with a drum panel that the beat area leaves to
  /// the tap zones: below it, or beside it on small stages in [landscape].
  static Rect tapZones(
    Size stage, {
    required bool wide,
    required bool landscape,
  }) {
    final area = Offset.zero & stage;
    if (!wide && landscape) {
      return Rect.fromLTRB((stage.width + 1) / 2, 0, area.right, area.bottom);
    }
    final beat = wide ? beatBandHeight(stage.height) : (stage.height - 1) / 3;
    return Rect.fromLTRB(0, beat + 1, area.right, area.bottom);
  }

  @override
  Widget build(BuildContext context) {
    return compact
        ? Stack(
            fit: StackFit.expand,
            children: [
              // The pages stay built for the page
              // controller and the preparation, unseen
              // unless they show the song map.
              if (!compactMap) Offstage(child: page),
              // Empty areas of the set are the tap
              // zones; the beat area, the set list and
              // the buttons keep their taps.
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) => onStageTap(d.localPosition.dx),
                child: DrumPanel(
                  items: items,
                  current: current,
                  onSelect: onSelect,
                  direction: landscape ? Axis.horizontal : Axis.vertical,
                  view: drumView,
                  onView: onView,
                  onControls: onControls,
                  songMap: compactMap ? page : null,
                  fontScale: fontScale,
                ),
              ),
            ],
          )
        : !wide
        ? page
        // Wide stages (#1719): the beat as a band across the top, below
        // it the set and the song map half and half.
        : LayoutBuilder(
            // Empty areas of the set and the dividers are part of the tap
            // zones; the beat band, the set list and the song map (below
            // this detector) keep their taps.
            builder: (context, constraints) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => onStageTap(d.localPosition.dx),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    key: const Key('drum-band'),
                    height: beatBandHeight(constraints.maxHeight),
                    child: LargeBeat(index: current, band: true),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          width: panelWidth,
                          child: DrumSetList(
                            items: items,
                            current: current,
                            onSelect: onSelect,
                            fontScale: fontScale,
                          ),
                        ),
                        const VerticalDivider(width: 1),
                        Expanded(child: page),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
  }
}
