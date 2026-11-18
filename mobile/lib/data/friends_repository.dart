import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import 'friendship.dart';

class FriendsRepository {
  FriendsRepository(this._dio);

  final Dio _dio;

  Future<List<Friendship>> fetchFriendships({required String myId}) async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>('users/friendships/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final body = response.data;
    if (body is! List) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return [for (final row in body) ?Friendship.fromAnswer(row, myId: myId)];
  }

  Future<void> answerRequest(
    String friendshipId, {
    required bool accept,
  }) async {
    try {
      await _dio.post<Object?>(
        'users/friendships/$friendshipId/${accept ? 'accept' : 'reject'}/',
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  Future<Friendship> sendRequest(
    String personId, {
    required String myId,
  }) async {
    final Response<Object?> response;
    try {
      response = await _dio.post<Object?>(
        'users/friendships/',
        data: {'receiver': personId},
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final friendship = Friendship.fromAnswer(response.data, myId: myId);
    if (friendship == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return friendship;
  }
}

final friendsRepositoryProvider = Provider<FriendsRepository>((ref) {
  return FriendsRepository(ref.watch(dioProvider));
});
