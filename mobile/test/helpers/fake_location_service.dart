import 'dart:async';

import 'package:app/core/location/distance.dart';
import 'package:app/core/location/location_service.dart';

class FakeLocationService implements LocationService {
  FakeLocationService(this.answer);

  Object answer;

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
