import 'package:shared_preferences/shared_preferences.dart';
import 'package:ziska_verify/core/services/storage/preferences_service.dart';

/// [PreferencesService] on `shared_preferences`.
class SharedPreferencesService implements PreferencesService {
  SharedPreferencesService([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  static const _language = 'language';
  static const _installed = 'installed';

  @override
  Future<String?> languageCode() => _preferences.getString(_language);

  @override
  Future<void> setLanguageCode(String code) =>
      _preferences.setString(_language, code);

  @override
  Future<bool> installRecorded() async =>
      await _preferences.getBool(_installed) ?? false;

  @override
  Future<void> recordInstall() => _preferences.setBool(_installed, true);
}
