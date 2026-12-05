import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';

/// The time for the clock and the playing time of live mode (#1505); tests
/// and screenshots set a fixed one.
final liveNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// [time] as the clock of live mode writes it: hours and minutes, never
/// seconds, which would tick in the corner of the eye on stage.
///
/// [systemText] is the time as the device and its language write it, used
/// for [ClockFormat.system].
String formatLiveClock(
  DateTime time,
  ClockFormat format, {
  required String Function() systemText,
}) => switch (format) {
  ClockFormat.system => systemText(),
  ClockFormat.h24 => '${_two(time.hour)}:${_two(time.minute)}',
  // Written the same in every language: the person asked for this format.
  ClockFormat.h12 =>
    '${time.hour % 12 == 0 ? 12 : time.hour % 12}:${_two(time.minute)} '
        '${time.hour < 12 ? 'AM' : 'PM'}',
};

String _two(int n) => n.toString().padLeft(2, '0');

/// The whole minutes between [since] and [now], never negative (the clock
/// of the device may be set back while playing).
int liveElapsedMinutes(DateTime since, DateTime now) {
  final minutes = now.difference(since).inMinutes;
  return minutes < 0 ? 0 : minutes;
}

/// Rebuilds its state whenever the text it shows changes: once a minute, at
/// the moment [untilNextChange] names.
mixin _MinuteTicker<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  Timer? _timer;

  DateTime now() => ref.read(liveNowProvider)();

  /// How long the text shown at [now] stays right.
  Duration untilNextChange(DateTime now);

  @override
  void initState() {
    super.initState();
    schedule();
  }

  void schedule() {
    _timer?.cancel();
    final wait = untilNextChange(now());
    _timer = Timer(
      // Never a zero or negative wait, which would spin.
      wait < const Duration(milliseconds: 50)
          ? const Duration(milliseconds: 50)
          : wait,
      () {
        if (!mounted) return;
        setState(() {});
        schedule();
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

/// The time of day in the info line of live mode (#1505, ADR-0007).
class LiveClock extends ConsumerStatefulWidget {
  const LiveClock({super.key, required this.format});

  final ClockFormat format;

  @override
  ConsumerState<LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends ConsumerState<LiveClock> with _MinuteTicker {
  @override
  Duration untilNextChange(DateTime now) => DateTime(
    now.year,
    now.month,
    now.day,
    now.hour,
    now.minute + 1,
  ).difference(now);

  @override
  Widget build(BuildContext context) {
    final time = now();
    return Text(
      formatLiveClock(
        time,
        widget.format,
        systemText: () => MaterialLocalizations.of(context).formatTimeOfDay(
          TimeOfDay.fromDateTime(time),
          alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
        ),
      ),
      key: const Key('live-clock'),
      style: Theme.of(context).textTheme.titleSmall,
    );
  }
}

/// The playing time in the info line of live mode (#1505): the minutes
/// since [since]. A tap calls [onRestart].
class LiveElapsed extends ConsumerStatefulWidget {
  const LiveElapsed({super.key, required this.since, required this.onRestart});

  final DateTime since;
  final VoidCallback onRestart;

  @override
  ConsumerState<LiveElapsed> createState() => _LiveElapsedState();
}

class _LiveElapsedState extends ConsumerState<LiveElapsed> with _MinuteTicker {
  @override
  Duration untilNextChange(DateTime now) {
    final next = widget.since.add(
      Duration(minutes: liveElapsedMinutes(widget.since, now) + 1),
    );
    return next.difference(now);
  }

  @override
  void didUpdateWidget(LiveElapsed old) {
    super.didUpdateWidget(old);
    if (old.since != widget.since) schedule();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Tooltip(
      message: l10n.liveElapsedTooltip,
      child: InkWell(
        key: const Key('live-elapsed'),
        borderRadius: BorderRadius.circular(4),
        onTap: widget.onRestart,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.timer_outlined, size: 18),
              const SizedBox(width: 4),
              Text(
                l10n.liveElapsedMinutes(
                  liveElapsedMinutes(widget.since, now()),
                ),
                style: theme.textTheme.titleSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
