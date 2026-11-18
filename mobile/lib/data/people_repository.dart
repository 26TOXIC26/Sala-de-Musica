import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import 'user_profile.dart';

class PeopleRepository {
  PeopleRepository(this._dio);

  final Dio _dio;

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

final peopleRepositoryProvider = Provider<PeopleRepository>((ref) {
  return PeopleRepository(ref.watch(dioProvider));
});

final otherProfileProvider = FutureProvider.autoDispose
    .family<UserProfile, String>(
      (ref, userId) => ref.watch(peopleRepositoryProvider).fetchProfile(userId),
      retry: (retryCount, error) => null,
    );
