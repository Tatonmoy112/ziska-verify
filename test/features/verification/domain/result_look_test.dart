import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';

/// TC-LOOK-142 … -144 (docs/test-cases/04-lookup.md): the app shows only
/// two results, Genuine and Invalid (the user's decision of 2026-11-29,
/// final.md §13.1): Genuine when the backend says `valid`, or an old check
/// whose only reason is `checked_before`; Invalid for everything else.
void main() {
  ResultLook look(LookupOutcome outcome, [List<LookupReason> r = const []]) =>
      ResultLook.of(outcome, r);

  test('TC-LOOK-142 valid is Genuine; every problem is Invalid', () {
    expect(look(LookupOutcome.valid), ResultLook.genuine);
    for (final reason in [
      LookupReason.recalled,
      LookupReason.expired,
      LookupReason.damaged,
      LookupReason.switchedOff,
    ]) {
      expect(
        look(LookupOutcome.warning, [reason]),
        ResultLook.invalid,
        reason: '$reason',
      );
    }
    for (final outcome in [
      LookupOutcome.notFound,
      LookupOutcome.unassigned,
      LookupOutcome.unknown,
    ]) {
      expect(look(outcome), ResultLook.invalid, reason: '$outcome');
    }
  });

  test(
    'TC-LOOK-143 an old repeat is Genuine; with a real problem it is not',
    () {
      expect(
        look(LookupOutcome.warning, [LookupReason.checkedBefore]),
        ResultLook.genuine,
      );
      expect(
        look(LookupOutcome.warning, [
          LookupReason.checkedBefore,
          LookupReason.checkedBefore,
        ]),
        ResultLook.genuine,
      );
      expect(
        look(LookupOutcome.warning, [
          LookupReason.checkedBefore,
          LookupReason.expired,
        ]),
        ResultLook.invalid,
      );
      // A reason the app does not know is never taken as fine.
      expect(
        look(LookupOutcome.warning, [
          LookupReason.checkedBefore,
          LookupReason.unknown,
        ]),
        ResultLook.invalid,
      );
    },
  );

  test('TC-LOOK-144 never Genuine by default', () {
    // A warning without reasons, and checked_before on anything but a
    // warning, are Invalid: only `valid` and an old repeat are Genuine.
    expect(look(LookupOutcome.warning), ResultLook.invalid);
    for (final outcome in [
      LookupOutcome.notFound,
      LookupOutcome.unassigned,
      LookupOutcome.unknown,
    ]) {
      expect(
        look(outcome, [LookupReason.checkedBefore]),
        ResultLook.invalid,
        reason: '$outcome',
      );
    }
    expect(LookupReason.fromWire('checked_before'), LookupReason.checkedBefore);
  });
}
