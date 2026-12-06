import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/core/utils/reference_display.dart';

import '../fakes/roles.dart';
import 'harness.dart';

/// Flow tests: LOOK and ERR (docs/test-cases/04-lookup.md,
/// 10-errors-network.md).
void main() {
  Future<void> lookUpSerial(FlowApp app, String serial) async {
    await app.enter(const Key('verify.input'), serial);
    await app.tap(find.byKey(const Key('verify.submit')));
  }

  group('LOOK', () {
    testWidgets('TC-LOOK-001 the formats load', (tester) async {
      final app = await startApp(tester);
      expect(find.text('Up to 19 digits'), findsOneWidget);
      expect(app.backend.sent('GET', 'formats'), hasLength(1));
    });

    // TC-LOOK-054: Masked code shown as received.
    testWidgets('TC-LOOK-006 a valid result shows the item and reference', (
      tester,
    ) async {
      final app = await startApp(tester);
      await lookUpSerial(app, '1000001');

      expect(find.text('Genuine Product'), findsOneWidget);
      expect(find.text('Paracetamol 500'), findsOneWidget);
      expect(find.text('*****7K2'), findsOneWidget);
      expect(find.text('B-1042'), findsOneWidget);
      expect(find.text('MA-2026-000123'), whileReferenceShown(findsOneWidget));
      expect(app.backend.sent('POST', 'lookups').single.data, {
        'way': 'serial',
        'value': '1000001',
      });
    });

    // The reference's copy case of 04-lookup.md: blocked (⛔) while the
    // reference is hidden (N20), so it names no case ID; it runs again,
    // and is cited again, when ReferenceDisplay.shown is turned on.
    testWidgets(
      'the reference can be copied',
      (tester) async {
        final app = await startApp(tester);
        await lookUpSerial(app, '1000001');
        await app.tap(find.byTooltip('Copy Reference Number'));
        expect(find.text('Copied'), findsWidgets);
      },
      // Copy goes with the reference while it is hidden (N20, TC-UI-246).
      skip: !ReferenceDisplay.shown,
    );

    testWidgets('TC-LOOK-011 the Report button only with incident:report', (
      tester,
    ) async {
      // The actions follow the cards: scrolled to the end first.
      Future<void> toEnd() => tester.scrollUntilVisible(
        find.text('Check Another Item'),
        300,
        scrollable: find.byType(Scrollable).last,
      );

      var app = await startApp(tester, profile: Roles.fieldInspector);
      await lookUpSerial(app, '1000001');
      await toEnd();
      expect(find.byKey(const Key('result.report')), findsOneWidget);

      app = await startApp(tester, profile: Roles.auditor);
      await lookUpSerial(app, '1000001');
      expect(find.text('Genuine Product'), findsOneWidget);
      await toEnd();
      expect(find.byKey(const Key('result.report')), findsNothing);
    });
  });

  group('ERR', () {
    testWidgets('TC-ERR-003 no connection while verifying', (tester) async {
      final app = await startApp(
        tester,
        overrides: {'POST lookups': offline()},
      );
      await lookUpSerial(app, '1000001');
      expect(
        find.text('Unable to check. Check the connection and try again.'),
        findsOneWidget,
      );
    });
  });
}
