import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import 'distance.dart';

enum LocationProblem { servicesOff, denied, deniedForever, unavailable }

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

abstract class LocationService {
  Future<GeoPoint> currentPosition();
}

class GeolocatorLocationService implements LocationService {
  GeolocatorLocationService({
    GeolocatorPlatform? platform,
    this.timeout = const Duration(seconds: 15),
  }) : _platform = platform ?? GeolocatorPlatform.instance;

  final GeolocatorPlatform _platform;

  final Duration timeout;

  @override
  Future<GeoPoint> currentPosition() async {
    try {
      if (!await _platform.isLocationServiceEnabled()) {
        throw const LocationException(LocationProblem.servicesOff);
      }

      var permission = await _platform.checkPermission();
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

final locationServiceProvider = Provider<LocationService>((ref) {
  return GeolocatorLocationService();
});
