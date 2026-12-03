import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:ziska_verify/core/utils/reference_display.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/verification_result_card.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';

void main() {
  setUpAll(tz_data.initializeTimeZones);

  Future<void> pump(WidgetTester tester, LookupResult result) =>
      tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: VerificationResultCard(result: result),
            ),
          ),
        ),
      );

  // TC-LOOK-007: Genuine or Invalid only (the user's decision of
  // 2026-11-29).
  testWidgets('every result is Genuine or Invalid, with the reference', (
    tester,
  ) async {
    final titles = {
      LookupOutcome.valid: 'Genuine Product',
      LookupOutcome.warning: 'Invalid Product',
      LookupOutcome.notFound: 'Invalid Product',
      LookupOutcome.unassigned: 'Invalid Product',
      LookupOutcome.unknown: 'Invalid Product',
    };
    for (final MapEntry(key: outcome, value: title) in titles.entries) {
      await pump(
        tester,
        LookupResult(
          ref: 'MA-$outcome',
          outcome: outcome,
          reasons: const [],
          at: DateTime.utc(2026, 11, 25, 3, 14),
        ),
      );
      expect(find.text(title), findsOneWidget, reason: '$outcome');
      // Shown only while the switch shows it (N20).
      expect(
        find.text('MA-$outcome'),
        ReferenceDisplay.shown ? findsOneWidget : findsNothing,
      );
    }
  });

  // TC-LOOK-009: Unknown result is never genuine.
  testWidgets('an unknown result is never shown as genuine', (tester) async {
    await pump(
      tester,
      LookupResult(
        ref: 'R',
        outcome: LookupOutcome.unknown,
        reasons: const [],
        at: DateTime.utc(2026, 11, 25, 3, 14),
      ),
    );
    expect(find.text('Genuine Product'), findsNothing);
    expect(find.text('Invalid Product'), findsOneWidget);
  });

  // TC-LOOK-008: a problem item is Invalid, its reasons not shown.
  testWidgets('a warning is Invalid, without its reasons', (
    tester,
  ) async {
    await pump(
      tester,
      LookupResult(
        ref: 'R',
        outcome: LookupOutcome.warning,
        reasons: const [
          LookupReason.recalled,
          LookupReason.expired,
          LookupReason.damaged,
          LookupReason.switchedOff,
          LookupReason.unknown,
        ],
        at: DateTime.utc(2026, 11, 25, 3, 14),
      ),
    );
    expect(find.text('Invalid Product'), findsOneWidget);
    expect(find.text('Invalid'), findsOneWidget);
    for (final label in [
      'Batch recalled',
      'Expired',
      'Marked damaged',
      'Batch switched off',
      'Needs attention',
    ]) {
      expect(find.text(label), findsNothing, reason: label);
    }
    expect(find.textContaining('check number'), findsNothing);
    expect(find.textContaining('CHECKED BEFORE'), findsNothing);
  });
}
