import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import '../core/location/distance.dart';
import '../core/offline/offline_cache.dart';
import 'event_room.dart';
import 'new_event.dart';
import 'queue_track.dart';
import 'room_playback.dart';
import 'track.dart';
import 'vote_result.dart';

/// The calls about event rooms. Like [FriendsRepository], a page does not talk to
/// Dio: it asks this class, and a call that fails throws an [ApiException].
///
/// **Offline (bonus VI.4).** With a [cache], the two lists (`fetchEvents` and
/// `fetchInvitations`) are saved at every answer, and when the server cannot be reached (no
/// network, a timeout) they give the saved copy, so the user can still read the events. A
/// live room (the queue, the votes) needs the server: it is **not** saved, because a vote
/// must be checked by the backend (the invitation, the place and the time of the room).
class EventsRepository {
  EventsRepository(this._dio, {this.cache});

  final Dio _dio;

  /// The saved copy of the answers (`null`: nothing is saved, as before the offline mode).
  final OfflineCache? cache;

  /// Loads the events that the user can see: `GET events/` (the public ones, the
  /// ones that the user hosts, and the ones that the user is invited to; the backend
  /// answers a plain list, with no pages).
  Future<List<EventRoom>> fetchEvents() => _fetch('events/');

  /// Loads the events that the user was invited to: `GET events/invitations/`.
  Future<List<EventRoom>> fetchInvitations() => _fetch('events/invitations/');

  /// Loads one event: `GET events/{id}/`. A room that does not exist, or a private room
  /// that the user cannot see, is a 404 (an `ApiException`, kind `notFound`).
  Future<EventRoom> fetchEvent(String id) async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>('events/$id/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final event = EventRoom.fromAnswer(response.data);
    if (event == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return event;
  }

  /// Loads the queue of one event: `GET events/{id}/queue/`. The backend ranks it (the
  /// highest score first), so the list keeps the order of the answer.
  Future<List<QueueTrack>> fetchQueue(String id) async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>('events/$id/queue/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final body = response.data;
    if (body is! List) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return [for (final row in body) ?QueueTrack.fromAnswer(row)];
  }

  /// What plays in the room now, on the clock of the room: `GET events/{id}/playback/` (the same
  /// message as the `PLAYBACK` of the WebSocket). The first answer before the socket is open, and the
  /// answer of a phone that came back.
  Future<RoomPlayback> fetchPlayback(String id) async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>('events/$id/playback/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final playback = RoomPlayback.fromAnswer(response.data);
    if (playback == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return playback;
  }

  /// Votes for a song: `POST events/{eventId}/tracks/{rowId}/vote/`. [value] is 1 (up)
  /// or -1 (down). The same value again takes the vote back (the answer says `my_vote`
  /// 0). A room with the location license needs [position] (the backend checks the
  /// radius and the time window). A refusal (a 403: *You are outside the event
  /// perimeter...*) is an `ApiException` with the sentence of the backend.
  Future<VoteResult> vote(
    String eventId,
    String rowId, {
    int value = 1,
    GeoPoint? position,
  }) async {
    final Response<Object?> response;
    try {
      response = await _dio.post<Object?>(
        'events/$eventId/tracks/$rowId/vote/',
        data: {
          'value': value,
          if (position != null) 'latitude': position.latitude,
          if (position != null) 'longitude': position.longitude,
        },
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final result = VoteResult.fromAnswer(response.data);
    if (result == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return result;
  }

  /// Suggests a song for the queue of an event: `POST events/{eventId}/tracks/`. Gives
  /// the new row of the queue (the backend answers 201 with it: score 0, no vote). The
  /// cover and the preview are sent only when the song has them (the backend refuses
  /// `null`). A 400 (*Track is already in the queue. You can upvote it!*) and a 403 (a
  /// private room that the user cannot see) are an `ApiException` with the sentence of
  /// the backend.
  Future<QueueTrack> suggestTrack(String eventId, Track track) async {
    final Response<Object?> response;
    try {
      response = await _dio.post<Object?>(
        'events/$eventId/tracks/',
        data: {
          'track_id': track.id,
          'title': track.title,
          'artist': track.artist,
          if (track.artworkUrl != null) 'album_art_url': track.artworkUrl,
          if (track.previewUrl != null) 'preview_audio_url': track.previewUrl,
          'duration_sec': track.durationSec,
        },
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final row = QueueTrack.fromAnswer(response.data);
    if (row == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return row;
  }

  /// Invites a person to an event: `POST events/{eventId}/invite/` with `{user_id}`. Only
  /// the host may do it (the backend answers 403 *Only the event host can send invites.*
  /// to anybody else), and inviting the same person twice is fine (nothing is added the
  /// second time). A problem is an `ApiException` with the sentence of the backend.
  Future<void> invite(String eventId, String userId) async {
    try {
      await _dio.post<Object?>(
        'events/$eventId/invite/',
        data: {'user_id': userId},
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  /// Accepts an invitation to an event: `POST events/{eventId}/accept-invite/`.
  Future<void> acceptInvite(String eventId) async {
    try {
      await _dio.post<Object?>('events/$eventId/accept-invite/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  /// Declines an invitation to an event: `POST events/{eventId}/decline-invite/`.
  Future<void> declineInvite(String eventId) async {
    try {
      await _dio.post<Object?>('events/$eventId/decline-invite/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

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
    final Object? body;
    int? status;
    try {
      final response = await _dio.get<Object?>(path);
      body = response.data;
      status = response.statusCode;
      if (body is List) unawaited(cache?.save('events.$path', body));
    } on DioException catch (error) {
      final problem = ApiException.fromDioException(error);
      final offline =
          problem.kind == ApiErrorKind.noNetwork ||
          problem.kind == ApiErrorKind.timeout;
      final copy = offline ? cache?.read('events.$path')?.json : null;
      if (copy is! List) throw problem;
      return [for (final row in copy) ?EventRoom.fromAnswer(row)];
    }
    if (body is! List) {
      throw ApiException.fromResponse(statusCode: status);
    }
    return [for (final row in body) ?EventRoom.fromAnswer(row)];
  }
}

/// The event calls, ready for a page to use (on the Dio client of the app, so on the
/// saved server address).
final eventsRepositoryProvider = Provider<EventsRepository>((ref) {
  return EventsRepository(
    ref.watch(dioProvider),
    cache: ref.watch(offlineCacheProvider),
  );
});
