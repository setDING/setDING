import 'package:flutter_test/flutter_test.dart';
import 'package:setding/audio/engine_clock.dart';

Duration ms(int v) => Duration(milliseconds: v);

/// The time of the click engine between audio buffers (ADR-0026, #545).
void main() {
  late Duration engine;
  late Duration wall;
  late EngineClock clock;

  setUp(() {
    engine = Duration.zero;
    wall = Duration.zero;
    clock = EngineClock(engine: () => engine, wall: () => wall);
  });

  test('fills the gap between engine steps with the wall clock', () {
    engine = ms(1000);
    wall = ms(5000);
    expect(clock.now(), ms(1000));
    wall = ms(5030);
    expect(clock.now(), ms(1030));
    engine = ms(1046);
    wall = ms(5046);
    expect(clock.now(), ms(1046));
  });

  test('does not run ahead of an engine that stands', () {
    // The engine is not started yet while the app runs for minutes (#545).
    wall = ms(76368);
    expect(clock.now(), Duration.zero);
    wall = ms(80000);
    expect(clock.now(), clock.maxExtrapolation);
    engine = ms(10);
    wall = ms(80010);
    expect(clock.now(), clock.maxExtrapolation);
  });

  test('stands while the engine device idles, then follows it again', () {
    engine = ms(2000);
    wall = ms(2000);
    clock.now();
    // The device stops; the playhead stands for a minute.
    wall = ms(62000);
    expect(clock.now(), ms(2000) + clock.maxExtrapolation);
    engine = ms(2200);
    wall = ms(62300);
    expect(clock.now(), ms(2200));
  });

  test('never runs backwards', () {
    engine = ms(1000);
    clock.now();
    wall = ms(80);
    final before = clock.now();
    // The next engine step lands before the extrapolated time.
    engine = ms(1046);
    wall = ms(90);
    final after = clock.now();
    expect(after, greaterThanOrEqualTo(before));
    engine = ms(1060);
    expect(clock.now(), after);
  });

  test('reset takes the engine time as it is now', () {
    // A wrong (too late) time from before is dropped by the reset.
    wall = ms(76368);
    clock.now();
    engine = ms(3390);
    clock.reset();
    expect(clock.now(), ms(3390));
    wall = ms(76398);
    expect(clock.now(), ms(3420));
  });

  test('measures the offset over uneven engine steps (#2012)', () {
    // The engine is 46 ms further with each step; the device asks for the
    // steps in a rhythm of its own, up to 40 ms late.
    Duration engineAt(int wallMs) {
      var steps = 0;
      while ((steps + 1) * 46 + ((steps + 1) * 13) % 41 <= wallMs) {
        steps++;
      }
      return ms(steps * 46);
    }

    for (final startAt in [700, 733, 801, 1234]) {
      final clock = EngineClock(engine: () => engine, wall: () => wall);
      for (var t = 0; t <= startAt; t += 5) {
        wall = ms(t);
        engine = engineAt(t);
        clock.now();
      }
      expect(clock.measured, isTrue);
      final error = clock.now() - wall;
      expect(error.inMilliseconds.abs(), lessThanOrEqualTo(6));
      // A start keeps the measured time.
      clock.resetIfStood();
      expect(clock.now() - wall, error);
    }
  });

  test('read only now and then, the time is behind; read every 15 ms it '
      'is exact (#2019)', () {
    // Regression test for #2019: the latency calibration read the clock
    // only at its taps, so the delay it measured was too small.
    Duration engineAt(int wallMs) {
      var steps = 0;
      while ((steps + 1) * 46 + ((steps + 1) * 13) % 41 <= wallMs) {
        steps++;
      }
      return ms(steps * 46);
    }

    /// The errors at taps about 600 ms apart, with a read every [every] ms.
    List<int> errorsAtTaps({required int every}) {
      final clock = EngineClock(engine: () => engine, wall: () => wall);
      final errors = <int>[];
      // Not at 0, where the two clocks agree by construction.
      for (var t = 1; t <= 6500; t++) {
        final tap = t >= 700 && (t - 700) % 613 == 0;
        if (!tap && t % every != 0) continue;
        wall = ms(t);
        engine = engineAt(t);
        final now = clock.now();
        if (tap) errors.add((now - wall).inMilliseconds);
      }
      // The calibration skips the first two taps too.
      return errors.sublist(2)..sort();
    }

    final sparse = errorsAtTaps(every: 100000);
    final dense = errorsAtTaps(every: 15);
    expect(sparse, hasLength(8));
    // The median of the taps is what the calibration stores.
    int median(List<int> sorted) => (sorted[3] + sorted[4]) ~/ 2;
    expect(median(sparse), lessThan(median(dense) - 10));
    expect(sparse.last - sparse.first, greaterThan(20));
    // Read often, every tap gets the same time.
    expect(dense.first.abs(), lessThanOrEqualTo(6));
    expect(dense.last.abs(), lessThanOrEqualTo(6));
  });

  test('a standing engine is measured anew (#2012)', () {
    for (var t = 0; t <= 1000; t += 10) {
      wall = engine = ms(t);
      clock.now();
    }
    expect(clock.measured, isTrue);
    wall = ms(9000);
    clock.resetIfStood();
    expect(clock.measured, isFalse);
    expect(clock.now(), ms(1000));
  });
}
