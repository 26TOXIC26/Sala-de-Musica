import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

// The icon of the app, its start screens and the icons of the web page all come from one
// picture, `assets/icons/logo.png`, through `tool/make_app_icons.swift`. These are plain files,
// so the test only reads them: it catches a file that was not made again, a wrong size (a
// store refuses it), and an iOS icon with a transparent part (the App Store refuses that too).
// (`flutter test` runs inside `mobile/`, so the folders are right here.)

String _read(String path) => File(path).readAsStringSync();

/// What the first bytes of a PNG file say: its width, its height, and its color type
/// (2 = red, green, blue; 6 = the same with a transparent part).
({int width, int height, int colorType}) _png(String path) {
  final file = File(path);
  expect(file.existsSync(), isTrue, reason: '$path is missing');
  final bytes = file.readAsBytesSync();
  final header = ByteData.sublistView(bytes, 0, 26);
  return (
    width: header.getUint32(16),
    height: header.getUint32(20),
    colorType: header.getUint8(25),
  );
}

void _expectSquare(String path, int side, {bool? transparent}) {
  final png = _png(path);
  expect(png.width, side, reason: path);
  expect(png.height, side, reason: path);
  if (transparent != null) {
    expect(png.colorType == 6, transparent, reason: '$path color type');
  }
}

void main() {
  test('the logo is a square picture', () {
    final png = _png('assets/icons/logo.png');
    expect(png.width, png.height);
  });

  group('web', () {
    test('the manifest names icons that exist, with the sizes it says', () {
      final manifest =
          jsonDecode(_read('web/manifest.json')) as Map<String, Object?>;

      for (final icon in manifest['icons']! as List) {
        final entry = icon as Map<String, Object?>;
        final side = int.parse((entry['sizes']! as String).split('x').first);
        _expectSquare('web/${entry['src']}', side);
      }
    });

    test('the page has its icons: the tab icon, and the icon of an installed '
        'page', () {
      _expectSquare('web/favicon.png', 64);
      for (final side in [192, 512]) {
        _expectSquare('web/icons/Icon-$side.png', side);
        _expectSquare('web/icons/Icon-maskable-$side.png', side);
      }
      final html = _read('web/index.html');
      expect(html, contains('href="favicon.png"'));
      expect(html, contains('href="icons/Icon-192.png"'));
    });
  });

  group('iOS', () {
    test('every size of the app icon is there, as big as its name says, and '
        'with no transparent part', () {
      const folder = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
      final contents =
          jsonDecode(_read('$folder/Contents.json')) as Map<String, Object?>;

      final images = contents['images']! as List;
      expect(images, isNotEmpty);
      for (final image in images) {
        final entry = image as Map<String, Object?>;
        final points = double.parse(
          (entry['size']! as String).split('x').first,
        );
        final scale = int.parse(
          (entry['scale']! as String).replaceAll('x', ''),
        );
        _expectSquare(
          '$folder/${entry['filename']}',
          (points * scale).round(),
          transparent: false,
        );
      }
    });

    test('the start screen shows the logo (200 points) on the dark color of '
        'the logo', () {
      const folder = 'ios/Runner/Assets.xcassets/LaunchImage.imageset';
      for (final entry in {'': 1, '@2x': 2, '@3x': 3}.entries) {
        _expectSquare(
          '$folder/LaunchImage${entry.key}.png',
          200 * entry.value,
          transparent: false,
        );
      }
      final storyboard = _read('ios/Runner/Base.lproj/LaunchScreen.storyboard');
      expect(
        storyboard,
        contains('<image name="LaunchImage" width="200" height="200"/>'),
      );
      // #090A0F: red 9, green 10, blue 15 of 255.
      expect(
        storyboard,
        matches(
          RegExp(
            r'backgroundColor" red="0\.0352\d*" green="0\.0392\d*" blue="0\.0588\d*"',
          ),
        ),
      );
    });
  });

  group('Android', () {
    const res = 'android/app/src/main/res';
    const densities = {
      'mdpi': 1.0,
      'hdpi': 1.5,
      'xhdpi': 2.0,
      'xxhdpi': 3.0,
      'xxxhdpi': 4.0,
    };

    test('the icon, its front layer and the start screen logo exist for every '
        'density', () {
      for (final density in densities.entries) {
        final name = density.key;
        final scale = density.value;
        _expectSquare(
          '$res/mipmap-$name/ic_launcher.png',
          (48 * scale).round(),
        );
        // The icon of Android 8 and later is 108 dp, and its front layer has a
        // transparent part around the logo.
        _expectSquare(
          '$res/mipmap-$name/ic_launcher_foreground.png',
          (108 * scale).round(),
          transparent: true,
        );
        _expectSquare(
          '$res/drawable-$name/launch_logo.png',
          (200 * scale).round(),
        );
      }
    });

    test('the round / square icon has a back color and the front layer, and '
        'the manifest uses it', () {
      final icon = _read('$res/mipmap-anydpi-v26/ic_launcher.xml');
      expect(icon, contains('<adaptive-icon'));
      expect(icon, contains('@color/ic_launcher_background'));
      expect(icon, contains('@mipmap/ic_launcher_foreground'));
      expect(
        _read('android/app/src/main/AndroidManifest.xml'),
        contains('android:icon="@mipmap/ic_launcher"'),
      );
    });

    test(
      'the start screen is the dark color of the logo, with the logo (before '
      'Android 12, which draws the icon of the app on that color)',
      () {
        final colors = _read('$res/values/colors.xml');
        expect(colors, contains('name="ic_launcher_background">#090A0F<'));
        expect(colors, contains('name="launch_background">#090A0F<'));

        for (final folder in ['drawable', 'drawable-v21']) {
          final background = _read('$res/$folder/launch_background.xml');
          expect(background, contains('@color/launch_background'));
          expect(background, contains('@drawable/launch_logo'));
        }
        // Android 12 and later: the color only (the system draws the icon).
        expect(
          _read('$res/drawable-v31/launch_background.xml'),
          isNot(contains('launch_logo')),
        );
        for (final folder in ['values-v31', 'values-night-v31']) {
          expect(
            _read('$res/$folder/styles.xml'),
            contains('android:windowSplashScreenBackground'),
          );
        }
      },
    );
  });
}
