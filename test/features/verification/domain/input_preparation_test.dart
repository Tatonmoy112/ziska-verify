import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/domain/entities/prepared_input.dart';
import 'package:ziska_verify/features/verification/domain/services/input_format_validator.dart';
import 'package:ziska_verify/features/verification/domain/services/prepare_input.dart';
import 'package:ziska_verify/features/verification/domain/services/qr_link_parser.dart';

/// The formats of the Postman example (`GET formats`).
const formats = InputFormats(
  qr: CodeFormat(
    length: 12,
    characters: 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789',
  ),
);

void main() {
  group('QrLinkParser', () {
    const parser = QrLinkParser();
    final cases = <(String, String?)>[
      ('https://www.ziskaverify.com/q/Q8F2KD91XA7M', 'Q8F2KD91XA7M'),
      ('https://other-host.example/q/Q8F2KD91XA7M', 'Q8F2KD91XA7M'),
      ('https://a.example/q/x/q/Q8F2KD91XA7M', 'Q8F2KD91XA7M'),
      ('https://a.example/q/Q8F2KD91XA7M?utm=1', 'Q8F2KD91XA7M'),
      ('https://a.example/q/Q8F2KD91XA7M/', 'Q8F2KD91XA7M'),
      ('  https://a.example/q/Q8F2KD91XA7M  ', 'Q8F2KD91XA7M'),
      ('https://a.example/product/123', null),
      ('Q8F2KD91XA7M', null),
      ('https://a.example/q/', null),
    ];
    for (final (input, expected) in cases) {
      test('"$input" → $expected', () {
        expect(parser.parse(input), expected);
      });
    }

    // Backend DEC-430 (D17, 2026-11-24): a client's address may end in the
    // path of its verification page; the value is after the last `/q/`.
    test('TC-LOOK-133 a link with the verification page path', () {
      expect(
        parser.parse('https://www.ziska.com/verify/q/Q8F2KD91XA7M'),
        'Q8F2KD91XA7M',
      );
    });

    test('TC-LOOK-134 a deeper path, its case, and what may follow', () {
      for (final link in [
        'https://www.ziska.com/en/products/Verify_Now/q/Q8F2KD91XA7M',
        'https://www.ziska.com/Q/verify/q/Q8F2KD91XA7M',
        'https://www.ziska.com/verify/q/Q8F2KD91XA7M/',
        'https://www.ziska.com/verify/q/Q8F2KD91XA7M?src=box',
        'https://www.ziska.com/verify/q/Q8F2KD91XA7M#top',
      ]) {
        expect(parser.parse(link), 'Q8F2KD91XA7M', reason: link);
      }
    });

    test('TC-LOOK-135 a path that is not a product link', () {
      // `/q/` in the path itself: the last one holds the value.
      expect(
        parser.parse('https://www.ziska.com/q/verify/q/Q8F2KD91XA7M'),
        'Q8F2KD91XA7M',
      );
      for (final link in [
        'https://www.ziska.com/verify',
        'https://www.ziska.com/verify/q/',
        'https://www.ziska.com/verify/Q/Q8F2KD91XA7M',
        'https://www.ziska.com/verify/q',
      ]) {
        expect(parser.parse(link), isNull, reason: link);
      }
    });
  });

  group('InputFormatValidator', () {
    const validator = InputFormatValidator();
    final cases = <(String, bool)>[
      ('Q8F2KD91XA7M', true),
      ('q8f2kd91xa7m', true),
      ('q8f2kd91xa7_', false),
      // One character for one: a ligature whose capitals are two letters
      // ("ﬆ" → "ST") is not read as them.
      ('Q8F2KD91XA7ﬆ', false),
      ('Q8F2KD91XA7', false),
      ('', false),
    ];
    for (final (value, expected) in cases) {
      test('"$value" → $expected', () {
        expect(validator.accepts(value, formats.qr), expected);
      });
    }
  });

  group('PrepareInput', () {
    const prepare = PrepareInput();

    test('a QR link sends only the value after /q/, as read', () {
      final out = prepare(
        'https://www.ziskaverify.com/q/Q8F2KD91XA7M',
        formats,
      );
      expect(out, isA<ReadyInput>());
      expect((out as ReadyInput).value, 'Q8F2KD91XA7M');
    });

    // TC-LOOK-016: Scan a non-product QR.
    test('a QR that is not a product link is refused', () {
      final out = prepare('https://example.com/menu', formats);
      expect(out, isA<RefusedInput>());
    });
  });

  // docs/test-cases/04-lookup.md and 11-security.md: every input boundary.
  // Each case's ID is its table row's (`TC-$id`).
  group('Input boundaries (TC-SEC-016, -017)', () {
    const prepare = PrepareInput();
    const qr = 'Q8F2KD91XA7M';

    // (case, raw, value sent or null when refused)
    final cases = <(String, String, String?)>[
      (
        'LOOK-038',
        'https://www.ziskaverify.com/q/$qr',
        qr,
      ),
      (
        'LOOK-038',
        'http://www.ziskaverify.com/q/$qr',
        qr,
      ),
      ('LOOK-038', 'https://example.org/q/$qr', qr),
      ('LOOK-038', 'https://a.example/q/$qr?utm=1', qr),
      ('LOOK-038', 'https://a.example/q/$qr#top', qr),
      ('LOOK-038', 'https://a.example/q/$qr/', qr),
      (
        'LOOK-039',
        'https://a.example/q/AAAAAAAAAAAA/q/$qr',
        qr,
      ),
      (
        'LOOK-040',
        'https://a.example/q/Q8F2KD91XA7',
        null,
      ),
      (
        'LOOK-040',
        'https://a.example/q/Q8F2KD91XA7MX',
        null,
      ),
      (
        'LOOK-041',
        // A QR in lower case finds the same item: send it as read (guide
        // §4, "Reading a QR"); the server reads it in capitals.
        'https://a.example/q/${qr.toLowerCase()}',
        qr.toLowerCase(),
      ),
      // TC-LOOK-128: either case of the formats' letters; the length and
      // anything else still refused.
      (
        'LOOK-128',
        'https://a.example/q/Q8f2Kd91xA7m',
        'Q8f2Kd91xA7m',
      ),
      (
        'LOOK-128',
        'https://a.example/q/q8f2kd91xa7',
        null,
      ),
      (
        'LOOK-128',
        'https://a.example/q/q8f2kd91xa7!',
        null,
      ),
      ('LOOK-042', qr, null),
      ('SEC-016', 'javascript:alert(1)/q/$qr', qr),
      ('SEC-016', 'x' * 4000, null),
      ('SEC-016', 'intent://scan/#Intent;end', null),
      (
        'SEC-017',
        'https://a.example/q/Q8F2KD91XA7Ｍ',
        null,
      ),
      (
        'SEC-017',
        'https://a.example/q/Q8F2KD91​XA7M',
        null,
      ),
    ];

    for (final (id, raw, sent) in cases) {
      final shown =
          (raw.length > 50 ? '${raw.substring(0, 20)}… (${raw.length})' : raw)
              .replaceAll('\n', r'\n')
              .replaceAll('\t', r'\t');
      test(
        'TC-$id "$shown" → ${sent ?? 'refused'}',
        () {
          final out = prepare(raw, formats);
          if (sent == null) {
            expect(out, isA<RefusedInput>());
          } else {
            expect(out, isA<ReadyInput>());
            expect((out as ReadyInput).value, sent);
          }
        },
      );
    }

    test(
      'TC-LOOK-040 a QR value of the wrong length is "not a product QR"',
      () {
        final out = prepare('https://a.example/q/Q8F2KD91XA7', formats);
        // A QR refused for its form: the camera tells "not a product QR".
        expect(out, const RefusedInput());
      },
    );
  });
}
