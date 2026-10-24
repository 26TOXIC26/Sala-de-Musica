import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import 'distance.dart';

/// Why the position could not be read.
enum LocationProblem {
  /// The location of the phone is turned off (or the browser has none).
  servicesOff,

  /// The user refused, this time. They can be asked again.
  denied,

  /// The user refused for good (or the system blocks it). Only the settings of the
  /// phone or of the browser can change it.
  deniedForever,

  /// The position could not be read: no signal, too slow, or another problem.
  unavailable,
}

/// The position could not be read. [message] is a sentence for the user.
class LocationException implements Exception {
  const LocationException(this.problem);

  final LocationProblem problem;

  String get message {
    switch (problem) {
      case LocationProblem.servicesOff:
        return 'Location is turned off. Turn it on and try again.';
      case LocationProblem.denied:
        return 'This needs your location. Allow it and try again.';
      case LocationProblem.deniedForever:
        return 'Location is blocked for this app. Allow it in the settings of '
            'your phone or browser.';
      case LocationProblem.unavailable:
        return 'Your position could not be read. Try again.';
    }
  }

  @override
  String toString() => 'LocationException($problem)';
}

/// Reads the position of the user. A screen asks it only when it needs it (a room with
/// the location rule, *Nearby*), never when the app starts: the system asks the user
/// at that moment.
abstract class LocationService {
  /// The position now. It asks the user for the permission when it has not been asked
  /// yet. It throws a [LocationException] when it cannot give the position.
  Future<GeoPoint> currentPosition();
}

/// The real [LocationService]: `geolocator` (GPS on a phone, the location of the
/// browser on the web). A test gives another [GeolocatorPlatform] or another service.
class GeolocatorLocationService implements LocationService {
  GeolocatorLocationService({
    GeolocatorPlatform? platform,
    this.timeout = const Duration(seconds: 15),
  }) : _platform = platform ?? GeolocatorPlatform.instance;

  final GeolocatorPlatform _platform;

  /// How long to wait for a position.
  final Duration timeout;

  @override
  Future<GeoPoint> currentPosition() async {
    try {
      if (!await _platform.isLocationServiceEnabled()) {
        throw const LocationException(LocationProblem.servicesOff);
      }

      var permission = await _platform.checkPermission();
      // Ask only when it was not asked yet (or refused this time).
      if (permission == LocationPermission.denied) {
        permission = await _platform.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw const LocationException(LocationProblem.denied);
      }
      if (permission == LocationPermission.deniedForever) {
        throw const LocationException(LocationProblem.deniedForever);
      }

      final position = await _platform.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeout,
        ),
      );
      return GeoPoint(position.latitude, position.longitude);
    } on LocationException {
      rethrow;
    } on LocationServiceDisabledException {
      throw const LocationException(LocationProblem.servicesOff);
    } on PermissionDeniedException {
      throw const LocationException(LocationProblem.denied);
    } on TimeoutException {
      throw const LocationException(LocationProblem.unavailable);
    } catch (_) {
      throw const LocationException(LocationProblem.unavailable);
    }
  }
}

/// The one [LocationService] of the app. A test gives a fake one.
final locationServiceProvider = Provider<LocationService>((ref) {
  return GeolocatorLocationService();
});
