import 'dart:async';

import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:ziska_verify/core/utils/display_time.dart';

/// Every test file runs here first. The app shows times in the phone's own
/// time zone (the backend's notice of 2026-11-25; final.md §16, N10). The
/// tests' phone is in Dhaka, so a shown time, a "Today" and a day filter
/// are the same on every machine, whatever its own zone.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  tz_data.initializeTimeZones();
  DisplayTime.fixedZone = tz.getLocation('Asia/Dhaka');
  await testMain();
}
