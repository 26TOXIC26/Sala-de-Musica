import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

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
    expect(_manifest('main'), contains('android.permission.INTERNET'));
  });

  test('the real app can read the position, asked at the moment of use', () {
    final manifest = _manifest('main');
    expect(manifest, contains('android.permission.ACCESS_COARSE_LOCATION'));
    expect(manifest, contains('android.permission.ACCESS_FINE_LOCATION'));
    expect(manifest, isNot(contains('ACCESS_BACKGROUND_LOCATION')));
  });

  test(
    'iOS has the sentence that the system shows when it asks for the position',
    () {
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(plist, contains('<key>NSLocationWhenInUseUsageDescription</key>'));
      final sentence = RegExp(
        r'NSLocationWhenInUseUsageDescription</key>\s*<string>([^<]+)</string>',
      ).firstMatch(plist);
      expect(sentence, isNotNull);
      expect(sentence!.group(1)!.trim().length, greaterThan(20));
      expect(plist, isNot(contains('NSLocationAlwaysUsageDescription')));
    },
  );

  test('Android does not save the login on Google Drive', () {
    expect(_manifest('main'), contains('android:allowBackup="false"'));
  });
}
