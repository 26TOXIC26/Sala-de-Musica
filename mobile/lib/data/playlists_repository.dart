import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import 'playlist.dart';

/// The calls about playlists. Like [EventsRepository], a page does not talk to Dio: it
/// asks this class, and a call that fails throws an `ApiException`.
class PlaylistsRepository {
  PlaylistsRepository(this._dio);

  final Dio _dio;

  /// Loads the playlists that the user can see: `GET playlists/` (the public ones, the
  /// ones that the user made, and the ones that the user is a member of). The backend
  /// answers a plain list, with no pages, and every playlist has its songs.
  Future<List<Playlist>> fetchPlaylists() async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>('playlists/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final body = response.data;
    if (body is! List) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return [for (final row in body) ?Playlist.fromAnswer(row)];
  }
}

/// The playlist calls, ready for a page to use (on the Dio client of the app, so on the
/// saved server address).
final playlistsRepositoryProvider = Provider<PlaylistsRepository>((ref) {
  return PlaylistsRepository(ref.watch(dioProvider));
});
