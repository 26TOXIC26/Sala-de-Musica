import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

// What the app tells the backend about itself with every request.
//
// The 42 subject says: every action of the app must be logged by the backend
// with 3 things: the platform (Android, iOS...), the device (Pixel 8...) and
// the version of the app. The app sends them as 3 headers (small lines of text
// that travel with each request), and the backend saves them in its
// `AuditLog` table.

/// The version of the app, when the platform cannot tell it.
///
/// Chrome with `flutter run` has no `version.json` file, so `package_info_plus`
/// answers with an empty text there. A test checks that this is the version
/// written in `pubspec.yaml`.
const String fallbackAppVersion = '0.1.0';

// The longest texts that the backend can save (`AuditLog` in the database).
// If a header is longer, the backend loses the whole log line, without any error.
const int maxPlatformLength = 50;
const int maxDeviceModelLength = 100;
const int maxAppVersionLength = 50;

/// The platform, the device and the app version.
class ClientInfo {
  const ClientInfo({
    required this.platform,
    required this.deviceModel,
    required this.appVersion,
  });

  /// `Android`, `iOS` or `Web`.
  final String platform;

  /// For example `Pixel 8`, or `Chrome on Linux x86_64`.
  final String deviceModel;

  /// For example `0.1.0`.
  final String appVersion;

  /// The 3 headers to send with every request.
  ///
  /// Each value is cleaned first: plain letters only, and never too long.
  Map<String, String> get headers => {
    'X-Client-Platform': cleanHeaderValue(
      platform,
      maxLength: maxPlatformLength,
    ),
    'X-Device-Model': cleanHeaderValue(
      deviceModel,
      maxLength: maxDeviceModelLength,
    ),
    'X-App-Version': cleanHeaderValue(
      appVersion,
      maxLength: maxAppVersionLength,
    ),
  };

  @override
  String toString() => 'ClientInfo($platform, $deviceModel, $appVersion)';
}

/// Makes a text safe to send as a header value.
///
/// - Only plain characters stay (from space to `~`). Accents, emoji and line
///   breaks are not allowed in a header.
/// - No double spaces, no space at the start or at the end.
/// - At most [maxLength] characters.
/// - An empty text becomes `Unknown` (the same word that the backend uses when
///   a header is missing).
String cleanHeaderValue(String? text, {required int maxLength}) {
  final plain = (text ?? '').replaceAll(RegExp(r'[^\x20-\x7E]'), '');
  final clean = plain.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (clean.isEmpty) {
    return 'Unknown';
  }
  return clean.length <= maxLength
      ? clean
      : clean.substring(0, maxLength).trimRight();
}

/// The name of the platform, as the backend logs it.
String platformName({required bool isWeb, required TargetPlatform platform}) {
  if (isWeb) {
    return 'Web';
  }
  return switch (platform) {
    TargetPlatform.android => 'Android',
    TargetPlatform.iOS => 'iOS',
    TargetPlatform.macOS => 'macOS',
    TargetPlatform.windows => 'Windows',
    TargetPlatform.linux => 'Linux',
    TargetPlatform.fuchsia => 'Fuchsia',
  };
}

/// The "device" of a browser: `Chrome on Linux x86_64`.
String webDeviceModel({required BrowserName browser, String? platform}) {
  final name = switch (browser) {
    BrowserName.samsungInternet => 'Samsung Internet',
    BrowserName.msie => 'Internet Explorer',
    BrowserName.unknown => 'Browser',
    // `chrome` becomes `Chrome`.
    _ => '${browser.name[0].toUpperCase()}${browser.name.substring(1)}',
  };
  final system = platform?.trim() ?? '';
  return system.isEmpty ? name : '$name on $system';
}

/// The model of an iPhone or iPad: `iPhone 15 Pro`.
String iosDeviceModel({
  required bool isPhysicalDevice,
  required String modelName,
  required String machine,
}) {
  if (!isPhysicalDevice) {
    return 'iOS Simulator';
  }
  // `machine` is the code of the model (for example `iPhone15,4`).
  return modelName.trim().isNotEmpty ? modelName : machine;
}

/// The version of the app, or [fallbackAppVersion] when the platform gives
/// an empty text.
String appVersionOrFallback(String? version) {
  final clean = version?.trim() ?? '';
  return clean.isEmpty ? fallbackAppVersion : clean;
}

/// Asks the device and the app for their information.
///
/// It never fails: the 3 values are only for the logs of the backend, so the
/// app must start even if the device does not answer.
Future<ClientInfo> loadClientInfo() async {
  return ClientInfo(
    platform: platformName(isWeb: kIsWeb, platform: defaultTargetPlatform),
    deviceModel: await _loadDeviceModel(),
    appVersion: await _loadAppVersion(),
  );
}

Future<String> _loadDeviceModel() async {
  try {
    final plugin = DeviceInfoPlugin();
    if (kIsWeb) {
      final info = await plugin.webBrowserInfo;
      return webDeviceModel(browser: info.browserName, platform: info.platform);
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return (await plugin.androidInfo).model;
      case TargetPlatform.iOS:
        final info = await plugin.iosInfo;
        return iosDeviceModel(
          isPhysicalDevice: info.isPhysicalDevice,
          modelName: info.modelName,
          machine: info.utsname.machine,
        );
      default:
        return 'Unknown';
    }
  } catch (_) {
    return 'Unknown';
  }
}

Future<String> _loadAppVersion() async {
  try {
    final info = await PackageInfo.fromPlatform();
    return appVersionOrFallback(info.version);
  } catch (_) {
    return fallbackAppVersion;
  }
}
