import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The name that a person sees is "Music Room": under the icon on a phone, in
// the browser tab, when the page is installed. `flutter create` writes the
// project name (`app`), so we changed it, and this test keeps it.
//
// These are plain text files, so the test only reads them.
// (`flutter test` runs inside `mobile/`, so the folders are right here.)

String _read(String path) => File(path).readAsStringSync();

void main() {
  test('Android: the name under the icon', () {
    expect(
      _read('android/app/src/main/AndroidManifest.xml'),
      contains('android:label="Sala de Musica"'),
    );
  });

  test('iOS: the name under the icon', () {
    final plist = _read('ios/Runner/Info.plist');

    expect(
      plist,
      matches(RegExp(r'CFBundleDisplayName</key>\s*<string>Sala de Musica<')),
    );
    expect(
      plist,
      matches(RegExp(r'CFBundleName</key>\s*<string>Sala de Musica<')),
    );
  });

  test('web: the browser tab and the installed page', () {
    expect(_read('web/index.html'), contains('<title>Sala de Musica</title>'));
    expect(_read('web/manifest.json'), contains('"name": "Sala de Musica"'));
  });
}
