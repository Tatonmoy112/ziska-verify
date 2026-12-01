import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/core/services/storage/secure_storage_service.dart';

import '../fakes/fake_preferences_service.dart';
import '../fakes/fake_secure_storage_service.dart';
import 'harness.dart';

/// TC-SEC-044 (docs/test-cases/11-security.md): on iOS the Keychain keeps
/// the passes after the app is deleted; the first start of a new install
/// opens on Login, keeping the phone ID (production audit P-65).
void main() {
  const loginTitle = 'Login to Track & Trace';
  const loggedInText = 'Welcome back,';
  final iOS = TargetPlatformVariant.only(TargetPlatform.iOS);

  /// The Keychain of a removed app: its passes and the phone ID.
  FakeSecureStorageService leftBehind([FakeSecureStorageService? storage]) =>
      (storage ?? FakeSecureStorageService())
        ..values[SecureKeys.accessToken] = 'access-old'
        ..values[SecureKeys.refreshToken] = 'refresh-old'
        ..values[SecureKeys.phoneId] = 'phone-kept';

  group('TC-SEC-044 normal: a reinstall on iOS starts logged out', () {
    testWidgets('Login, the passes gone, the phone ID kept', (tester) async {
      final preferences = FakePreferencesService();
      final app = await startApp(
        tester,
        storage: leftBehind(),
        preferences: preferences,
      );

      expect(find.text(loginTitle), findsOneWidget);
      expect(app.storage.values[SecureKeys.accessToken], isNull);
      expect(app.storage.values[SecureKeys.refreshToken], isNull);
      expect(app.storage.values[SecureKeys.phoneId], 'phone-kept');
      expect(preferences.installed, isTrue);
    }, variant: iOS);
  });

  group('TC-SEC-044 edge: only the first start, only on iOS', () {
    testWidgets('a later start keeps the login', (tester) async {
      final preferences = FakePreferencesService(installed: true);
      await startApp(tester, storage: leftBehind(), preferences: preferences);

      expect(find.text(loggedInText), findsOneWidget);
    }, variant: iOS);

    testWidgets('Android keeps the stored login, as before', (tester) async {
      final preferences = FakePreferencesService();
      final app = await startApp(
        tester,
        storage: leftBehind(),
        preferences: preferences,
      );

      expect(find.text(loggedInText), findsOneWidget);
      expect(app.storage.values[SecureKeys.accessToken], 'access-old');
      expect(preferences.installed, isFalse);
    });
  });

  group('TC-SEC-044 worst: storage that fails', () {
    testWidgets('unreadable preferences wipe nothing and do not crash', (
      tester,
    ) async {
      final preferences = FakePreferencesService()
        ..failure = Exception('preferences');
      final app = await startApp(
        tester,
        storage: leftBehind(),
        preferences: preferences,
      );

      expect(find.text(loggedInText), findsOneWidget);
      expect(app.storage.values[SecureKeys.accessToken], 'access-old');
    }, variant: iOS);

    testWidgets('passes that cannot be deleted still open Login', (
      tester,
    ) async {
      final app = await startApp(
        tester,
        storage: leftBehind(_UndeletableStorage()),
        preferences: FakePreferencesService(),
      );

      expect(find.text(loginTitle), findsOneWidget);
      // Still in the Keychain, but never read back into the session.
      expect(app.storage.values[SecureKeys.accessToken], 'access-old');
    }, variant: iOS);
  });
}

/// A Keychain that refuses to delete.
class _UndeletableStorage extends FakeSecureStorageService {
  @override
  Future<void> delete(String key) => Future.error(Exception('keychain'));
}
