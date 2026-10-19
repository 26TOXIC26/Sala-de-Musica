import 'dart:io';

import 'package:app/core/api/client_info.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('cleanHeaderValue', () {
    test('keeps a normal text', () {
      expect(cleanHeaderValue('Pixel 8', maxLength: 100), 'Pixel 8');
      expect(
        cleanHeaderValue('Chrome on Linux x86_64', maxLength: 100),
        'Chrome on Linux x86_64',
      );
    });

    test(
      'removes accents, emoji and line breaks (a header cannot have them)',
      () {
        expect(
          cleanHeaderValue('Téléphone 🎵 de Léa', maxLength: 100),
          'Tlphone de La',
        );
        expect(
          cleanHeaderValue('Pixel\r\nX-Evil: 1', maxLength: 100),
          'PixelX-Evil: 1',
        );
      },
    );

    test('cleans the spaces', () {
      expect(cleanHeaderValue('  Pixel    8  ', maxLength: 100), 'Pixel 8');
    });

    test('an empty text becomes Unknown (like the backend does)', () {
      expect(cleanHeaderValue(null, maxLength: 50), 'Unknown');
      expect(cleanHeaderValue('', maxLength: 50), 'Unknown');
      expect(cleanHeaderValue('   ', maxLength: 50), 'Unknown');
      // Only characters that are removed: nothing is left.
      expect(cleanHeaderValue('🎵🎵', maxLength: 50), 'Unknown');
    });

    test('cuts a text that is too long', () {
      final cut = cleanHeaderValue('a' * 80, maxLength: 50);
      expect(cut.length, 50);
      // No space is left at the end after the cut.
      expect(cleanHeaderValue('${'a' * 49} bbb', maxLength: 50), 'a' * 49);
    });
  });

  group('ClientInfo.headers', () {
    test('has the 3 headers of the subject', () {
      const info = ClientInfo(
        platform: 'Android',
        deviceModel: 'Pixel 8',
        appVersion: '0.1.0',
      );

      expect(info.headers, {
        'X-Client-Platform': 'Android',
        'X-Device-Model': 'Pixel 8',
        'X-App-Version': '0.1.0',
      });
    });

    test('never goes over what the backend can save (50, 100 and 50)', () {
      // If a header is longer, the backend loses the whole log line.
      final info = ClientInfo(
        platform: 'p' * 200,
        deviceModel: 'd' * 200,
        appVersion: 'v' * 200,
      );

      expect(info.headers['X-Client-Platform']!.length, maxPlatformLength);
      expect(info.headers['X-Device-Model']!.length, maxDeviceModelLength);
      expect(info.headers['X-App-Version']!.length, maxAppVersionLength);
      expect(
        [maxPlatformLength, maxDeviceModelLength, maxAppVersionLength],
        [50, 100, 50],
      );
    });
  });

  group('platformName', () {
    test('Chrome is Web, whatever the system is', () {
      for (final platform in TargetPlatform.values) {
        expect(platformName(isWeb: true, platform: platform), 'Web');
      }
    });

    test('the phones are written like in the plan: Android and iOS', () {
      expect(
        platformName(isWeb: false, platform: TargetPlatform.android),
        'Android',
      );
      expect(platformName(isWeb: false, platform: TargetPlatform.iOS), 'iOS');
    });

    test('the computers have their own name', () {
      expect(
        platformName(isWeb: false, platform: TargetPlatform.linux),
        'Linux',
      );
      expect(
        platformName(isWeb: false, platform: TargetPlatform.macOS),
        'macOS',
      );
      expect(
        platformName(isWeb: false, platform: TargetPlatform.windows),
        'Windows',
      );
    });
  });

  group('webDeviceModel', () {
    test('writes the browser and the system', () {
      expect(
        webDeviceModel(browser: BrowserName.chrome, platform: 'Linux x86_64'),
        'Chrome on Linux x86_64',
      );
      expect(
        webDeviceModel(browser: BrowserName.firefox, platform: 'MacIntel'),
        'Firefox on MacIntel',
      );
    });

    test('has nice names for the long ones', () {
      expect(
        webDeviceModel(browser: BrowserName.samsungInternet),
        'Samsung Internet',
      );
      expect(webDeviceModel(browser: BrowserName.msie), 'Internet Explorer');
      expect(webDeviceModel(browser: BrowserName.unknown), 'Browser');
    });

    test('works without the system', () {
      expect(webDeviceModel(browser: BrowserName.safari), 'Safari');
      expect(webDeviceModel(browser: BrowserName.edge, platform: '  '), 'Edge');
    });
  });

  group('iosDeviceModel', () {
    test('uses the model name of a real iPhone', () {
      expect(
        iosDeviceModel(
          isPhysicalDevice: true,
          modelName: 'iPhone 15 Pro',
          machine: 'iPhone16,1',
        ),
        'iPhone 15 Pro',
      );
    });

    test('uses the code of the model when the name is empty', () {
      expect(
        iosDeviceModel(
          isPhysicalDevice: true,
          modelName: '',
          machine: 'iPhone16,1',
        ),
        'iPhone16,1',
      );
    });

    test('says so when it is the simulator', () {
      expect(
        iosDeviceModel(
          isPhysicalDevice: false,
          modelName: 'iPhone 15',
          machine: 'arm64',
        ),
        'iOS Simulator',
      );
    });
  });

  group('app version', () {
    test('uses the version that the platform gives', () {
      expect(appVersionOrFallback('1.2.3'), '1.2.3');
      expect(appVersionOrFallback(' 1.2.3 '), '1.2.3');
    });

    test(
      'uses the fallback when the text is empty (Chrome with flutter run)',
      () {
        expect(appVersionOrFallback(''), fallbackAppVersion);
        expect(appVersionOrFallback('  '), fallbackAppVersion);
        expect(appVersionOrFallback(null), fallbackAppVersion);
      },
    );

    test('the fallback is the version written in pubspec.yaml', () {
      // `flutter test` runs inside `mobile/`, so the file is right here.
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final line = RegExp(
        r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)',
        multiLine: true,
      ).firstMatch(pubspec);

      expect(line, isNotNull);
      expect(
        fallbackAppVersion,
        line!.group(1),
        reason: 'Change fallbackAppVersion when you change the version in pubspec.yaml.',
      );
    });
  });
}
