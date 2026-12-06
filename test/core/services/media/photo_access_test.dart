import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ziska_verify/core/services/media/image_picker_photo_service.dart';
import 'package:ziska_verify/core/services/media/photo_service.dart';

import '../../../fakes/fake_logger_service.dart';

/// TC-REP-081 (docs/test-cases/07-reports.md; spec gap 11): the camera or
/// the gallery refused by the phone is told apart from a photo that cannot
/// be read, and nothing the picker throws goes uncaught.
void main() {
  ImagePickerPhotoService service(PlatformException error) =>
      ImagePickerPhotoService(
        logger: FakeLoggerService(),
        picker: _Picker(error),
      );

  Future<PhotoProblem?> problem(
    PlatformException error,
    PhotoSource source,
  ) async {
    try {
      await service(error).pick(source);
      return null;
    } on PhotoException catch (e) {
      return e.problem;
    }
  }

  group('TC-REP-081 a refused camera or gallery', () {
    test('the camera refused', () async {
      expect(
        await problem(
          PlatformException(code: 'camera_access_denied'),
          PhotoSource.camera,
        ),
        PhotoProblem.cameraDenied,
      );
    });

    test('the photos refused', () async {
      expect(
        await problem(
          PlatformException(code: 'photo_access_denied'),
          PhotoSource.gallery,
        ),
        PhotoProblem.galleryDenied,
      );
    });

    test('any other plugin error: the photo could not be read', () async {
      for (final error in [
        PlatformException(code: 'no_available_camera'),
        PlatformException(code: 'invalid_image'),
        PlatformException(code: 'already_active'),
      ]) {
        for (final source in PhotoSource.values) {
          expect(
            await problem(error, source),
            PhotoProblem.unreadable,
            reason: '${error.code} $source',
          );
        }
      }
    });
  });
}

class _Picker extends Fake implements ImagePicker {
  _Picker(this.error);

  final PlatformException error;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async => throw error;
}
