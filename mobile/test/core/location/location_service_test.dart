import 'dart:async';

import 'package:app/core/location/distance.dart';
import 'package:app/core/location/location_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

// The real service (`GeolocatorLocationService`) with a fake platform: no GPS, no
// browser. It must ask the user only when it has to, and say what went wrong.

/// A platform that does what the test tells it to, and remembers what it was asked.
class _FakePlatform extends GeolocatorPlatform {
  bool servicesOn = true;
  LocationPermission permission = LocationPermission.whileInUse;

  /// What the permission becomes after the user answers the question.
  LocationPermission afterRequest = LocationPermission.whileInUse;

  /// What `getCurrentPosition` throws, or `null` for a position.
  Object? positionError;

  int checks = 0;
  int requests = 0;
  int reads = 0;
  LocationSettings? settings;

  @override
  Future<bool> isLocationServiceEnabled() async => servicesOn;

  @override
  Future<LocationPermission> checkPermission() async {
    checks++;
    return permission;
  }

  @override
  Future<LocationPermission> requestPermission() async {
    requests++;
    permission = afterRequest;
    return permission;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    reads++;
    settings = locationSettings;
    final error = positionError;
    if (error != null) throw error;
    return Position(
      latitude: 48.8566,
      longitude: 2.3522,
      timestamp: DateTime(2026, 10, 24),
      accuracy: 5,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}

Future<LocationProblem?> _problemOf(Future<GeoPoint> reading) async {
  try {
    await reading;
    return null;
  } on LocationException catch (error) {
    return error.problem;
  }
}

void main() {
  group('a position', () {
    test('it is given as a GeoPoint', () async {
      final service = GeolocatorLocationService(platform: _FakePlatform());

      expect(await service.currentPosition(), const GeoPoint(48.8566, 2.3522));
    });

    test(
      'the settings: the best accuracy, and a time limit of 15 seconds',
      () async {
        final platform = _FakePlatform();
        await GeolocatorLocationService(platform: platform).currentPosition();

        expect(platform.settings!.accuracy, LocationAccuracy.high);
        expect(platform.settings!.timeLimit, const Duration(seconds: 15));
      },
    );

    test('the time limit can be changed', () async {
      final platform = _FakePlatform();
      await GeolocatorLocationService(
        platform: platform,
        timeout: const Duration(seconds: 3),
      ).currentPosition();

      expect(platform.settings!.timeLimit, const Duration(seconds: 3));
    });
  });

  group('the permission', () {
    test(
      'already allowed (while in use or always): the user is not asked',
      () async {
        for (final allowed in [
          LocationPermission.whileInUse,
          LocationPermission.always,
        ]) {
          final platform = _FakePlatform()..permission = allowed;
          await GeolocatorLocationService(platform: platform).currentPosition();

          expect(platform.requests, 0, reason: '$allowed');
          expect(platform.reads, 1, reason: '$allowed');
        }
      },
    );

    test('not asked yet (denied): the user is asked once, and the position is read', () async {
      final platform = _FakePlatform()
        ..permission = LocationPermission.denied
        ..afterRequest = LocationPermission.whileInUse;

      final position = await GeolocatorLocationService(platform: platform)
          .currentPosition();

      expect(position, const GeoPoint(48.8566, 2.3522));
      expect(platform.requests, 1);
    });

    test('the user says no: denied, and the position is not read', () async {
      final platform = _FakePlatform()
        ..permission = LocationPermission.denied
        ..afterRequest = LocationPermission.denied;

      final problem = await _problemOf(
        GeolocatorLocationService(platform: platform).currentPosition(),
      );

      expect(problem, LocationProblem.denied);
      expect(platform.requests, 1);
      expect(platform.reads, 0);
    });

    test(
      'the user says no for good while being asked: deniedForever',
      () async {
        final platform = _FakePlatform()
          ..permission = LocationPermission.denied
          ..afterRequest = LocationPermission.deniedForever;

        final problem = await _problemOf(
          GeolocatorLocationService(platform: platform).currentPosition(),
        );

        expect(problem, LocationProblem.deniedForever);
        expect(platform.reads, 0);
      },
    );

    test(
      'blocked already: deniedForever, and the user is not asked again',
      () async {
        final platform = _FakePlatform()
          ..permission = LocationPermission.deniedForever;

        final problem = await _problemOf(
          GeolocatorLocationService(platform: platform).currentPosition(),
        );

        expect(problem, LocationProblem.deniedForever);
        expect(platform.requests, 0);
        expect(platform.reads, 0);
      },
    );

    test('the system cannot say (unableToDetermine): it tries to read the position', () async {
      final platform = _FakePlatform()
        ..permission = LocationPermission.unableToDetermine;

      final position = await GeolocatorLocationService(platform: platform)
          .currentPosition();

      expect(position, const GeoPoint(48.8566, 2.3522));
      expect(platform.requests, 0);
    });
  });

  group('the location of the phone is off', () {
    test('servicesOff, and nothing else is asked', () async {
      final platform = _FakePlatform()..servicesOn = false;

      final problem = await _problemOf(
        GeolocatorLocationService(platform: platform).currentPosition(),
      );

      expect(problem, LocationProblem.servicesOff);
      expect(platform.checks, 0);
      expect(platform.requests, 0);
      expect(platform.reads, 0);
    });
  });

  group('a problem while the position is read', () {
    Future<LocationProblem?> readWith(Object error) {
      final platform = _FakePlatform()..positionError = error;
      return _problemOf(
        GeolocatorLocationService(platform: platform).currentPosition(),
      );
    }

    test('the location was turned off meanwhile: servicesOff', () async {
      expect(
        await readWith(const LocationServiceDisabledException()),
        LocationProblem.servicesOff,
      );
    });

    test('the permission was taken back: denied', () async {
      expect(
        await readWith(PermissionDeniedException('no')),
        LocationProblem.denied,
      );
    });

    test('too slow: unavailable', () async {
      expect(
        await readWith(TimeoutException('too slow')),
        LocationProblem.unavailable,
      );
    });

    test(
      'anything else: unavailable (never a crash with a technical text)',
      () async {
        expect(await readWith(StateError('boom')), LocationProblem.unavailable);
        expect(await readWith(Exception('x')), LocationProblem.unavailable);
      },
    );
  });

  group('the sentences', () {
    test('every problem has its own sentence for the user', () {
      final messages = {
        for (final problem in LocationProblem.values)
          problem: LocationException(problem).message,
      };

      expect(
        messages[LocationProblem.servicesOff],
        'Location is turned off. Turn it on and try again.',
      );
      expect(
        messages[LocationProblem.denied],
        'This needs your location. Allow it and try again.',
      );
      expect(
        messages[LocationProblem.deniedForever],
        'Location is blocked for this app. Allow it in the settings of your phone or browser.',
      );
      expect(
        messages[LocationProblem.unavailable],
        'Your position could not be read. Try again.',
      );
      expect(messages.values.toSet(), hasLength(4));
    });

    test('toString names the problem', () {
      expect(
        const LocationException(LocationProblem.denied).toString(),
        'LocationException(LocationProblem.denied)',
      );
    });
  });

  test('the app has one service, and a test can replace it', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final service = container.read(locationServiceProvider);
    expect(service, isA<GeolocatorLocationService>());
    // The wait for a position: 15 seconds.
    expect(
      (service as GeolocatorLocationService).timeout,
      const Duration(seconds: 15),
    );

    final fake = GeolocatorLocationService(platform: _FakePlatform());
    final replaced = ProviderContainer(
      overrides: [locationServiceProvider.overrideWithValue(fake)],
    );
    addTearDown(replaced.dispose);
    expect(replaced.read(locationServiceProvider), same(fake));
  });
}
