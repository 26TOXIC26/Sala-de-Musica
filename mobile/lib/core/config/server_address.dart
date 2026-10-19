import 'package:flutter/foundation.dart';

// The address of the backend, for example `http://192.168.1.20:8000`.
// The user can change it in Settings (the subject asks for this: the server
// address must be a setting).
//
// This file has only plain functions, so they are easy to test.

/// The address we use when the user has not chosen one.
///
/// - The Android emulator sees our computer under the name `10.0.2.2`.
/// - Chrome, the iOS simulator and a computer use `localhost`.
///
/// A real phone has to use the IP address of the computer. The user types it
/// in Settings.
String defaultServerAddress({
  required bool isWeb,
  required TargetPlatform platform,
}) {
  if (!isWeb && platform == TargetPlatform.android) {
    return 'http://10.0.2.2:8000';
  }
  return 'http://localhost:8000';
}

/// The default address for the device that runs the app right now.
String defaultServerAddressForThisDevice() {
  // `kIsWeb` is true in a browser. `defaultTargetPlatform` says android, iOS...
  return defaultServerAddress(isWeb: kIsWeb, platform: defaultTargetPlatform);
}

/// Cleans what the user typed: no space around it, no `/` at the end.
String cleanServerAddress(String text) {
  var address = text.trim();
  // Remove the `/` at the end, but never the `//` of `http://` itself.
  while (address.endsWith('/') && !address.endsWith('://')) {
    address = address.substring(0, address.length - 1);
  }
  return address;
}

/// Checks what the user typed.
///
/// Returns the problem as a sentence, or `null` when the address is fine.
String? serverAddressError(String text) {
  final address = cleanServerAddress(text);
  if (address.isEmpty) {
    return 'Write the server address.';
  }

  // A classic mistake: `localhost:8000` has no `http://` in front.
  const startProblem = 'The address must start with http:// or https://';
  if (!address.contains('://')) {
    return startProblem;
  }

  // A space inside is never good. (Dart would accept it and write `%20`.)
  // `Uri.tryParse` gives `null` when the text cannot be an address at all.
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

  // `hasPort` is true only when the user wrote a port (`:8000`).
  if (uri.hasPort && (uri.port < 1 || uri.port > 65535)) {
    return 'The port must be a number from 1 to 65535.';
  }

  // Only the host and the port. The app adds the rest (`/api/...`) itself.
  final hasPath = uri.path.isNotEmpty && uri.path != '/';
  if (hasPath || uri.hasQuery || uri.hasFragment) {
    return 'Write only the host and the port, for example '
        'http://192.168.1.20:8000';
  }

  return null;
}
