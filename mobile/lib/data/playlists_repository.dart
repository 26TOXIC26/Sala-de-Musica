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

/// The calls about playlists. Like [EventsRepository], a page does not talk to Dio: it
/// asks this class, and a call that fails throws an `ApiException`.
///
/// **Offline (bonus VI.4).** With a [cache], the three reads (`fetchPlaylists`,
/// `fetchPlaylist`, `fetchMembers`) save every answer of the backend, and when the server
/// cannot be reached (no network, a timeout) they give the saved copy instead of a problem.
/// Without a saved copy the problem is thrown as before. A refusal of the backend (a 401, a
/// 404...) is never answered with the copy: the server was there and said no.
class PlaylistsRepository {
  PlaylistsRepository(this._dio, {this.cache});

  final Dio _dio;

  /// The saved copy of the answers (`null`: nothing is saved, as before the offline mode).
  final OfflineCache? cache;

  /// The key of the copy of the list of playlists.
  static const String listKey = 'playlists';

  /// The key of the copy of one playlist, and of its people.
  static String playlistKey(String id) => 'playlist.$id';
  static String membersKey(String id) => 'members.$id';

  /// Reads [path] and saves the answer under [key]; when the server cannot be reached gives
  /// the saved copy ([otherCopy] is tried when there is none under [key]). The status code is
  /// `null` for a copy.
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

  /// The saved row of the playlist [id] in the saved list of playlists, or `null`.
  Object? _listedRow(String id) {
    final list = cache?.read(listKey)?.json;
    if (list is! List) return null;
    for (final row in list) {
      if (row is Map && '${row['id']}' == id) return row;
    }
    return null;
  }

  /// Loads the playlists that the user can see: `GET playlists/` (the public ones, the
  /// ones that the user made, and the ones that the user is a member of). The backend
  /// answers a plain list, with no pages, and every playlist has its songs.
  Future<List<Playlist>> fetchPlaylists() async {
    final answer = await _read('playlists/', listKey);
    final body = answer.body;
    if (body is! List) {
      throw ApiException.fromResponse(statusCode: answer.status);
    }
    return [for (final row in body) ?Playlist.fromAnswer(row)];
  }

  /// Loads one playlist with its songs: `GET playlists/{id}/`. A playlist that does not
  /// exist, or a private one that the user cannot see, is a 404 (an `ApiException`, kind
  /// `notFound`).
  Future<Playlist> fetchPlaylist(String id) async {
    final answer = await _read(
      'playlists/${Uri.encodeComponent(id)}/',
      playlistKey(id),
      // A playlist that was never opened is still in the saved list.
      otherCopy: () => _listedRow(id),
    );
    final playlist = Playlist.fromAnswer(answer.body);
    if (playlist == null) {
      throw ApiException.fromResponse(statusCode: answer.status);
    }
    return playlist;
  }

  /// Loads the people of a playlist: `GET playlists/{id}/members/` (the creator first, then
  /// the editors, then the viewers). Anybody who can see the playlist can read it.
  Future<List<PlaylistMember>> fetchMembers(String id) async {
    final answer = await _read(
      'playlists/${Uri.encodeComponent(id)}/members/',
      membersKey(id),
      // The people of a playlist that was never opened are not saved: the editor opens
      // with its songs and without faces, which is better than not opening.
      otherCopy: () => _listedRow(id) == null ? null : const <Object?>[],
    );
    final body = answer.body;
    if (body is! List) {
      throw ApiException.fromResponse(statusCode: answer.status);
    }
    return [for (final row in body) ?PlaylistMember.fromAnswer(row)];
  }

  /// Adds a song at the end of a playlist: `POST playlists/{id}/tracks/`. Gives the new row
  /// (the backend answers 201 with it: the next position, the user as `added_by`). The cover
  /// and the preview are sent only when the song has them (the backend refuses `null`). A 403
  /// (*You do not have editor permissions for this licensed playlist.*) is an `ApiException`
  /// with the sentence of the backend. The backend does not refuse a song that is there
  /// already.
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

  /// Takes a song out of a playlist: `DELETE playlists/{id}/tracks/{rowId}/` (the id of the
  /// row, not the `track_id` of Deezer). A row that is not there any more is a 404 (an
  /// `ApiException`, kind `notFound`); a 403 is the same as for [addTrack].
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

  /// Puts a person in the playlist with a role: `POST playlists/{id}/members/` with
  /// `{user_id, role}` (`EDITOR` or `VIEWER`). Only the owner may. The backend answers a
  /// sentence only, so the caller reads the people again. A person who is in already takes
  /// the new role (the same call does both). A 403 (*Only the playlist creator can invite
  /// members.*), a 404 (the person does not exist) and a 400 (*The owner is already in the
  /// playlist.*) are an `ApiException` with the sentence of the backend.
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

  /// Changes the role of a person of the playlist: `PATCH playlists/{id}/members/{userId}/`
  /// with `{role}` (`EDITOR` or `VIEWER`). Only the owner may; the owner's own role cannot
  /// change. Gives the person with the new role. A 403 and a 400 are an `ApiException` with
  /// the sentence of the backend (*Only the playlist creator can change roles.*).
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

  /// Takes a person out of the playlist: `DELETE playlists/{id}/members/{userId}/`. The
  /// owner may remove anybody but the owner; a member may remove themselves (they leave). A
  /// person who is not there any more is a 404 (an `ApiException`, kind `notFound`).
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

  /// Saves new settings: `PATCH playlists/{id}/` with only what changed (see
  /// [PlaylistChanges]). Gives the playlist as the backend has it now (the backend answers
  /// 200 with it). A bad value (a 400: *This field may not be blank.*) is an `ApiException`
  /// with the sentence of the backend for each field in `fieldErrors`; a 403 and a 404 are
  /// an `ApiException` too.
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

  /// Saves a move: `PUT playlists/{id}/reorder/`. [rowId] is the song that moved;
  /// [previousPosition] and [nextPosition] are the numbers of the songs just above and just
  /// below it after the move (`null` at the top and at the end); [expectedVersion] is the
  /// version of the order that the phone has seen. Gives the new version and the number that
  /// the backend gave to the song. A 409 (somebody saved a move first) is an `ApiException`
  /// of kind `conflict`; a 403 is the same as for [addTrack].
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

  /// Makes a playlist: `POST playlists/`. The user becomes its owner. Gives the new
  /// playlist (the backend answers 201 with it: no songs yet, `my_role` OWNER). A bad
  /// value (a 400: *This field may not be blank.*) is an `ApiException` with the
  /// sentence of the backend for each field in `fieldErrors`.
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

/// The playlist calls, ready for a page to use (on the Dio client of the app, so on the
/// saved server address).
final playlistsRepositoryProvider = Provider<PlaylistsRepository>((ref) {
  return PlaylistsRepository(
    ref.watch(dioProvider),
    cache: ref.watch(offlineCacheProvider),
  );
});
