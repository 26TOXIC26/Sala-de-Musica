import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

const String fallbackAppVersion = '0.1.0';

const int maxPlatformLength = 50;
const int maxDeviceModelLength = 100;
const int maxAppVersionLength = 50;

class ClientInfo {
  const ClientInfo({
    required this.platform,
    required this.deviceModel,
    required this.appVersion,
  });

  final String platform;

  final String deviceModel;

  final String appVersion;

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

String webDeviceModel({required BrowserName browser, String? platform}) {
  final name = switch (browser) {
    BrowserName.samsungInternet => 'Samsung Internet',
    BrowserName.msie => 'Internet Explorer',
    BrowserName.unknown => 'Browser',
    _ => '${browser.name[0].toUpperCase()}${browser.name.substring(1)}',
  };
  final system = platform?.trim() ?? '';
  return system.isEmpty ? name : '$name on $system';
}

String iosDeviceModel({
  required bool isPhysicalDevice,
  required String modelName,
  required String machine,
}) {
  if (!isPhysicalDevice) {
    return 'iOS Simulator';
  }
  return modelName.trim().isNotEmpty ? modelName : machine;
}

String appVersionOrFallback(String? version) {
  final clean = version?.trim() ?? '';
  return clean.isEmpty ? fallbackAppVersion : clean;
}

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
