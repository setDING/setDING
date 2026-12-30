import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../util/log.dart';

/// The battery of the device at one moment.
class BatteryReading {
  const BatteryReading({required this.level, required this.onCharger});

  /// At or below this level a battery that is not on the charger is [low].
  static const lowLevel = 20;

  /// The charge in percent, 0 to 100.
  final int level;

  /// Whether the device is on the charger (charging, full, or connected
  /// without charging).
  final bool onCharger;

  /// Whether the device should be put on the charger soon.
  bool get low => !onCharger && level <= lowLevel;

  @override
  bool operator ==(Object other) =>
      other is BatteryReading &&
      other.level == level &&
      other.onCharger == onCharger;

  @override
  int get hashCode => Object.hash(level, onCharger);
}

/// Reads the battery of the device.
abstract interface class BatteryPlatform {
  /// The battery right now, null when the device has none or does not tell
  /// (a desktop PC, a browser without the Battery Status API).
  Future<BatteryReading?> read();

  /// Fires when the device is put on or taken off the charger.
  Stream<void> get changes;
}

/// [BatteryPlatform] of `battery_plus`: the battery manager on Android, the
/// device on iOS, the power status on Windows, UPower on Linux and the
/// Battery Status API in the browser.
class PluginBatteryPlatform implements BatteryPlatform {
  PluginBatteryPlatform();

  static const _log = Log('battery');

  final _battery = Battery();
  bool _reported = false;

  @override
  Future<BatteryReading?> read() async {
    try {
      final state = await _battery.batteryState;
      // A device without a battery answers "unknown" (with a level of 0 on
      // Linux): nothing to show.
      if (state == BatteryState.unknown) return null;
      final level = await _battery.batteryLevel;
      if (level < 0 || level > 100) return null;
      return BatteryReading(
        level: level,
        onCharger: state != BatteryState.discharging,
      );
    } catch (e) {
      // Said once: live mode asks every minute.
      if (!_reported) _log.warning('Cannot read the battery: $e');
      _reported = true;
      return null;
    }
  }

  @override
  Stream<void> get changes => _battery.onBatteryStateChanged
      .map<void>((_) {})
      .handleError((Object _) {});
}

/// A battery for tests and screenshots.
class FakeBatteryPlatform implements BatteryPlatform {
  FakeBatteryPlatform([this.reading]);

  /// What [read] answers; null is a device without a battery.
  BatteryReading? reading;

  final _changes = StreamController<void>.broadcast();

  @override
  Future<BatteryReading?> read() async => reading;

  @override
  Stream<void> get changes => _changes.stream;

  /// The device was put on or taken off the charger.
  void plug({required bool onCharger}) {
    final now = reading;
    if (now != null) {
      reading = BatteryReading(level: now.level, onCharger: onCharger);
    }
    _changes.add(null);
  }
}

final batteryPlatformProvider = Provider<BatteryPlatform>(
  (ref) => PluginBatteryPlatform(),
);

/// The battery of the device while someone watches it (the overview's
/// *Ready to play*, #1522): read at once, every minute and whenever the
/// device is put on or taken off the charger. Null without a battery.
final batteryReadingProvider = StreamProvider.autoDispose<BatteryReading?>((
  ref,
) {
  final platform = ref.watch(batteryPlatformProvider);
  final readings = StreamController<BatteryReading?>();
  Future<void> read() async {
    final reading = await platform.read();
    if (!readings.isClosed) readings.add(reading);
  }

  unawaited(read());
  final timer = Timer.periodic(const Duration(minutes: 1), (_) => read());
  final changes = platform.changes.listen((_) => read());
  ref.onDispose(() {
    timer.cancel();
    unawaited(changes.cancel());
    unawaited(readings.close());
  });
  return readings.stream;
});
