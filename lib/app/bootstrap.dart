import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:ziska_verify/app/app.dart';
import 'package:ziska_verify/app/config/app_config.dart';
import 'package:ziska_verify/app/di/locator.dart';
import 'package:ziska_verify/app/di/register.dart';
import 'package:ziska_verify/app/error_handlers.dart';
import 'package:ziska_verify/core/services/device/phone_id_service.dart';
import 'package:ziska_verify/core/services/logging/logger_service.dart';
import 'package:ziska_verify/core/services/session/session_service.dart';
import 'package:ziska_verify/core/services/storage/preferences_service.dart';

/// Starts the app, step by step (production audit P-35): monitoring and
/// the error handlers, the registrations, the session and the language,
/// then the first screen.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = AppConfig.fromEnvironment();
  tz_data.initializeTimeZones();

  final logger = await startMonitoring(config);
  installErrorHandlers(logger);

  registerCore(config: config, logger: logger);
  registerFeatures();

  await prepareSession();
  final language = await readLanguage();

  runApp(App(locator: locator, initialLocale: language));
}

/// Makes the phone ID and restores the login before the first screen. The
/// app always starts: a phone ID that cannot be made now is made at the
/// login, and unreadable passes start at Login (final.md §6).
///
/// On iOS the Keychain keeps the passes after the app is deleted: the first
/// start of a new install ends that login instead of restoring it, keeping
/// the phone ID, so the phone stays trusted (production audit P-65).
Future<void> prepareSession() async {
  final logger = locator<LoggerService>();
  try {
    await locator<PhoneIdService>().getOrCreate();
  } on Object catch (e) {
    logger.warning('phone ID not ready: ${e.runtimeType}');
  }
  final session = locator<SessionService>();
  if (defaultTargetPlatform == TargetPlatform.iOS &&
      await _newInstall(locator<PreferencesService>(), logger)) {
    // Deletes both passes as far as the phone allows; never read back.
    return session.end();
  }
  await session.restore();
}

/// Whether this is the first start of an install, recording it. Unreadable
/// preferences say no: nothing is wiped, and the start goes on as before.
Future<bool> _newInstall(
  PreferencesService preferences,
  LoggerService logger,
) async {
  try {
    if (await preferences.installRecorded()) return false;
  } on Object catch (e) {
    logger.warning('install not readable: ${e.runtimeType}');
    return false;
  }
  try {
    await preferences.recordInstall();
  } on Object catch (e) {
    logger.warning('install not recorded: ${e.runtimeType}');
  }
  return true;
}
