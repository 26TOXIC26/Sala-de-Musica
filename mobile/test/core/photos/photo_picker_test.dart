import 'dart:io';

import 'package:app/core/photos/photo_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

// The real picker (mini phase 8.2): the gallery and the camera of the phone, through the package
// `image_picker`. A test puts a fake platform under the package, so no gallery opens.

/// A gallery that gives a chosen file (or nothing, or an error) and remembers what it was asked.
class _FakeGallery extends ImagePickerPlatform {
  XFile? answer;
  Object? error;
  final List<ImageSource> sources = [];
  final List<ImagePickerOptions> options = [];

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    sources.add(source);
    this.options.add(options);
    if (error != null) throw error!;
    return answer;
  }
}

void main() {
  late _FakeGallery gallery;

  setUp(() {
    gallery = _FakeGallery();
    ImagePickerPlatform.instance = gallery;
  });

  test('the photo comes back with its bytes and its name', () async {
    final folder = Directory.systemTemp.createTempSync('photo_picker_test');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/me.jpg')
      ..writeAsBytesSync(Uint8List.fromList([1, 2, 3]));
    gallery.answer = XFile(file.path);

    final photo = await DevicePhotoPicker().pick(PhotoSource.gallery);

    expect(photo!.bytes, [1, 2, 3]);
    expect(photo.fileName, 'me.jpg');
  });

  test('a photo that has no name on the phone has an empty name', () async {
    gallery.answer = XFile.fromData(Uint8List.fromList([9]));

    final photo = await DevicePhotoPicker().pick(PhotoSource.gallery);

    expect(photo!.bytes, [9]);
    expect(photo.fileName, isEmpty);
  });

  test('the gallery asks the gallery and the camera asks the camera', () async {
    await DevicePhotoPicker().pick(PhotoSource.gallery);
    await DevicePhotoPicker().pick(PhotoSource.camera);

    expect(gallery.sources, [ImageSource.gallery, ImageSource.camera]);
  });

  test('a big photo is cut down to 1024 pixels at 85 percent', () async {
    await DevicePhotoPicker().pick(PhotoSource.gallery);

    final options = gallery.options.single;
    expect(options.maxWidth, photoMaxSide.toDouble());
    expect(options.maxHeight, photoMaxSide.toDouble());
    expect(options.imageQuality, photoQuality);
    expect((photoMaxSide, photoQuality), (1024, 85));
  });

  test('a user who closes the gallery gives nothing', () async {
    gallery.answer = null;

    expect(await DevicePhotoPicker().pick(PhotoSource.gallery), isNull);
  });

  test('a gallery that cannot open says it in a sentence', () async {
    gallery.error = PlatformException(code: 'photo_access_denied');

    await expectLater(
      DevicePhotoPicker().pick(PhotoSource.gallery),
      throwsA(
        isA<PhotoPickerException>().having(
          (e) => e.message,
          'message',
          'The gallery could not be opened.',
        ),
      ),
    );
  });

  test(
    'a browser that cannot read the file as a picture says the same',
    () async {
      // A browser throws a plain Exception (not a PlatformException) for a file that is not
      // a picture.
      gallery.error = Exception('The file could not be loaded as an image.');

      await expectLater(
        DevicePhotoPicker().pick(PhotoSource.gallery),
        throwsA(
          isA<PhotoPickerException>().having(
            (e) => e.message,
            'message',
            'The gallery could not be opened.',
          ),
        ),
      );
    },
  );

  test('a camera that cannot open says it in a sentence', () async {
    gallery.error = PlatformException(code: 'camera_access_denied');

    await expectLater(
      DevicePhotoPicker().pick(PhotoSource.camera),
      throwsA(
        isA<PhotoPickerException>().having(
          (e) => e.message,
          'message',
          'The camera could not be opened.',
        ),
      ),
    );
  });
}
