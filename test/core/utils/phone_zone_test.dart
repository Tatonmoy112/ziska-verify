import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:ziska_verify/core/network/api_dates.dart';
import 'package:ziska_verify/core/utils/display_time.dart';
import 'package:ziska_verify/core/utils/local_days.dart';

/// TC-HIST-067 … -069 (docs/test-cases/06-history.md): every time is shown
/// in the phone's own time zone, and a day is the phone's day (the
/// backend's notice of 2026-11-25; final.md §16, N10). The tests' phone is
/// in Dhaka (test/flutter_test_config.dart); here it travels.
void main() {
  final dhaka = tz.getLocation('Asia/Dhaka');
  setUpAll(() => initializeDateFormatting('en'));
  tearDown(() => DisplayTime.fixedZone = dhaka);

  void phoneIn(String zone) => DisplayTime.fixedZone = tz.getLocation(zone);

  /// A time as shown, with intl's narrow space before AM/PM made plain.
  String shown(DateTime instant) =>
      DisplayTime.dateTime(instant, 'en').replaceAll(' ', ' ');

  String dayAndTime(DateTime instant, DateTime now) => DisplayTime.dayAndTime(
    instant,
    'en',
    now: now,
    today: 'Today',
    yesterday: 'Yesterday',
  ).replaceAll(' ', ' ');

  group("TC-HIST-067 normal: a time in the phone's zone", () {
    final at = DateTime.utc(2026, 11, 25, 3, 14);

    test('one check, three phones', () {
      phoneIn('Asia/Dhaka');
      expect(shown(at), 'Nov 25, 2026 9:14 AM');
      phoneIn('Europe/London');
      expect(shown(at), 'Nov 25, 2026 3:14 AM');
      phoneIn('America/New_York');
      expect(shown(at), 'Nov 24, 2026 10:14 PM');
    });

    test("Today and Yesterday are the phone's", () {
      // 06:23 UTC: 12:23 in Dhaka, 01:23 in New York on 15 Nov.
      final now = DateTime.utc(2026, 11, 15, 6, 23);
      // 04:00 UTC: 10:00 on 15 Nov in Dhaka, 23:00 on 14 Nov in New York.
      final check = DateTime.utc(2026, 11, 15, 4);
      phoneIn('Asia/Dhaka');
      expect(dayAndTime(check, now), 'Today · 10:00 AM');
      phoneIn('America/New_York');
      expect(dayAndTime(check, now), 'Yesterday · 11:00 PM');
    });
  });

  group("TC-HIST-068 edge: the phone's days over the backend's UTC days", () {
    final day = DateTime(2026, 11, 15);

    test('behind UTC (New York) and ahead of it (Tokyo)', () {
      phoneIn('America/New_York');
      // 15 Nov in New York: 05:00 UTC on the 15th to 05:00 on the 16th.
      expect(LocalDays.utcDays(from: day, to: day), (
        from: DateTime(2026, 11, 15),
        to: DateTime(2026, 11, 16),
      ));
      expect(
        LocalDays.contains(DateTime.utc(2026, 11, 16, 3), from: day, to: day),
        isTrue,
      );
      expect(
        LocalDays.contains(DateTime.utc(2026, 11, 15, 4), from: day, to: day),
        isFalse,
      );

      phoneIn('Asia/Tokyo');
      // 15 Nov in Tokyo: 15:00 UTC on the 14th to 15:00 on the 15th.
      expect(LocalDays.utcDays(from: day, to: day), (
        from: DateTime(2026, 11, 14),
        to: DateTime(2026, 11, 15),
      ));
      expect(
        LocalDays.contains(DateTime.utc(2026, 11, 14, 16), from: day, to: day),
        isTrue,
      );
    });

    test('a day with a clock change has 23 hours', () {
      phoneIn('Europe/London');
      // 29 Mar 2026: the clocks go forward at 01:00 UTC; the day ends at
      // 23:00 UTC, when 30 Mar starts in summer time.
      final change = DateTime(2026, 3, 29);
      expect(
        LocalDays.contains(
          DateTime.utc(2026, 3, 29, 22, 30),
          from: change,
          to: change,
        ),
        isTrue,
      );
      expect(
        LocalDays.contains(
          DateTime.utc(2026, 3, 29, 23, 30),
          from: change,
          to: change,
        ),
        isFalse,
      );
    });
  });

  group('TC-HIST-069 worst: the phone decides, and only DisplayTime shows', () {
    test("with no zone fixed, the phone's own is used", () {
      DisplayTime.fixedZone = null;
      final at = DateTime.utc(2026, 11, 25, 3, 14);
      expect(DisplayTime.inZone(at), at.toLocal());
      expect(
        DisplayTime.startOfDay(DateTime(2026, 11, 15)),
        DateTime(2026, 11, 15).toUtc(),
      );
    });

    test('the app never fixes a zone, nor formats a time elsewhere', () {
      final left = [
        for (final file in Directory('lib').listSync(recursive: true))
          if (file is File &&
              file.path.endsWith('.dart') &&
              !file.path.endsWith('.g.dart') &&
              !file.path.endsWith('.freezed.dart') &&
              !file.path.contains('generated') &&
              !file.path
                  .replaceAll(r'\', '/')
                  .endsWith(
                    'lib/core/utils/display_time.dart',
                  ))
            for (final pattern in [
              'DateFormat',
              'toLocal()',
              'Asia/',
              'fixedZone',
            ])
              if (file.readAsStringSync().contains(pattern))
                '${file.path}: $pattern',
      ];
      expect(left, isEmpty);
    });

    test("the dates sent stay the API's: YYYY-MM-DD", () {
      phoneIn('America/New_York');
      expect(ApiDates.dayText(DateTime(2026, 1, 2)), '2026-01-02');
    });
  });
}
