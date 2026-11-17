import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../clock/clock.dart';
import '../config/server_address_provider.dart';

/// One answer of the backend that the phone saved, with the moment it was saved.
class CachedAnswer {
  const CachedAnswer({required this.json, required this.savedAt});

  /// The answer as the backend sent it (a list or a map of JSON).
  final Object? json;

  /// When the phone saved it.
  final DateTime savedAt;
}

/// The saved copy of what the backend last said (bonus VI.4, *Offline Mode*): the playlists
/// with their songs, and the events. A call that cannot reach the server answers with this
/// copy, so the user can still read the Library and the events in a tunnel or on a plane.
///
/// - **One copy for one login.** The copy is dropped at log out ([clear]), so a second user of
///   the same phone never sees the private playlists of the first one.
/// - **Obsolete data.** Every answer of the backend replaces the copy of its address, and a
///   copy older than [maxAge] is not given any more (a week old playlist is more likely to
///   mislead than to help). The page then says *Can't reach the server*, as before.
/// - What is saved is the answer **as the backend sent it**, so the app reads it with the
///   same code as an answer that just arrived (no second format to keep in step).
class OfflineCache {
  OfflineCache(
    this._preferences, {
    DateTime Function()? now,
    this.maxAge = const Duration(days: 7),
  }) : _now = now ?? DateTime.now;

  final SharedPreferences _preferences;
  final DateTime Function() _now;

  /// How old a copy may be and still be given.
  final Duration maxAge;

  /// Every key of the cache starts with this (the pending changes use `offline.queue`, which
  /// does not expire: a change that waits for the network is worth more than a copy).
  static const String prefix = 'offline.cache.';

  /// Saves [json] (what a call answered) under [key]. A problem of the phone (no room left)
  /// is not told: the app works without a copy.
  Future<void> save(String key, Object? json) async {
    try {
      await _preferences.setString(
        '$prefix$key',
        jsonEncode({'savedAt': _now().toIso8601String(), 'data': json}),
      );
    } catch (_) {
      // No copy this time.
    }
  }

  /// The copy under [key], or `null` when there is none, when it is older than [maxAge], or
  /// when it cannot be read.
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

  /// Does the phone have a copy that can still be shown? (The page *Can't reach the server*
  /// offers *Continue offline* only then.)
  bool get hasData {
    for (final key in _preferences.getKeys()) {
      if (key.startsWith(prefix) &&
          read(key.substring(prefix.length)) != null) {
        return true;
      }
    }
    return false;
  }

  /// Forgets every copy (log out).
  Future<void> clear() async {
    for (final key in _preferences.getKeys().toList()) {
      if (key.startsWith(prefix)) await _preferences.remove(key);
    }
  }
}

/// The cache of the app. It needs the place where the phone saves small things
/// (`sharedPreferencesProvider`), like the server address does.
final offlineCacheProvider = Provider<OfflineCache>((ref) {
  return OfflineCache(
    ref.watch(sharedPreferencesProvider),
    now: ref.watch(clockProvider),
  );
});
