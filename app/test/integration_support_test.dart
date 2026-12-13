// Tests of the helpers of the integration tests (app/integration_test/support.dart).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../integration_test/support.dart';

void main() {
  // Regression test (#1796): pumpUntil described its finder up front with
  // '$finder', which prints the finder's last result. A finder used again
  // after the screen changed then described unmounted elements and threw
  // "Null check operator used on a null value".
  testWidgets('pumpUntil takes a finder again after the screen changed', (
    tester,
  ) async {
    const key = Key('target');
    final target = find.byKey(key);
    await tester.pumpWidget(_Screen(before: true));
    await pumpUntil(tester, target);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_Screen(before: false));
    await pumpUntil(tester, target);
    expect(target, findsOneWidget);
  });

  testWidgets('pumpUntil names the finder when it times out', (tester) async {
    await tester.pumpWidget(const SizedBox());
    Object? error;
    try {
      await pumpUntil(
        tester,
        find.byKey(const Key('missing')),
        timeout: const Duration(milliseconds: 300),
      );
    } on TestFailure catch (e) {
      error = e;
    }
    expect(
      error,
      isA<TestFailure>().having(
        (e) => e.message,
        'message',
        contains("key [<'missing'>]"),
      ),
    );
  });
}

/// The keyed widget between stateful ones, so the finder's last search holds
/// elements that a new screen unmounts.
class _Screen extends StatelessWidget {
  const _Screen({required this.before});

  final bool before;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Column(
      children: [
        _Counter(key: ValueKey('a$before')),
        const Text('target', key: Key('target')),
        _Counter(key: ValueKey('b$before')),
        _Counter(key: ValueKey('c$before')),
      ],
    ),
  );
}

class _Counter extends StatefulWidget {
  const _Counter({super.key});

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  @override
  Widget build(BuildContext context) => const Text('counter');
}
