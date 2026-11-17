import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import '../core/photos/photo_picker.dart';
import 'my_profile.dart';
import 'plan.dart';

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
  /// the names of the API (`display_name`, `public_bio`, `friends_only_bio`,
  /// `private_notes`, `music_preferences`). A field that is not in [changes] is
  /// not touched. The email and the picture address cannot be changed here: the
  /// backend ignores them (the picture changes with [uploadAvatar] and
  /// [removeAvatar] only, mini phase 8.8), so the app never sends them.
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

  /// Switches the offer of the user: `POST users/me/plan/` with `{plan}` (bonus VI.3). There is no
  /// payment. Gives the whole profile as the backend has it now, so its `plan` is the new one. A
  /// problem is an [ApiException] of the same kinds as for [fetchMine].
  Future<MyProfile> changePlan(Plan plan) async {
    final Response<Object?> response;
    try {
      response = await _dio.post<Object?>(
        'users/me/plan/',
        data: {'plan': plan.apiName},
      );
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

  /// Sends a new profile photo: `PUT users/me/avatar/`, a form with the file in the field
  /// `avatar`. The backend checks that it is a picture (a JPEG, PNG, WebP or GIF of 5 MB
  /// at most), draws it again as a square and keeps it; the old photo is deleted.
  ///
  /// Gives the whole profile as the backend has it now: its `avatarUrl` is the address of
  /// the new photo. A refusal is an [ApiException] `invalid` (400) with the sentence of the
  /// backend in `fieldErrors['avatar']` (*This file is not a picture...*); the other kinds
  /// are the same as for [fetchMine].
  Future<MyProfile> uploadAvatar(PickedPhoto photo) async {
    final form = FormData.fromMap({
      'avatar': MultipartFile.fromBytes(
        photo.bytes,
        // A phone can give no name at all. The backend does not look at the name.
        filename: photo.fileName.isEmpty ? 'photo.jpg' : photo.fileName,
      ),
    });
    return _profileFrom(
      () => _dio.put<Object?>('users/me/avatar/', data: form),
    );
  }

  /// Removes the profile photo: `DELETE users/me/avatar/`. Gives the whole profile (with no
  /// `avatarUrl`). The problems are the ones of [fetchMine].
  Future<MyProfile> removeAvatar() {
    return _profileFrom(() => _dio.delete<Object?>('users/me/avatar/'));
  }

  /// Makes one call that answers with the profile, and reads the answer.
  Future<MyProfile> _profileFrom(
    Future<Response<Object?>> Function() call,
  ) async {
    final Response<Object?> response;
    try {
      response = await call();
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
