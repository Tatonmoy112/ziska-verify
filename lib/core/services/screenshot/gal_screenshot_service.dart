import 'dart:typed_data';

import 'package:gal/gal.dart';
import 'package:ziska_verify/core/services/screenshot/screenshot_service.dart';

/// [ScreenshotService] on the `gal` plugin: the photos app's own gallery,
/// no album. Android 10 and later need no permission; Android 9 and older
/// and iOS ask once.
class GalScreenshotService implements ScreenshotService {
  const GalScreenshotService();

  @override
  Future<ScreenshotSave> save(Uint8List png, {required String name}) async {
    try {
      if (!await Gal.hasPermission() && !await Gal.requestPermission()) {
        return ScreenshotSave.noAccess;
      }
      await Gal.putImageBytes(png, name: name);
      return ScreenshotSave.saved;
    } on GalException catch (e) {
      return e.type == GalExceptionType.permissionDenied
          ? ScreenshotSave.noAccess
          : ScreenshotSave.failed;
    } on Exception {
      return ScreenshotSave.failed;
    }
  }
}
