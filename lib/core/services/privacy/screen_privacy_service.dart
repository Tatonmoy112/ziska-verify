/// Hides the screen from screenshots and from the recent apps' picture
/// while a password or a code is on it (production audit P-66, the user's
/// decision of 2026-12-01). Android blocks both (`FLAG_SECURE`); iOS cannot
/// block a screenshot, and covers the app-switcher picture only.
abstract interface class ScreenPrivacyService {
  /// Hides the screen until [release]. Never throws.
  Future<void> protect();

  /// Shows the screen again. Never throws.
  Future<void> release();
}
