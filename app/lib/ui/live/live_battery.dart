import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../platform/device_battery.dart';

/// The battery level in the info line of live mode (#1515, ADR-0007): full
/// screen hides the one of the system. Read when live mode opens, then
/// every minute and whenever the device is put on or taken off the charger.
/// Shows nothing on a device without a battery.
class LiveBattery extends ConsumerStatefulWidget {
  const LiveBattery({super.key});

  /// How often the level is read again.
  static const interval = Duration(minutes: 1);

  @override
  ConsumerState<LiveBattery> createState() => _LiveBatteryState();
}

class _LiveBatteryState extends ConsumerState<LiveBattery> {
  late final BatteryPlatform _platform = ref.read(batteryPlatformProvider);
  Timer? _timer;
  StreamSubscription<void>? _changes;
  BatteryReading? _reading;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
    _timer = Timer.periodic(LiveBattery.interval, (_) => _read());
    _changes = _platform.changes.listen((_) => _read());
  }

  Future<void> _read() async {
    final reading = await _platform.read();
    if (!mounted || reading == _reading) return;
    setState(() => _reading = reading);
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_changes?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reading = _reading;
    if (reading == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // Only a battery that needs the charger stands out (quiet by default,
    // ADR-0051).
    final color = reading.low ? theme.colorScheme.error : null;
    final label = reading.low
        ? l10n.liveBatteryLow
        : reading.onCharger
        ? l10n.liveBatteryOnCharger
        : l10n.liveBattery;
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: Tooltip(
        message: label,
        child: Row(
          key: Key(
            reading.low
                ? 'live-battery-low'
                : reading.onCharger
                ? 'live-battery-on-charger'
                : 'live-battery',
          ),
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              reading.low
                  ? Icons.battery_alert
                  : reading.onCharger
                  ? Icons.battery_charging_full
                  : Icons.battery_std,
              size: 18,
              color: color,
              semanticLabel: label,
            ),
            const SizedBox(width: 2),
            Text(
              l10n.liveBatteryLevel(reading.level),
              style: theme.textTheme.titleSmall?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
