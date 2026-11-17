import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/clock/clock.dart';
import '../core/config/server_address_provider.dart';
import 'pending_change.dart';

/// The name under which the waiting changes are saved on the phone. It does **not** start with
/// `offline.cache.`: the copy of the backend expires, a change that waits for the network does
/// not (the user did it, and it is theirs).
const String pendingQueueKey = 'offline.queue';

/// The changes that the user made offline and that the server does not have yet, oldest
/// first (bonus VI.4, *Offline Mode*). They are saved on the phone at every change, so they
/// survive a closed app, and `OfflineSync` sends them when the server can be reached.
class PendingQueue extends Notifier<List<PendingChange>> {
  int _serial = 0;

  @override
  List<PendingChange> build() {
    final text = ref.read(sharedPreferencesProvider).getString(pendingQueueKey);
    if (text == null) return const [];
    try {
      final rows = jsonDecode(text);
      if (rows is! List) return const [];
      return [for (final row in rows) ?PendingChange.fromJson(row)];
    } catch (_) {
      return const [];
    }
  }

  /// A new key for a change: the time, and a number for two changes in the same moment.
  String newId() =>
      '${ref.read(clockProvider)().microsecondsSinceEpoch}-${_serial++}';

  /// Puts a change at the end of the queue.
  Future<void> add(PendingChange change) => _set([...state, change]);

  /// Takes the change with this key out (it was sent, refused, or cancelled).
  Future<void> remove(String id) => _set([
    for (final change in state)
      if (change.id != id) change,
  ]);

  /// Takes out every change for which [test] is `true`.
  Future<void> removeWhere(bool Function(PendingChange change) test) => _set([
    for (final change in state)
      if (!test(change)) change,
  ]);

  /// Forgets everything (log out).
  Future<void> clear() => _set(const []);

  Future<void> _set(List<PendingChange> changes) async {
    state = List.unmodifiable(changes);
    final preferences = ref.read(sharedPreferencesProvider);
    try {
      if (changes.isEmpty) {
        await preferences.remove(pendingQueueKey);
      } else {
        await preferences.setString(
          pendingQueueKey,
          jsonEncode([for (final change in changes) change.toJson()]),
        );
      }
    } catch (_) {
      // The queue still works in memory; it is only lost if the app closes now.
    }
  }
}

/// The waiting changes, for a page to watch.
final pendingQueueProvider =
    NotifierProvider<PendingQueue, List<PendingChange>>(PendingQueue.new);
