import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import 'event_room.dart';
import 'new_event.dart';

/// The calls about event rooms. Like [FriendsRepository], a page does not talk to
/// Dio: it asks this class, and a call that fails throws an [ApiException].
class EventsRepository {
  EventsRepository(this._dio);

  final Dio _dio;

  /// Loads the events that the user can see: `GET events/` (the public ones, the
  /// ones that the user hosts, and the ones that the user is invited to; the backend
  /// answers a plain list, with no pages).
  Future<List<EventRoom>> fetchEvents() => _fetch('events/');

  /// Loads the events that the user was invited to: `GET events/invitations/`.
  Future<List<EventRoom>> fetchInvitations() => _fetch('events/invitations/');

  /// Creates an event room: `POST events/`. The user becomes the host. Gives the
  /// new event (the backend answers 201 with it), so the caller has its id. A bad
  /// value (a 400) throws an [ApiException] with the sentence of the backend.
  Future<EventRoom> createEvent(NewEvent event) async {
    final Response<Object?> response;
    try {
      response = await _dio.post<Object?>('events/', data: event.toJson());
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final created = EventRoom.fromAnswer(response.data);
    if (created == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return created;
  }

  Future<List<EventRoom>> _fetch(String path) async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>(path);
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final body = response.data;
    if (body is! List) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return [for (final row in body) ?EventRoom.fromAnswer(row)];
  }
}

/// The event calls, ready for a page to use (on the Dio client of the app, so on the
/// saved server address).
final eventsRepositoryProvider = Provider<EventsRepository>((ref) {
  return EventsRepository(ref.watch(dioProvider));
});
