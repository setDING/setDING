import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../songs/song_attention.dart' show songReportedIcon;
import 'live_beat.dart';
import 'live_turn_area.dart';

/// The name of [action] where it is chosen (#2097); on stage an action that
/// switches something names what it does now.
String liveQuickActionLabel(AppLocalizations l10n, LiveQuickAction action) =>
    switch (action) {
      LiveQuickAction.controls => l10n.liveQuickControls,
      LiveQuickAction.overview => l10n.liveSetOverview,
      LiveQuickAction.leave => l10n.liveExit,
      LiveQuickAction.draw => l10n.annotationsDraw,
      LiveQuickAction.annotations => l10n.liveQuickAnnotations,
      LiveQuickAction.key => l10n.liveLabelKey,
      LiveQuickAction.capo => l10n.capo,
      LiveQuickAction.font => l10n.liveFontMenu,
      LiveQuickAction.chordView => l10n.liveQuickChordView,
      LiveQuickAction.beat => l10n.liveQuickBeat,
      LiveQuickAction.sendProgram => l10n.liveMidiSendAgain,
      LiveQuickAction.sync => l10n.syncNow,
      LiveQuickAction.project => l10n.projectionStart,
      LiveQuickAction.report => l10n.reportMistakeMenu,
    };

IconData liveQuickActionIcon(LiveQuickAction action) => switch (action) {
  LiveQuickAction.controls => Icons.tune,
  LiveQuickAction.overview => Icons.format_list_numbered,
  LiveQuickAction.leave => Icons.logout,
  LiveQuickAction.draw => Icons.draw,
  LiveQuickAction.annotations => Icons.visibility,
  LiveQuickAction.key => Icons.music_note,
  LiveQuickAction.capo => Icons.straighten,
  LiveQuickAction.font => Icons.format_size,
  LiveQuickAction.chordView => Icons.numbers,
  LiveQuickAction.beat => Icons.play_arrow,
  LiveQuickAction.sendProgram => Icons.piano,
  LiveQuickAction.sync => Icons.sync,
  LiveQuickAction.project => Icons.cast,
  LiveQuickAction.report => songReportedIcon,
};

/// The quick button of live mode (ADR-0007, #2097): half transparent at the
/// bottom edge of the stage, it opens the [actions] the person chose; with
/// one action it triggers it directly. Fills the stage, but takes only the
/// taps on and right beside it, so a near miss never turns the page; while
/// open a tap elsewhere closes it. Swipes turn everywhere.
class LiveQuickButton extends StatelessWidget {
  const LiveQuickButton({
    super.key,
    required this.actions,
    required this.run,
    required this.index,
    required this.left,
    required this.labels,
    required this.raised,
    required this.open,
    required this.onOpen,
    required this.onNext,
    required this.onPrevious,
    required this.annotationsShown,
    required this.projecting,
  });

  /// The chosen actions, from the top down.
  final List<LiveQuickAction> actions;

  /// What each action does for the item on stage; one that is missing is
  /// not available there. The beat is looked up here.
  final Map<LiveQuickAction, VoidCallback> run;

  /// The item on stage, for its beat.
  final int index;

  /// At the bottom left instead of the bottom right.
  final bool left;

  /// The open actions with their names; otherwise only their icons, with
  /// the name on a long press.
  final bool labels;

  /// Above the projection bar, where the stage is too narrow for both.
  final bool raised;

  final bool open;
  final ValueChanged<bool> onOpen;

  /// Swipes turn, as on the stage.
  final VoidCallback onNext;
  final VoidCallback onPrevious;

  final bool annotationsShown;
  final bool projecting;

  /// The button's distance from the side of the stage, and from its bottom:
  /// above most of the touch zone of the progress bar (#979).
  static const _side = 16.0;
  static const _bottom = 24.0;
  static const _raisedBottom = 72.0;

  /// How far around the button a tap does not turn the page.
  static const _guard = 16.0;

  static const _opacity = 0.5;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final beat = LiveBeatScope.of(context);
    final canBeat = beat != null && beat.canBeat(index);
    final available = [
      for (final action in actions)
        if (action == LiveQuickAction.beat ? canBeat : run.containsKey(action))
          action,
    ];
    if (available.isEmpty) return const SizedBox.shrink();

