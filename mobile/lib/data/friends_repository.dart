import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import 'friendship.dart';

/// The calls about friends. Like [ProfileRepository], a page does not talk to Dio:
/// it asks this class, and a call that fails throws an [ApiException].
class FriendsRepository {
  FriendsRepository(this._dio);

  final Dio _dio;

  /// Loads every friendship of the user: `GET users/friendships/` (the backend
  /// answers a plain list, with all the statuses and no pages). [myId] is the id of
  /// the user who is logged in: it tells which side of each row is the other
  /// person. A row that is not a friendship of this user is left out.
  ///
  /// Throws an [ApiException] when it fails, like `fetchMine`. An answer that is
  /// not a list is an `unknown` problem.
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

  /// Answers a request that somebody sent to the user: `POST
  /// users/friendships/{id}/accept/` or `.../reject/`. Only the receiver of the
  /// request can do it (the backend answers 403 for the sender). Throws an
  /// [ApiException] when it fails.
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

  /// Asks a person to be a friend: `POST users/friendships/` with `{receiver:
  /// id}`. The backend makes a `PENDING` request and answers it (a row, like the
  /// ones of [fetchFriendships]); [myId] says which side is the other person.
  /// Throws an [ApiException] when it fails: `invalid` (400) when a request to
  /// this person already exists.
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

/// The friend calls, ready for a page to use (on the Dio client of the app, so on
/// the saved server address).
final friendsRepositoryProvider = Provider<FriendsRepository>((ref) {
  return FriendsRepository(ref.watch(dioProvider));
});
