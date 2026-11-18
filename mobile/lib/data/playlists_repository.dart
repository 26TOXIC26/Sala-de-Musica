import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import '../core/offline/offline_cache.dart';
import 'new_playlist.dart';
import 'playlist_changes.dart';
import 'playlist.dart';
import 'playlist_member.dart';
import 'track.dart';

class PlaylistsRepository {
  PlaylistsRepository(this._dio, {this.cache});

  final Dio _dio;

  final OfflineCache? cache;

  static const String listKey = 'playlists';

  static String playlistKey(String id) => 'playlist.$id';
  static String membersKey(String id) => 'members.$id';

  Future<({Object? body, int? status})> _read(
    String path,
    String key, {
    Object? Function()? otherCopy,
  }) async {
    try {
      final response = await _dio.get<Object?>(path);
      final body = response.data;
      if (body is List || body is Map) unawaited(cache?.save(key, body));
      return (body: body, status: response.statusCode);
    } on DioException catch (error) {
      final problem = ApiException.fromDioException(error);
      final offline =
          problem.kind == ApiErrorKind.noNetwork ||
          problem.kind == ApiErrorKind.timeout;
      final copy = offline
          ? (cache?.read(key)?.json ?? otherCopy?.call())
          : null;
      if (copy == null) throw problem;
      return (body: copy, status: null);
    }
  }

  Object? _listedRow(String id) {
    final list = cache?.read(listKey)?.json;
    if (list is! List) return null;
    for (final row in list) {
      if (row is Map && '${row['id']}' == id) return row;
    }
    return null;
  }

  Future<List<Playlist>> fetchPlaylists() async {
    final answer = await _read('playlists/', listKey);
    final body = answer.body;
    if (body is! List) {
      throw ApiException.fromResponse(statusCode: answer.status);
    }
    return [for (final row in body) ?Playlist.fromAnswer(row)];
  }

  Future<Playlist> fetchPlaylist(String id) async {
    final answer = await _read(
      'playlists/${Uri.encodeComponent(id)}/',
      playlistKey(id),
      otherCopy: () => _listedRow(id),
    );
    final playlist = Playlist.fromAnswer(answer.body);
    if (playlist == null) {
      throw ApiException.fromResponse(statusCode: answer.status);
    }
    return playlist;
  }

  Future<List<PlaylistMember>> fetchMembers(String id) async {
    final answer = await _read(
      'playlists/${Uri.encodeComponent(id)}/members/',
      membersKey(id),
      otherCopy: () => _listedRow(id) == null ? null : const <Object?>[],
    );
    final body = answer.body;
    if (body is! List) {
      throw ApiException.fromResponse(statusCode: answer.status);
    }
    return [for (final row in body) ?PlaylistMember.fromAnswer(row)];
  }

  Future<PlaylistTrack> addTrack(String playlistId, Track track) async {
    final Response<Object?> response;
    try {
      response = await _dio.post<Object?>(
        'playlists/${Uri.encodeComponent(playlistId)}/tracks/',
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
    final row = PlaylistTrack.fromAnswer(response.data);
    if (row == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return row;
  }

  Future<void> removeTrack(String playlistId, String rowId) async {
    try {
      await _dio.delete<Object?>(
        'playlists/${Uri.encodeComponent(playlistId)}/tracks/'
        '${Uri.encodeComponent(rowId)}/',
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  Future<void> inviteMember(
    String playlistId,
    String userId,
    PlaylistRole role,
  ) async {
    try {
      await _dio.post<Object?>(
        'playlists/${Uri.encodeComponent(playlistId)}/members/',
        data: {'user_id': userId, 'role': role.apiName},
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  Future<PlaylistMember> changeMemberRole(
    String playlistId,
    String userId,
    PlaylistRole role,
  ) async {
    final Response<Object?> response;
    try {
      response = await _dio.patch<Object?>(
        'playlists/${Uri.encodeComponent(playlistId)}/members/'
        '${Uri.encodeComponent(userId)}/',
        data: {'role': role.apiName},
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final member = PlaylistMember.fromAnswer(response.data);
    if (member == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return member;
  }

  Future<void> removeMember(String playlistId, String userId) async {
    try {
      await _dio.delete<Object?>(
        'playlists/${Uri.encodeComponent(playlistId)}/members/'
        '${Uri.encodeComponent(userId)}/',
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  Future<Playlist> updatePlaylist(String id, PlaylistChanges changes) async {
    final Response<Object?> response;
    try {
      response = await _dio.patch<Object?>(
        'playlists/${Uri.encodeComponent(id)}/',
        data: changes.toJson(),
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final fresh = Playlist.fromAnswer(response.data);
    if (fresh == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return fresh;
  }

  Future<ReorderResult> reorderTrack(
    String playlistId, {
    required String rowId,
    required double? previousPosition,
    required double? nextPosition,
    required int expectedVersion,
  }) async {
    final Response<Object?> response;
    try {
      response = await _dio.put<Object?>(
        'playlists/${Uri.encodeComponent(playlistId)}/reorder/',
        data: {
          'track_id': rowId,
          'prev_position': previousPosition,
          'next_position': nextPosition,
          'expected_version': expectedVersion,
        },
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final body = response.data;
    final version = body is Map ? body['new_version'] : null;
    final position = body is Map ? body['new_position'] : null;
    if (version is! num || position is! num) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return ReorderResult(
      version: version.toInt(),
      position: position.toDouble(),
    );
  }

  Future<Playlist> createPlaylist(NewPlaylist playlist) async {
    final Response<Object?> response;
    try {
      response = await _dio.post<Object?>(
        'playlists/',
        data: playlist.toJson(),
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final created = Playlist.fromAnswer(response.data);
    if (created == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return created;
  }
}

final playlistsRepositoryProvider = Provider<PlaylistsRepository>((ref) {
  return PlaylistsRepository(
    ref.watch(dioProvider),
    cache: ref.watch(offlineCacheProvider),
  );
});
