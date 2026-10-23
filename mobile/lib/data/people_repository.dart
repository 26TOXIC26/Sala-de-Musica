import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import 'user_profile.dart';

/// The calls about other users: the search of people, and (mini phase 2.16) their
/// profile. A call that fails throws an [ApiException].
class PeopleRepository {
  PeopleRepository(this._dio);

  final Dio _dio;

  /// Looks for users by the start or the middle of their display name or of their
  /// email: `GET users/search/?q=...`. The backend answers at most 20 users, never
  /// the user who is logged in, and nobody for an empty text. A row that is not a
  /// profile is left out.
  ///
  /// Throws an [ApiException] when it fails. An answer that is not a list is an
  /// `unknown` problem.
  Future<List<UserProfile>> search(String query) async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>(
        'users/search/',
        queryParameters: {'q': query.trim()},
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final body = response.data;
    if (body is! List) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return [for (final row in body) ?UserProfile.fromAnswer(row)];
  }
}

/// The people calls, ready for a page to use.
final peopleRepositoryProvider = Provider<PeopleRepository>((ref) {
  return PeopleRepository(ref.watch(dioProvider));
});
