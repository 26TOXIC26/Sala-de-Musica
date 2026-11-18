import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import '../core/api/client_info.dart';
import 'device.dart';
import 'track.dart';

class DevicesRepository {
  DevicesRepository(this._dio);

  final Dio _dio;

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

  Future<void> remove(String deviceId) async {
    try {
      await _dio.delete<Object?>('devices/$deviceId/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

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

  Future<void> revoke(String deviceId, {required String friendId}) async {
    try {
      await _dio.delete<Object?>('devices/$deviceId/delegate/$friendId/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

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

  static String _cut(String text, int length) {
    final trimmed = text.trim();
    return trimmed.substring(0, min(trimmed.length, length));
  }
}

final devicesRepositoryProvider = Provider<DevicesRepository>((ref) {
  return DevicesRepository(ref.watch(dioProvider));
});
