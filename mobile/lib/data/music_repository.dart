import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import 'track.dart';

/// The calls about songs. A call that fails throws an [ApiException].
class MusicRepository {
  MusicRepository(this._dio);

  final Dio _dio;

  /// How many songs a search asks for.
  static const searchLimit = 20;

  /// Looks for songs: `GET music/search/?q=...&limit=20`. The backend asks Deezer
  /// and gives the songs with a cover and a link to a 30 second preview. A text
  /// with nothing in it gives no call and an empty list (the backend does the same).
  ///
  /// Throws an [ApiException] when it fails. An answer that is not a list is an
  /// `unknown` problem; a row that is not a song is left out.
  ///
  /// When Deezer itself cannot be reached, the backend answers `503` with a
  /// sentence (*The music service is not available.*; gap G22, fixed): it comes
  /// here as an [ApiException], like any other problem.
  Future<List<Track>> search(String query, {int limit = searchLimit}) async {
    final text = query.trim();
    if (text.isEmpty) return const [];
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>(
        'music/search/',
        queryParameters: {'q': text, 'limit': limit},
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final body = response.data;
    if (body is! List) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return [for (final row in body) ?Track.fromAnswer(row)];
  }

  /// Fetches a fresh 30-second audio preview URL for a track: `GET music/tracks/{trackId}/preview/`.
  Future<String?> fetchPreview(String trackId) async {
    final id = trackId.trim();
    if (id.isEmpty) return null;
    try {
      final response = await _dio.get<Object?>('music/tracks/$id/preview/');
      final data = response.data;
      if (data is Map) {
        final preview = data['preview_audio_url'];
        if (preview is String && preview.trim().isNotEmpty) {
          return preview.trim();
        }
      }
    } catch (_) {}
    return null;
  }
}

/// The music calls, ready for a page to use.
final musicRepositoryProvider = Provider<MusicRepository>((ref) {
  return MusicRepository(ref.watch(dioProvider));
});
