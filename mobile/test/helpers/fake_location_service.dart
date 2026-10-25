import 'dart:async';

import 'package:app/core/location/distance.dart';
import 'package:app/core/location/location_service.dart';

/// A fake place for the position of the phone, for a test: nothing is asked of the
/// system and no GPS is read.
class FakeLocationService implements LocationService {
  FakeLocationService(this.answer);

  /// What `currentPosition` gives: a `GeoPoint`, a `LocationException` (it is
  /// thrown), or a `Completer<GeoPoint>` (the test decides when it answers).
  Object answer;

  /// How many times the position was asked.
  int calls = 0;

  @override
  Future<GeoPoint> currentPosition() async {
    calls++;
    final value = answer;
    if (value is Completer<GeoPoint>) return value.future;
    if (value is LocationException) throw value;
    return value as GeoPoint;
  }
}
