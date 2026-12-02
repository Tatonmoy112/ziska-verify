import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

/// Times are shown in the phone's own time zone, with their date (the
/// backend's notice of 2026-11-25, app API guide §4.2; final.md §16, N10).
/// Every time the app shows goes through here.
abstract final class DisplayTime {
  /// The zone times are shown in: `null`, the phone's own, in every build.
  /// The tests fix one (Dhaka), so a shown time is the same on every
  /// machine (`test/flutter_test_config.dart`).
  static tz.Location? fixedZone;

  /// [instant] on the phone's clock: its date and time where the phone is.
  static DateTime inZone(DateTime instant) => switch (fixedZone) {
    null => instant.toLocal(),
    final zone => tz.TZDateTime.from(instant, zone),
  };

  /// 00:00 on [day]'s date where the phone is, as a UTC instant.
  static DateTime startOfDay(DateTime day) => switch (fixedZone) {
    null => DateTime(day.year, day.month, day.day),
    final zone => tz.TZDateTime(zone, day.year, day.month, day.day),
  }.toUtc();

  /// For example "12 Oct 2026, 3:14 PM".
  static String dateTime(DateTime instant, String locale) =>
      DateFormat.yMMMd(locale).add_jm().format(inZone(instant));

  /// "Today · 4:02 PM", "Yesterday · 9:08 AM", or "Oct 12, 2026 · 3:14 PM":
  /// the day counted where the phone is, against [now].
  static String dayAndTime(
    DateTime instant,
    String locale, {
    required DateTime now,
    required String today,
    required String yesterday,
  }) {
    final at = inZone(instant);
    final here = inZone(now);
    final day = DateTime.utc(at.year, at.month, at.day);
    final todayDay = DateTime.utc(here.year, here.month, here.day);
    final days = todayDay.difference(day).inDays;
    final dayText = switch (days) {
      0 => today,
      1 => yesterday,
      _ => DateFormat.yMMMd(locale).format(at),
    };
    return '$dayText · ${DateFormat.jm(locale).format(at)}';
  }

  /// "20261202-141530": [instant] where the phone is, for a file's name (a
  /// saved screenshot, N18); the same in every language.
  static String fileStamp(DateTime instant) =>
      DateFormat('yyyyMMdd-HHmmss', 'en').format(inZone(instant));

  /// A `YYYY-MM-DD` date from the API (no time, no zone).
  static String date(DateTime date, String locale) =>
      DateFormat.yMMMd(locale).format(date);
}
