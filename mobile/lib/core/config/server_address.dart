import 'package:flutter/foundation.dart';

String defaultServerAddress({
  required bool isWeb,
  required TargetPlatform platform,
}) {
  if (!isWeb && platform == TargetPlatform.android) {
    return 'http://10.0.2.2:8000';
  }
  return 'http://localhost:8000';
}

String defaultServerAddressForThisDevice() {
  return defaultServerAddress(isWeb: kIsWeb, platform: defaultTargetPlatform);
}

String cleanServerAddress(String text) {
  var address = text.trim();
  while (address.endsWith('/') && !address.endsWith('://')) {
    address = address.substring(0, address.length - 1);
  }
  return address;
}

String? serverAddressError(String text) {
  final address = cleanServerAddress(text);
  if (address.isEmpty) {
    return 'Write the server address.';
  }

  const startProblem = 'The address must start with http:// or https://';
  if (!address.contains('://')) {
    return startProblem;
  }

  final uri = Uri.tryParse(address);
  if (uri == null || address.contains(RegExp(r'\s'))) {
    return 'This is not a valid address.';
  }
  if (uri.scheme != 'http' && uri.scheme != 'https') {
    return startProblem;
  }
  if (uri.host.isEmpty) {
    return 'The address has no host name. Example: http://192.168.1.20:8000';
  }

  if (uri.hasPort && (uri.port < 1 || uri.port > 65535)) {
    return 'The port must be a number from 1 to 65535.';
  }

  final hasPath = uri.path.isNotEmpty && uri.path != '/';
  if (hasPath || uri.hasQuery || uri.hasFragment) {
    return 'Write only the host and the port, for example '
        'http://192.168.1.20:8000';
  }

  return null;
}
