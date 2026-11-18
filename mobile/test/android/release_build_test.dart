import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('R8 is off in the release build of Android', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();

    final match = RegExp(r'release\s*\{([^}]*)\}').firstMatch(gradle);
    expect(match, isNotNull, reason: 'the release block was not found');
    final release = match!.group(1)!;

    expect(release, contains('isMinifyEnabled = false'));
    expect(release, contains('isShrinkResources = false'));
  });
}
