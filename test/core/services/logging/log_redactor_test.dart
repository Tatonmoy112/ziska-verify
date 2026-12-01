import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/core/services/logging/log_redactor.dart';

void main() {
  // TC-SEC-002: Secrets never logged.
  group('LogRedactor', () {
    test('removes bearer passes', () {
      expect(
        LogRedactor.redact('Authorization: Bearer eyJabc.def-ghi_jk'),
        'Authorization: Bearer ***',
      );
    });

    test('removes secret JSON fields', () {
      final out = LogRedactor.redact(
        '{"password":"hunter2","refresh_token":"Xk2","phone_id":"Qm9",'
        '"value":"481516234200","email":"a@b.c"}',
      );
      expect(out, isNot(contains('hunter2')));
      expect(out, isNot(contains('Xk2')));
      expect(out, isNot(contains('Qm9')));
      expect(out, isNot(contains('481516234200')));
      // An email is personal data; warnings reach the crash log (P-68).
      expect(out, isNot(contains('a@b.c')));
    });

    test('removes 6-digit emailed codes', () {
      expect(LogRedactor.redact('code 123456 sent'), 'code *** sent');
    });

    test('keeps request ids and routes', () {
      const line = 'GET checks → 400 (request_id 6f1c-ab)';
      expect(LogRedactor.redact(line), line);
    });
  });

  // TC-SEC-049 (docs/test-cases/11-security.md): the gaps of production
  // audit P-68 closed, and what a reader needs still readable.
  group('TC-SEC-049 normal: each secret the redactor missed', () {
    const jwt = 'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.c2lnbmF0dXJl';

    test('a pass without "Bearer"', () {
      expect(LogRedactor.redact('access $jwt kept'), 'access *** kept');
    });

    test('a serial of any length, and a phone number', () {
      expect(LogRedactor.redact('serial 1000001'), 'serial ***');
      final long = '1' * 40;
      expect(LogRedactor.redact('serial $long sent'), 'serial *** sent');
      expect(LogRedactor.redact('call +8801712345678'), 'call +***');
    });

    test('the keys that carry one', () {
      for (final key in [
        'serial',
        'email',
        'challenge_id',
        'token',
        'reset_token',
      ]) {
        expect(
          LogRedactor.redact('{"$key":"secret-$key"}'),
          '{"$key":"***"}',
          reason: key,
        );
      }
    });

    test('an email in a sentence', () {
      expect(
        LogRedactor.redact('no account for official.one+x@example.co.bd here'),
        'no account for *** here',
      );
    });
  });

  group('TC-SEC-049 edge: what stays readable', () {
    for (final line in [
      'GET checks → 400 (request_id 6f1c-ab)',
      'request 12345678-9abc-4def-8123-456789abcdef',
      'request 123456abcdef0987',
      'check MA-2026-000123 shown',
      'GET lookups/sessions/{id} → 429',
      'at 2026-12-01 12:34:56.789, port 54321',
    ]) {
      test(line, () => expect(LogRedactor.redact(line), line));
    }
  });

  group('TC-SEC-049 worst: several secrets in one line', () {
    test('each goes, the reference and the words stay', () {
      final out = LogRedactor.redact(
        'Authorization: Bearer abc.def code 123456 pass '
        'eyJa.eyJb.sig serial 1000001 for a@b.co '
        '(request_id 6f1c-ab) {"token":"t-1"}',
      );
      expect(
        out,
        'Authorization: Bearer *** code *** pass *** serial *** for *** '
        '(request_id 6f1c-ab) {"token":"***"}',
      );
    });
  });
}
