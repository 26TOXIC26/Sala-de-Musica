import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import 'user_profile.dart';

/// The calls about other users: the search of people, and their profile. A call
/// that fails throws an [ApiException].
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

  /// Reads the profile of one user: `GET users/{id}/`. The backend cuts what the
  /// user may not read: a stranger gets the public part, a friend also gets
  /// `friends_only_bio` (see [UserProfile.friendsOnlyBio]).
  ///
  /// Throws an [ApiException] when it fails: `notFound` (404) for an id that does
  /// not exist. An answer that is not a profile is an `unknown` problem.
  Future<UserProfile> fetchProfile(String userId) async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>(
        'users/${Uri.encodeComponent(userId)}/',
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final profile = UserProfile.fromAnswer(response.data);
    if (profile == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return profile;
  }
}

/// The people calls, ready for a page to use.
final peopleRepositoryProvider = Provider<PeopleRepository>((ref) {
  return PeopleRepository(ref.watch(dioProvider));
});

/// The profile of another user, for a page to watch
/// (`ref.watch(otherProfileProvider(id))`).
///
/// It is read each time that the page opens (`autoDispose`: nothing stays in
/// memory when the page is closed), because it changes when the two users become
/// friends. `retry: null`: a provider that fails is not built again by itself (see
/// `myProfileProvider`).
final otherProfileProvider = FutureProvider.autoDispose
    .family<UserProfile, String>(
      (ref, userId) => ref.watch(peopleRepositoryProvider).fetchProfile(userId),
      retry: (retryCount, error) => null,
    );
