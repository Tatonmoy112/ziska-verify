/// The phone's own settings, kept outside the login: they stay after a
/// logout (final.md §12). Nothing secret is kept here.
abstract interface class PreferencesService {
  /// The chosen app language (`en` or `bn`); `null` before any choice.
  Future<String?> languageCode();

  Future<void> setLanguageCode(String code);

  /// Whether this install has started before. Preferences go with the
  /// app; the iOS Keychain does not, so a start without this is a new
  /// install whose stored passes belong to a removed one (production
  /// audit P-65).
  Future<bool> installRecorded();

  Future<void> recordInstall();
}
