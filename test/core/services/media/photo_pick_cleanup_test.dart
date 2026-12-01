import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ziska_verify/core/services/media/image_picker_photo_service.dart';
import 'package:ziska_verify/core/services/media/photo_service.dart';

import '../../../fakes/fake_logger_service.dart';

/// TC-SEC-043 (docs/test-cases/11-security.md): the file `image_picker`
/// leaves in the app's cache (the original photo, with its location) is
/// deleted once read, whatever happens next (production audit P-64).
void main() {
  late Directory temp;
  late File picked;
  late FakeLoggerService logger;

  final prepared = Uint8List.fromList([1, 2, 3]);
  Future<Uint8List> prepare(Uint8List _) async => prepared;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('photo_pick_');
    picked = File('${temp.path}/image_picker_123.jpg')
      ..writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xE1]);
    logger = FakeLoggerService();
  });

  tearDown(() async {
    if (temp.existsSync()) await temp.delete(recursive: true);
  });

  group('TC-SEC-043 normal: a picked photo leaves no file behind', () {
    test('the prepared photo comes back and the file is gone', () async {
      final service = ImagePickerPhotoService(
        logger: logger,
        picker: _Picker(XFile(picked.path)),
        preparer: prepare,
      );

      final photo = await service.pick(PhotoSource.gallery);

      expect(photo?.bytes, prepared);
      expect(picked.existsSync(), isFalse);
      expect(logger.lines, isEmpty);
    });
  });

  group('TC-SEC-043 edge: cancelled, or refused while being prepared', () {
    test('a cancelled pick deletes nothing', () async {
      final deleted = <String>[];
      final service = ImagePickerPhotoService(
        logger: logger,
        picker: _Picker(null),
        preparer: prepare,
        delete: (path) async => deleted.add(path),
      );

      expect(await service.pick(PhotoSource.camera), isNull);
      expect(deleted, isEmpty);
    });

    test('a photo too large is still deleted, and the error passes on', () {
      final service = ImagePickerPhotoService(
        logger: logger,
        picker: _Picker(XFile(picked.path)),
        preparer: (_) async =>
            throw const PhotoException(PhotoProblem.tooLarge),
      );

      return expectLater(
        service.pick(PhotoSource.camera),
        throwsA(
          isA<PhotoException>().having(
            (e) => e.problem,
            'problem',
            PhotoProblem.tooLarge,
          ),
        ),
      ).then((_) => expect(picked.existsSync(), isFalse));
    });
  });

  group('TC-SEC-043 worst: the file cannot be deleted', () {
    test(
      'the photo still comes back; the type is logged, not the path',
      () async {
        final service = ImagePickerPhotoService(
          logger: logger,
          picker: _Picker(XFile(picked.path)),
          preparer: prepare,
          delete: (path) async => throw FileSystemException('locked', path),
        );

        final photo = await service.pick(PhotoSource.gallery);

        expect(photo?.bytes, prepared);
        expect(logger.lines, hasLength(1));
        expect(logger.lines.single, contains('FileSystemException'));
        expect(logger.lines.single, isNot(contains(picked.path)));
        expect(logger.lines.single, isNot(contains('image_picker_123')));
      },
    );
  });
}

/// Hands out [file] (`null`: the official cancelled) with no plugin.
class _Picker extends Fake implements ImagePicker {
  _Picker(this.file);

  final XFile? file;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async => file;
}
