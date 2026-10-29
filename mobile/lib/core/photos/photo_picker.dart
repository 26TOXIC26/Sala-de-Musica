import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Where a photo comes from.
enum PhotoSource {
  /// The gallery of the phone. In Chrome: the file chooser of the computer.
  gallery,

  /// The camera of the phone.
  camera,
}

/// A photo that the user chose. It is kept in memory (in Chrome there is no file on
/// a disk to point to), so the page can show it at once and send it later.
class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.fileName});

  /// The content of the file.
  final Uint8List bytes;

  /// The name of the file (it can be empty on some phones).
  final String fileName;
}

/// The gallery or the camera could not be opened (for example the user said *no* to the
/// camera). [message] is a sentence for the user.
class PhotoPickerException implements Exception {
  const PhotoPickerException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Opens the gallery or the camera and gives the photo that the user chose.
///
/// The real one is [DevicePhotoPicker]; a test gives a fake (no gallery, no camera in a
/// test).
abstract class PhotoPicker {
  /// Gives the photo, or `null` when the user closed the gallery or the camera without
  /// choosing. Throws a [PhotoPickerException] when it could not be opened (or read).
  Future<PickedPhoto?> pick(PhotoSource source);
}

/// The most pixels of the long side of a photo that is sent. The backend draws a photo as a
/// square of 512; a photo of a phone has 4000 pixels and 3 MB, so it is cut down here first
/// and less is sent.
const int photoMaxSide = 1024;

/// The quality of the JPEG that is sent (0 to 100).
const int photoQuality = 85;

/// The real picker, made with the package `image_picker`.
class DevicePhotoPicker implements PhotoPicker {
  DevicePhotoPicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedPhoto?> pick(PhotoSource source) async {
    try {
      final file = await _picker.pickImage(
        source: switch (source) {
          PhotoSource.gallery => ImageSource.gallery,
          PhotoSource.camera => ImageSource.camera,
        },
        maxWidth: photoMaxSide.toDouble(),
        maxHeight: photoMaxSide.toDouble(),
        imageQuality: photoQuality,
      );
      if (file == null) return null;
      return PickedPhoto(bytes: await file.readAsBytes(), fileName: file.name);
    } catch (_) {
      // `PlatformException` is the answer of a phone that says *no* (the user refused the
      // camera). A browser throws other kinds (a file that cannot be read as a picture).
      // For the user it is the same: the sentence below.
      throw PhotoPickerException(switch (source) {
        PhotoSource.gallery => 'The gallery could not be opened.',
        PhotoSource.camera => 'The camera could not be opened.',
      });
    }
  }
}

/// The picker that a page uses. A test replaces it with a fake.
final photoPickerProvider = Provider<PhotoPicker>((ref) => DevicePhotoPicker());
