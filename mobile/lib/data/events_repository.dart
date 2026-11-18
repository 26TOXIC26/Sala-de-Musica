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

class EventsRepository {
  EventsRepository(this._dio, {this.cache});

  final Dio _dio;

  final OfflineCache? cache;

  Future<List<EventRoom>> fetchEvents() => _fetch('events/');

  Future<List<EventRoom>> fetchInvitations() => _fetch('events/invitations/');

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

  Future<void> acceptInvite(String eventId) async {
    try {
      await _dio.post<Object?>('events/$eventId/accept-invite/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  Future<void> declineInvite(String eventId) async {
    try {
      await _dio.post<Object?>('events/$eventId/decline-invite/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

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

final eventsRepositoryProvider = Provider<EventsRepository>((ref) {
  return EventsRepository(
    ref.watch(dioProvider),
    cache: ref.watch(offlineCacheProvider),
  );
});
