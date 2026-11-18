import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/clock/clock.dart';
import '../core/config/server_address_provider.dart';
import 'pending_change.dart';

const String pendingQueueKey = 'offline.queue';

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

  String newId() =>
      '${ref.read(clockProvider)().microsecondsSinceEpoch}-${_serial++}';

  Future<void> add(PendingChange change) => _set([...state, change]);

  Future<void> remove(String id) => _set([
    for (final change in state)
      if (change.id != id) change,
  ]);

  Future<void> removeWhere(bool Function(PendingChange change) test) => _set([
    for (final change in state)
      if (!test(change)) change,
  ]);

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
    } catch (_) {}
  }
}

final pendingQueueProvider =
    NotifierProvider<PendingQueue, List<PendingChange>>(PendingQueue.new);
