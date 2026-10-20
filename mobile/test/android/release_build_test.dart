import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// A release build of Android runs R8, a tool that shrinks and renames the
// Java/Kotlin code. R8 breaks the plugins that Dart calls through JNI (for
// example shared_preferences_android 2.5): the app then stops on the splash
// screen with `NoSuchMethodError`. A debug build does not use R8, and our other
// tests do not either, so nothing else would notice. This test keeps R8 off.
//
// If you want R8 back one day (a smaller app), add keep rules for every JNI
// plugin first, and test the release app in the emulator.

void main() {
  test('R8 is off in the release build of Android', () {
    // `flutter test` runs inside `mobile/`, so the folder `android/` is right here.
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();

    // The text between `release {` and the first `}` after it.
    final match = RegExp(r'release\s*\{([^}]*)\}').firstMatch(gradle);
    expect(match, isNotNull, reason: 'the release block was not found');
    final release = match!.group(1)!;

    expect(release, contains('isMinifyEnabled = false'));
    expect(release, contains('isShrinkResources = false'));
  });
}
