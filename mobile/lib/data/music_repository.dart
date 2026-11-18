import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import 'track.dart';

class MusicRepository {
  MusicRepository(this._dio);

  final Dio _dio;

  static const searchLimit = 20;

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

final musicRepositoryProvider = Provider<MusicRepository>((ref) {
  return MusicRepository(ref.watch(dioProvider));
});
