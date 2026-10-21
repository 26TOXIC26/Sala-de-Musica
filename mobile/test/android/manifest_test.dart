import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The Android manifests are plain text files. These tests check the two rules
// of mini phase 0.10: plain http:// is allowed in the debug build only, and the
// real app can use the internet. Mini phase 1.9 adds one more: the saved login
// is not copied to Google Drive.

/// The manifest of one build type: `main`, `debug` or `profile`.
/// (`flutter test` runs inside `mobile/`, so the folder `android/` is right here.)
String _manifest(String buildType) {
  return File('android/app/src/$buildType/AndroidManifest.xml')
      .readAsStringSync();
}

void main() {
  test('plain http:// is allowed in the debug build', () {
    expect(_manifest('debug'), contains('android:usesCleartextTraffic="true"'));
  });

  test('plain http:// is not allowed in the real app, nor in profile', () {
    for (final buildType in ['main', 'profile']) {
      expect(
        _manifest(buildType),
        isNot(contains('usesCleartextTraffic')),
        reason: buildType,
      );
    }
  });

  test('the real app can use the internet', () {
    // The debug and profile manifests have it from Flutter. `main` is the one
    // that the release app uses.
    expect(_manifest('main'), contains('android.permission.INTERNET'));
  });

  test('Android does not save the login on Google Drive', () {
    // The login is locked with a key that stays on the phone. A copy on Drive
    // could not be opened on a new phone, and the storage would fail.
    expect(_manifest('main'), contains('android:allowBackup="false"'));
  });
}
