import 'package:app/data/new_event.dart';
import 'package:flutter_test/flutter_test.dart';

// The body of `POST events/` (mini phase 4.12). The names are the ones of the backend
// (`EventRoomSerializer`, read on 2026-10-25).

NewEvent _event({
  String title = 'Midnight Grooves',
  String description = 'Soul all night',
  bool isPublic = true,
  bool invite = false,
  bool geo = false,
  double? latitude,
  double? longitude,
  double? radius,
}) {
  return NewEvent(
    title: title,
    description: description,
    isPublic: isPublic,
    requiresInviteLicense: invite,
    requiresGeoTimeLicense: geo,
    latitude: latitude,
    longitude: longitude,
    radiusMeters: radius,
    start: DateTime.utc(2026, 10, 25, 21),
    end: DateTime.utc(2026, 10, 26, 2, 30),
  );
}

void main() {
  test('has the fields of the backend, with their names', () {
    final json = _event(
      invite: true,
      geo: true,
      latitude: 48.8966,
      longitude: 2.3184,
      radius: 80,
      isPublic: false,
    ).toJson();

    expect(json, {
      'title': 'Midnight Grooves',
      'description': 'Soul all night',
      'is_public': false,
      'requires_invite_license': true,
      'requires_geo_time_license': true,
      'geo_latitude': 48.8966,
      'geo_longitude': 2.3184,
      'geo_radius_meters': 80.0,
      'time_window_start': '2026-10-25T21:00:00.000Z',
      'time_window_end': '2026-10-26T02:30:00.000Z',
    });
  });

  test('with no place there is no latitude, no longitude, and no radius', () {
    final json = _event().toJson();

    expect(json.containsKey('geo_latitude'), isFalse);
    expect(json.containsKey('geo_longitude'), isFalse);
    expect(json.containsKey('geo_radius_meters'), isFalse);
    expect(json['requires_geo_time_license'], isFalse);
    expect(json['requires_invite_license'], isFalse);
    expect(json['is_public'], isTrue);
  });

  test('half of a place is no place: the two numbers go together', () {
    expect(
      _event(latitude: 48.8).toJson().containsKey('geo_latitude'),
      isFalse,
    );
    expect(
      _event(longitude: 2.3).toJson().containsKey('geo_longitude'),
      isFalse,
    );
  });

  test('a radius with no place is still sent when it is given', () {
    expect(_event(radius: 120).toJson()['geo_radius_meters'], 120.0);
  });

  test('an empty description is sent as an empty text, not left out', () {
    expect(_event(description: '').toJson()['description'], '');
  });

  test('the times are sent in UTC, from a time of the phone too', () {
    final local = DateTime(2026, 10, 25, 21);
    final json = NewEvent(
      title: 'x',
      isPublic: true,
      start: local,
      end: local.add(const Duration(hours: 5)),
    ).toJson();

    expect(json['time_window_start'], local.toUtc().toIso8601String());
    expect(
      json['time_window_end'],
      local.add(const Duration(hours: 5)).toUtc().toIso8601String(),
    );
    expect(json['time_window_start'] as String, endsWith('Z'));
  });

  test('with no licenses given, both are off and the room is for everyone', () {
    final json = NewEvent(
      title: 'x',
      isPublic: true,
      start: DateTime.utc(2026, 10, 25, 21),
      end: DateTime.utc(2026, 10, 26, 2),
    ).toJson();

    expect(json['requires_invite_license'], isFalse);
    expect(json['requires_geo_time_license'], isFalse);
    expect(json['description'], '');
  });
}
