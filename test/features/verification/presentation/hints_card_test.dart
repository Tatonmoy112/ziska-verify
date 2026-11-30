import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/result_entry_cards.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';

/// TC-LOOK-148 … -150 (docs/test-cases/04-lookup.md): the HINTS of a
/// `not_found` result follow how the value was entered. A scanned QR is
/// told to type the serial; a typed serial is told its format and to scan
/// (final.md §13.1; the user's request of 2026-11-29).
void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  const formats = InputFormats(
    serialMaxDigits: 19,
    qr: CodeFormat(length: 12, characters: 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'),
  );
  const typeSerial = 'Type the serial printed on the pack instead.';
  const serialRule = 'A serial has digits only, up to 19 digits.';
  const scanQr = 'Scan the QR code instead of typing.';

  group('TC-LOOK-148 normal: a scanned QR is told to type the serial', () {
    test('one hint, about the serial on the pack', () {
      expect(HintsCard.hints(l10n, LookupWay.qr, formats), [typeSerial]);
    });

    test('a typed serial keeps its two hints', () {
      expect(HintsCard.hints(l10n, LookupWay.serial, formats), [
        serialRule,
        scanQr,
      ]);
    });
  });

  group('TC-LOOK-149 edge: without the formats', () {
    test('a scanned QR still has its hint; it needs no format', () {
      expect(HintsCard.hints(l10n, LookupWay.qr, null), [typeSerial]);
    });

    test('a typed serial keeps the scan hint only', () {
      expect(HintsCard.hints(l10n, LookupWay.serial, null), [scanQr]);
    });
  });

  group('TC-LOOK-150 worst: never a hint for the other way', () {
    test('a scan is never told the serial rule or to scan', () {
      final hints = HintsCard.hints(l10n, LookupWay.qr, formats);
      expect(hints, isNot(contains(serialRule)));
      expect(hints, isNot(contains(scanQr)));
    });

    test('with the serial card off, a scan is not told to type', () {
      // TC-UI-198: nowhere to type it (SHOW_SERIAL_FORM off).
      expect(
        HintsCard.hints(l10n, LookupWay.qr, formats, canType: false),
        isEmpty,
      );
      expect(
        HintsCard.hints(l10n, LookupWay.serial, formats, canType: false),
        [serialRule, scanQr],
      );
    });

    test('a typed serial is never told to type the serial', () {
      for (final f in [formats, null]) {
        expect(
          HintsCard.hints(l10n, LookupWay.serial, f),
          isNot(contains(typeSerial)),
        );
      }
    });
  });
}
