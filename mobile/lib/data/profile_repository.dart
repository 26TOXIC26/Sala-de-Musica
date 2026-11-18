import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import '../core/photos/photo_picker.dart';
import 'my_profile.dart';
import 'plan.dart';

class ProfileRepository {
  ProfileRepository(this._dio);

  final Dio _dio;

  Future<MyProfile> fetchMine() async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>('users/me/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final profile = MyProfile.fromAnswer(response.data);
    if (profile == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return profile;
  }

  Future<MyProfile> updateMine(Map<String, Object?> changes) async {
    final Response<Object?> response;
    try {
      response = await _dio.patch<Object?>('users/me/', data: changes);
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final profile = MyProfile.fromAnswer(response.data);
    if (profile == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return profile;
  }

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
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return profile;
  }

  Future<MyProfile> uploadAvatar(PickedPhoto photo) async {
    final form = FormData.fromMap({
      'avatar': MultipartFile.fromBytes(
        photo.bytes,
        filename: photo.fileName.isEmpty ? 'photo.jpg' : photo.fileName,
      ),
    });
    return _profileFrom(
      () => _dio.put<Object?>('users/me/avatar/', data: form),
    );
  }

  Future<MyProfile> removeAvatar() {
    return _profileFrom(() => _dio.delete<Object?>('users/me/avatar/'));
  }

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
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return profile;
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(dioProvider));
});
