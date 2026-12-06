import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/app/config/app_config.dart';

/// TC-SEC-053 (docs/test-cases/11-security.md): the office's email and
/// phone, shown on Request Access, are checked at start like the server
/// address and the client name: a placeholder left in a build stops the
/// app at once, never reaches a screen. Empty stays allowed: Request
/// Access then offers no contact (docs/run.md, "The live build").
void main() {
  Map<String, Object?> read(String flavor) =>
      jsonDecode(File('config/$flavor.json').readAsStringSync())
          as Map<String, Object?>;

  AppConfig build({
    required String officeEmail,
    required String officePhone,
    String flavor = 'live',
  }) => AppConfig.fromValues(
    flavorName: flavor,
    baseUrl: 'https://api.example.test',
    clientSlug: 'ziska',
    officeEmail: officeEmail,
    officePhone: officePhone,
  );

  Matcher refusedNaming(String key) => throwsA(
    isA<StateError>().having(
      (e) => e.message,
      'message',
      allOf(contains(key), contains('placeholder')),
    ),
  );

  group('TC-SEC-053 normal: the test builds keep their contacts', () {
    for (final flavor in ['mock', 'staging']) {
      test(flavor, () {
        final c = read(flavor);
        final config = build(
          flavor: flavor,
          officeEmail: '${c['OFFICE_EMAIL']}',
          officePhone: '${c['OFFICE_PHONE']}',
        );
        expect(config.officeEmail, c['OFFICE_EMAIL']);
        expect(config.officePhone, c['OFFICE_PHONE']);
      });
    }
  });

  group('TC-SEC-053 edge: empty is allowed, spaces are trimmed', () {
    test('empty or only spaces: no contact', () {
      for (final blank in ['', '   ']) {
        final config = build(officeEmail: blank, officePhone: blank);
        expect(config.officeEmail, isEmpty);
        expect(config.officePhone, isEmpty);
      }
    });

    test('spaces around a value are removed', () {
      final config = build(
        officeEmail: ' office@ziskapharma.example ',
        officePhone: ' +8801700000000 ',
      );
      expect(config.officeEmail, 'office@ziskapharma.example');
      expect(config.officePhone, '+8801700000000');
    });
  });

  group('TC-SEC-053 worst: a placeholder stops the app at start', () {
    test("live.json's contacts, with a real server put in", () {
      final live = read('live');
      expect(
        () => build(
          officeEmail: '${live['OFFICE_EMAIL']}',
          officePhone: '+8801700000000',
        ),
        refusedNaming('OFFICE_EMAIL'),
      );
      expect(
        () => build(
          officeEmail: 'office@ziskapharma.example',
          officePhone: '${live['OFFICE_PHONE']}',
        ),
        refusedNaming('OFFICE_PHONE'),
      );
    });

    test('a placeholder anywhere in either value', () {
      for (final value in [
        'replace-with-office-email',
        ' replace-with-office-email ',
        'office-replace-with@example.com',
      ]) {
        expect(
          () => build(officeEmail: value, officePhone: ''),
          refusedNaming('OFFICE_EMAIL'),
          reason: value,
        );
        expect(
          () => build(officeEmail: '', officePhone: value),
          refusedNaming('OFFICE_PHONE'),
          reason: value,
        );
      }
    });
  });
}
