import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import '../core/api/client_info.dart';
import 'device.dart';
import 'track.dart';

/// The calls about the devices of the user and the friends who control them (plan.md
/// 5.11). Like the other repositories, a call that fails throws an [ApiException].
class DevicesRepository {
  DevicesRepository(this._dio);

  final Dio _dio;

  /// The devices of the user, with their friends: `GET devices/` (a plain list).
  /// An answer that is not a list is an `unknown` problem.
  Future<List<Device>> fetchMine() async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>('devices/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final body = response.data;
    if (body is! List) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return [for (final row in body) ?Device.fromAnswer(row)];
  }

  /// Registers this device (or updates it): `POST devices/` with the random id that
  /// the app keeps ([clientId]) and what the app says about itself in the logs
  /// ([info]: its name is the model of the device).
  Future<Device> register({
    required String clientId,
    required ClientInfo info,
  }) async {
    final Response<Object?> response;
    try {
      response = await _dio.post<Object?>(
        'devices/',
        data: {
          'client_id': clientId,
          'name': _cut(info.deviceModel, 100),
          'platform': _cut(info.platform, 20),
          'app_version': _cut(info.appVersion, 20),
        },
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final device = Device.fromAnswer(response.data);
    if (device == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return device;
  }

  /// Removes a device of the user and its friends: `DELETE devices/{id}/`.
  Future<void> remove(String deviceId) async {
    try {
      await _dio.delete<Object?>('devices/$deviceId/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  /// Gives the control of a device to a friend, or changes what they may do: `POST
  /// devices/{id}/delegate/`. The backend answers the delegation; 400 (`invalid`)
  /// when the person is not an accepted friend.
  Future<DeviceDelegation> delegate(
    String deviceId, {
    required String friendId,
    required DeviceScope scope,
  }) async {
    final Response<Object?> response;
    try {
      response = await _dio.post<Object?>(
        'devices/$deviceId/delegate/',
        data: {'user_id': friendId, 'scope': scope.apiName},
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final delegation = DeviceDelegation.fromAnswer(response.data);
    if (delegation == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return delegation;
  }

  /// Takes the control of a device back from a friend: `DELETE
  /// devices/{id}/delegate/{friend id}/`.
  Future<void> revoke(String deviceId, {required String friendId}) async {
    try {
      await _dio.delete<Object?>('devices/$deviceId/delegate/$friendId/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  /// The devices that friends gave to the user: `GET devices/shared-with-me/` (a
  /// plain list, with the owner and the scope of each one).
  Future<List<SharedDevice>> fetchShared() async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>('devices/shared-with-me/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    final body = response.data;
    if (body is! List) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return [for (final row in body) ?SharedDevice.fromAnswer(row)];
  }

  /// Sends [action] to a device: `POST devices/{id}/command/` with `play`, `pause`, or
  /// `play_track` and the song [track]. The backend answers 202; 403 when the scope
  /// does not allow it, 409 when the device is not connected (`conflict`).
  Future<void> command(String deviceId, String action, {Track? track}) async {
    try {
      await _dio.post<Object?>(
        'devices/$deviceId/command/',
        data: {'action': action, if (track != null) 'track': trackBody(track)},
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  /// The backend keeps at most [length] letters.
  static String _cut(String text, int length) {
    final trimmed = text.trim();
    return trimmed.substring(0, min(trimmed.length, length));
  }
}

/// The device calls, ready for a page to use (on the Dio client of the app, so on the
/// saved server address).
final devicesRepositoryProvider = Provider<DevicesRepository>((ref) {
  return DevicesRepository(ref.watch(dioProvider));
});
