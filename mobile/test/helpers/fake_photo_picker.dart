import 'dart:typed_data';

import 'package:app/core/photos/photo_picker.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// A gallery and a camera that open nothing. A test says what the user "chooses".
///
/// ```dart
/// final picker = FakePhotoPicker()..next = FakePhotoPicker.photo('me.jpg');
/// await pumpApp(tester, overrides: [picker.inTheApp]);
/// ```
class FakePhotoPicker implements PhotoPicker {
  /// The photo that the next [pick] gives. `null`: the user closes the gallery.
  PickedPhoto? next;

  /// Thrown by the next [pick] (a `PhotoPickerException`: the camera cannot open).
  Object? error;

  /// A pick that waits for this before it answers (to look at the page meanwhile).
  Future<void>? wait;

  /// Where each [pick] was asked, in order.
  final List<PhotoSource> sources = [];

  @override
  Future<PickedPhoto?> pick(PhotoSource source) async {
    sources.add(source);
    if (wait != null) await wait;
    if (error != null) throw error!;
    return next;
  }

  /// Puts this picker in the app. (Not called `override`: that name would hide the
  /// annotation `@override` inside this class.)
  Override get inTheApp => photoPickerProvider.overrideWithValue(this);

  /// A photo of 3 bytes with this name. The fake backend of the tests looks at the name:
  /// `.jpg`, `.png`, `.webp` and `.gif` are pictures, any other name is not.
  static PickedPhoto photo(String name) =>
      PickedPhoto(bytes: Uint8List.fromList([7, 8, 9]), fileName: name);
}
