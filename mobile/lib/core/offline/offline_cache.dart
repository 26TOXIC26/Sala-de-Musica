import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../clock/clock.dart';
import '../config/server_address_provider.dart';

class CachedAnswer {
  const CachedAnswer({required this.json, required this.savedAt});

  final Object? json;

  final DateTime savedAt;
}

class OfflineCache {
  OfflineCache(
    this._preferences, {
    DateTime Function()? now,
    this.maxAge = const Duration(days: 7),
  }) : _now = now ?? DateTime.now;

  final SharedPreferences _preferences;
  final DateTime Function() _now;

  final Duration maxAge;

  static const String prefix = 'offline.cache.';

  Future<void> save(String key, Object? json) async {
    try {
      await _preferences.setString(
        '$prefix$key',
        jsonEncode({'savedAt': _now().toIso8601String(), 'data': json}),
      );
    } catch (_) {}
  }

  CachedAnswer? read(String key) {
    final text = _preferences.getString('$prefix$key');
    if (text == null) return null;
    try {
      final body = jsonDecode(text);
      if (body is! Map) return null;
      final savedAt = DateTime.tryParse('${body['savedAt']}');
      if (savedAt == null) return null;
      if (_now().difference(savedAt) > maxAge) return null;
      return CachedAnswer(json: body['data'], savedAt: savedAt);
    } catch (_) {
      return null;
    }
  }

  bool get hasData {
    for (final key in _preferences.getKeys()) {
      if (key.startsWith(prefix) &&
          read(key.substring(prefix.length)) != null) {
        return true;
      }
    }
    return false;
  }

  Future<void> clear() async {
    for (final key in _preferences.getKeys().toList()) {
      if (key.startsWith(prefix)) await _preferences.remove(key);
    }
  }
}

final offlineCacheProvider = Provider<OfflineCache>((ref) {
  return OfflineCache(
    ref.watch(sharedPreferencesProvider),
    now: ref.watch(clockProvider),
  );
});
