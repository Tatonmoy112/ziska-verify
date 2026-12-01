import 'package:ziska_verify/core/services/storage/preferences_service.dart';

/// The phone's preferences, in memory; pass the same one to a second
/// `startApp` to restart with the choices kept.
class FakePreferencesService implements PreferencesService {
  FakePreferencesService({this.language, this.installed = false});

  String? language;

  /// Whether this install has started before (production audit P-65).
  bool installed;

  /// Set to make reads and saves fail.
  Exception? failure;

  @override
  Future<String?> languageCode() async {
    if (failure != null) throw failure!;
    return language;
  }

  @override
  Future<void> setLanguageCode(String code) async {
    if (failure != null) throw failure!;
    language = code;
  }

  @override
  Future<bool> installRecorded() async {
    if (failure != null) throw failure!;
    return installed;
  }

  @override
  Future<void> recordInstall() async {
    if (failure != null) throw failure!;
    installed = true;
  }
}
