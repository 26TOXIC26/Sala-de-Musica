import 'dart:typed_data';

import 'package:app/core/photos/photo_picker.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

class FakePhotoPicker implements PhotoPicker {
  PickedPhoto? next;

  Object? error;

  Future<void>? wait;

  final List<PhotoSource> sources = [];

  @override
  Future<PickedPhoto?> pick(PhotoSource source) async {
    sources.add(source);
    if (wait != null) await wait;
    if (error != null) throw error!;
    return next;
  }

  Override get inTheApp => photoPickerProvider.overrideWithValue(this);

  static PickedPhoto photo(String name) =>
      PickedPhoto(bytes: Uint8List.fromList([7, 8, 9]), fileName: name);
}
