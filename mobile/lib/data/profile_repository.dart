import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import 'my_profile.dart';

/// The calls of the profile of the user who is logged in. Like [AuthRepository],
/// a page does not talk to Dio itself: it asks this class, and a call that fails
/// throws an [ApiException].
class ProfileRepository {
  ProfileRepository(this._dio);

  final Dio _dio;

  /// Loads the profile: `GET users/me/`. The call needs the access token (the
  /// `AuthInterceptor` puts it, and renews an old one on the way).
  ///
  /// Throws an [ApiException] when it fails: `unauthorized` (401) says that the
  /// login is dead, the other kinds (`noNetwork`, `timeout`, `server`) say that
  /// the backend could not be reached or has a problem. An answer that is not a
  /// profile is an `unknown` problem.
  Future<MyProfile> fetchMine() async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>('users/me/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final profile = MyProfile.fromAnswer(response.data);
    if (profile == null) {
      // The backend said "yes" but sent something that is not a profile.
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return profile;
  }

  /// Saves changes: `PATCH users/me/` with only the fields of [changes], under
  /// the names of the API (`display_name`, `avatar_url`, `public_bio`,
  /// `friends_only_bio`, `private_notes`, `music_preferences`). A field that is
  /// not in [changes] is not touched. The email cannot be changed: the backend
  /// ignores it, so the app never sends it.
  ///
  /// Gives the whole profile as the backend has it now (the same answer as
  /// [fetchMine]). A problem is an [ApiException]: `invalid` (400) has the
  /// message of each field in `fieldErrors` (`{'display_name': 'This field may
  /// not be blank.'}`); the other kinds are the same as for [fetchMine].
  Future<MyProfile> updateMine(Map<String, Object?> changes) async {
    final Response<Object?> response;
    try {
      response = await _dio.patch<Object?>('users/me/', data: changes);
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final profile = MyProfile.fromAnswer(response.data);
    if (profile == null) {
      // The backend said "yes" but sent something that is not a profile.
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return profile;
  }
}

/// The profile calls, ready for a page to use.
///
/// It uses the Dio client of the app, so it talks to the saved server address.
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(dioProvider));
});