    String label(LiveQuickAction action) => switch (action) {
      LiveQuickAction.beat =>
        beat!.isRunning(index) ? l10n.beatStop : l10n.beatStart,
      LiveQuickAction.annotations =>
        annotationsShown ? l10n.annotationsHide : l10n.annotationsShow,
      LiveQuickAction.project when projecting => l10n.projectionLinks,
      _ => liveQuickActionLabel(l10n, action),
    };
    IconData icon(LiveQuickAction action) => switch (action) {
      LiveQuickAction.beat when beat!.isRunning(index) => Icons.stop,
      LiveQuickAction.annotations when annotationsShown => Icons.visibility_off,
      LiveQuickAction.project when projecting => Icons.cast_connected,
      _ => liveQuickActionIcon(action),
    };
    // The beat counts from the touch, not from the release (#2012).
    Widget trigger(
      LiveQuickAction action,
      Widget Function(VoidCallback onPressed) button,
    ) => action != LiveQuickAction.beat
        ? button(() {
            onOpen(false);
            run[action]!();
          })
        : TouchTime(
            clock: beat!.metronome.touchTime,
            builder: (context, take) => button(() {
              final tappedAt = take();
              onOpen(false);
              unawaited(beat.toggle(index, tappedAt: tappedAt));
            }),
          );

    Widget round(IconData icon, String tooltip, VoidCallback onPressed) =>
        FloatingActionButton(
          key: const Key('live-quick-button'),
          heroTag: null,
          elevation: open ? null : 0,
          tooltip: tooltip,
          onPressed: onPressed,
          child: Icon(icon),
        );
    Widget choice(LiveQuickAction action, VoidCallback onPressed) {
      final key = ValueKey('live-quick-${action.name}');
      if (!labels) {
        return IconButton.filledTonal(
          key: key,
          style: IconButton.styleFrom(
            // As wide as the button, in one line with it.
            fixedSize: const Size.square(56),
            elevation: 3,
            shadowColor: scheme.shadow,
            backgroundColor: scheme.secondaryContainer,
            foregroundColor: scheme.onSecondaryContainer,
          ),
          tooltip: label(action),
          onPressed: onPressed,
          icon: Icon(icon(action)),
        );
      }
      return FilledButton.tonalIcon(
        key: key,
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          elevation: 3,
          backgroundColor: scheme.secondaryContainer,
          foregroundColor: scheme.onSecondaryContainer,
        ),
        onPressed: onPressed,
        icon: Icon(icon(action)),
        label: Text(
          label(action),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    // By the choice, not by what is available: the same tap does not
    // trigger an action on one song and open the actions on the next.
    final single = actions.length == 1;
    final main = single
        ? trigger(
            available.single,
            (onPressed) => round(
              icon(available.single),
              label(available.single),
              onPressed,
            ),
          )
        : round(
            open ? Icons.close : Icons.more_horiz,
            open ? l10n.liveQuickClose : l10n.liveQuickOpen,
            () => onOpen(!open),
          );
    final corner = left ? Alignment.bottomLeft : Alignment.bottomRight;
    final bottom = raised ? _raisedBottom : _bottom;
    Widget area({required VoidCallback onTap, required Widget child}) =>
        LiveTurnArea(
          onTap: (_) => onTap(),
          onNext: onNext,
          onPrevious: onPrevious,
          onWidth: (_) {},
          // Takes the taps, so none reaches the stage below.
          child: ColoredBox(color: Colors.transparent, child: child),
        );

    if (!open || single) {
      return Align(
        alignment: corner,
        child: area(
          onTap: () {},
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              left ? _side : _guard,
              _guard,
              left ? _guard : _side,
              bottom,
            ),
            child: RepaintBoundary(
              child: Opacity(opacity: _opacity, child: main),
            ),
          ),
        ),
      );
    }
    final side = left ? CrossAxisAlignment.start : CrossAxisAlignment.end;
    return Stack(
      fit: StackFit.expand,
      children: [
        area(onTap: () => onOpen(false), child: const SizedBox.expand()),
        Align(
          alignment: corner,
          child: Padding(
            padding: EdgeInsets.fromLTRB(_side, 8, _side, bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: side,
              children: [
                // A second column where the stage is low (a phone in
                // landscape).
                Flexible(
                  child: Wrap(
                    direction: Axis.vertical,
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: left
                        ? WrapCrossAlignment.start
                        : WrapCrossAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final action in available)
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 280),
                          child: trigger(
                            action,
                            (onPressed) => choice(action, onPressed),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                main,
              ],
            ),
          ),
        ),
      ],
    );
  }
}
