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

  test('the real app can read the position (mini phase 4.3), asked at the moment of use', () {
    // Coarse is the approximate position, fine is the exact one (GPS). The user is
    // asked by the system when a screen needs the position, not at the start.
    final manifest = _manifest('main');
    expect(manifest, contains('android.permission.ACCESS_COARSE_LOCATION'));
    expect(manifest, contains('android.permission.ACCESS_FINE_LOCATION'));
    // No background location: the app only needs the position while it is open.
    expect(manifest, isNot(contains('ACCESS_BACKGROUND_LOCATION')));
  });

  test(
    'iOS has the sentence that the system shows when it asks for the position',
    () {
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(plist, contains('<key>NSLocationWhenInUseUsageDescription</key>'));
      // The sentence is not empty.
      final sentence = RegExp(
        r'NSLocationWhenInUseUsageDescription</key>\s*<string>([^<]+)</string>',
      ).firstMatch(plist);
      expect(sentence, isNotNull);
      expect(sentence!.group(1)!.trim().length, greaterThan(20));
      // Only while the app is used.
      expect(plist, isNot(contains('NSLocationAlwaysUsageDescription')));
    },
  );

  test('Android does not save the login on Google Drive', () {
    // The login is locked with a key that stays on the phone. A copy on Drive
    // could not be opened on a new phone, and the storage would fail.
    expect(_manifest('main'), contains('android:allowBackup="false"'));
  });
}
