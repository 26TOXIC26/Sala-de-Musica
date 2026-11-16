import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Bonus VI.1: the app runs on any screen. On every platform nothing may lock it to
// one shape: the web page fills any window (and an installed page turns), an Android
// tablet or a foldable resizes it, an iPad runs it in any orientation and in Split
// View. These are plain text files, so the test only reads them.
// (`flutter test` runs inside `mobile/`, so the folders are right here.)

String _read(String path) => File(path).readAsStringSync();

void main() {
  group('web', () {
    test('the installed page is not locked to portrait, and it has the dark '
        'colors of the app (not the blue of Flutter)', () {
      final manifest =
          jsonDecode(_read('web/manifest.json')) as Map<String, Object?>;

      expect(manifest.containsKey('orientation'), isFalse);
      expect(manifest['background_color'], '#0D0E11');
      expect(manifest['theme_color'], '#0D0E11');
      expect(manifest['description'], isNot(contains('phone app')));
    });

    test('the page fills the screen, under the notch too (so the app knows '
        'its size), on the dark color while it loads', () {
      final html = _read('web/index.html');

      expect(
        html,
        contains(
          '<meta name="viewport" content="width=device-width, '
          'initial-scale=1, viewport-fit=cover">',
        ),
      );
      expect(html, contains('<meta name="theme-color" content="#0D0E11">'));
      expect(html, contains('background: #0D0E11'));
    });
  });

  group('Android', () {
    test('no orientation lock and the window can be resized (tablets, split '
        'screen, foldables), and a change of size keeps the app running', () {
      final manifest = _read('android/app/src/main/AndroidManifest.xml');

      expect(manifest, isNot(contains('android:screenOrientation')));
      expect(manifest, isNot(contains('android:resizeableActivity="false"')));
      for (final change in [
        'orientation',
        'screenSize',
        'smallestScreenSize',
        'screenLayout',
      ]) {
        expect(
          RegExp('android:configChanges="[^"]*\\b$change\\b')
              .hasMatch(manifest),
          isTrue,
          reason: change,
        );
      }
    });
  });

  group('iOS', () {
    test('an iPad runs it in the 4 orientations and in Split View; an iPhone '
        'also sideways', () {
      final plist = _read('ios/Runner/Info.plist');

      expect(plist, isNot(contains('UIRequiresFullScreen')));
      final ipad = RegExp(
        r'UISupportedInterfaceOrientations~ipad</key>\s*<array>([\s\S]*?)</array>',
      ).firstMatch(plist)!.group(1)!;
      for (final orientation in [
        'Portrait',
        'PortraitUpsideDown',
        'LandscapeLeft',
        'LandscapeRight',
      ]) {
        expect(ipad, contains('UIInterfaceOrientation$orientation<'));
      }
      final iphone = RegExp(
        r'UISupportedInterfaceOrientations</key>\s*<array>([\s\S]*?)</array>',
      ).firstMatch(plist)!.group(1)!;
      expect(iphone, contains('UIInterfaceOrientationLandscapeLeft'));
      expect(iphone, contains('UIInterfaceOrientationLandscapeRight'));
    });

    test('plain http to the local network is allowed, and only that (the '
        'Simulator reaches http://localhost:8000, a real iPhone the computer on '
        'the Wi-Fi)', () {
      final plist = _read('ios/Runner/Info.plist');

      expect(
        plist,
        matches(
          RegExp(
            r'NSAppTransportSecurity</key>\s*<dict>\s*'
            r'<key>NSAllowsLocalNetworking</key>\s*<true/>\s*</dict>',
          ),
        ),
      );
      // Never every address (that would open the app to any plain http).
      expect(plist, isNot(contains('NSAllowsArbitraryLoads')));
    });

    test('the app is built for the iPhone and the iPad', () {
      final project = _read('ios/Runner.xcodeproj/project.pbxproj');

      expect(project, contains('TARGETED_DEVICE_FAMILY = "1,2";'));
    });
  });
}
