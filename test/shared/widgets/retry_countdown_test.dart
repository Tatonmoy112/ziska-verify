import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/shared/widgets/retry_countdown.dart';

/// TC-ERR-059 (docs/test-cases/10-errors-network.md): a countdown shows the
/// seconds left and reaches 0 when the wait is over, not up to a second
/// later (production audit P-93).
void main() {
  Future<void> pump(WidgetTester tester, DateTime? until) => tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: RetryCountdown(
        until: until,
        builder: (_, seconds) => Text('$seconds'),
      ),
    ),
  );

  testWidgets('TC-ERR-059 normal: 30 s, then 29 a second later', (
    tester,
  ) async {
    await pump(tester, clock.now().add(const Duration(seconds: 30)));
    expect(find.text('30'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('29'), findsOneWidget);
    await tester.pump(const Duration(seconds: 29));
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('TC-ERR-059 edge: 1.5 s shows 2, 1 at 0.5 s, 0 at 1.5 s', (
    tester,
  ) async {
    await pump(tester, clock.now().add(const Duration(milliseconds: 1500)));
    expect(find.text('2'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('1'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('TC-ERR-059 worst: no wait, or one already over: 0 at once, '
      'and no timer left running', (tester) async {
    await pump(tester, null);
    expect(find.text('0'), findsOneWidget);
    await pump(tester, clock.now().subtract(const Duration(seconds: 5)));
    expect(find.text('0'), findsOneWidget);
    expect(tester.binding.transientCallbackCount, 0);
  });
}
