import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

enum PhotoSource { gallery, camera }

class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.fileName});

  final Uint8List bytes;

  final String fileName;
}

class PhotoPickerException implements Exception {
  const PhotoPickerException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class PhotoPicker {
  Future<PickedPhoto?> pick(PhotoSource source);
}

const int photoMaxSide = 1024;

const int photoQuality = 85;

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
      throw PhotoPickerException(switch (source) {
        PhotoSource.gallery => 'The gallery could not be opened.',
        PhotoSource.camera => 'The camera could not be opened.',
      });
    }
  }
}

final photoPickerProvider = Provider<PhotoPicker>((ref) => DevicePhotoPicker());
