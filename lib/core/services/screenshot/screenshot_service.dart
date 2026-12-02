import 'dart:typed_data';

/// How saving a screenshot ended.
enum ScreenshotSave {
  /// In the phone's gallery.
  saved,

  /// The official refused access to the photos; nothing was saved.
  noAccess,

  /// Anything else (no space, an error); nothing was saved.
  failed,
}

/// Saves a picture of a page to the phone's gallery (final.md §13.1, N18).
abstract interface class ScreenshotService {
  /// Saves [png] under [name], asking for access to the photos first when
  /// the phone needs it.
  Future<ScreenshotSave> save(Uint8List png, {required String name});
}
