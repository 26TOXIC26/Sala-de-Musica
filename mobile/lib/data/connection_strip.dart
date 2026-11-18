import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/clock/clock.dart';
import '../core/offline/offline_cache.dart';
import '../core/offline/server_reachability.dart';
import 'offline_sync.dart';
import 'pending_queue.dart';

const Duration backOnlineStays = Duration(seconds: 5);

enum StripKind { offline, backOnline }

@immutable
class StripContent {
  const StripContent(this.kind, this.message);

  final StripKind kind;
  final String message;

  bool get offline => kind == StripKind.offline;

  @override
  bool operator ==(Object other) =>
      other is StripContent && other.kind == kind && other.message == message;

  @override
  int get hashCode => Object.hash(kind, message);
}

class ReconnectedNotice extends Notifier<DateTime?> {
  int _countdown = 0;

  @override
  DateTime? build() {
    ref.listen<Reachability>(serverReachabilityProvider, (previous, next) {
      if (next.offline) {
        _countdown++;
        state = null;
      } else if (previous != null && previous.offline) {
        state = ref.read(clockProvider)();
        _hideLater();
      }
    });
    ref.listen<bool>(offlineSyncProvider.select((sync) => sync.syncing), (
      was,
      syncing,
    ) {
      if (state != null && was == true && !syncing) _hideLater();
    });
    return null;
  }

  void _hideLater() {
    final mine = ++_countdown;
    unawaited(
      ref.read(waitProvider)(backOnlineStays).then((_) {
        if (!ref.mounted || mine != _countdown) return;
        if (ref.read(offlineSyncProvider).syncing) return;
        state = null;
      }),
    );
  }
}

final reconnectedNoticeProvider =
    NotifierProvider<ReconnectedNotice, DateTime?>(ReconnectedNotice.new);

String _changes(int count) => '$count ${count == 1 ? 'change' : 'changes'}';

final connectionStripProvider = Provider<StripContent?>((ref) {
  final reachability = ref.watch(serverReachabilityProvider);
  final reconnectedAt = ref.watch(reconnectedNoticeProvider);
  final sync = ref.watch(offlineSyncProvider);
  final waiting = ref.watch(
    pendingQueueProvider.select((queue) => queue.length),
  );

  if (reachability.offline) {
    final String detail;
    if (waiting > 0) {
      detail = ' · ${_changes(waiting)} waiting to sync';
    } else if (ref.watch(offlineCacheProvider).hasData) {
      detail = ' · showing saved data';
    } else {
      detail = '';
    }
    return StripContent(StripKind.offline, "You're offline$detail");
  }

  if (reconnectedAt == null) return null;
  final report = sync.report;
  final fresh = report != null && !report.at.isBefore(reconnectedAt);
  final String detail;
  if (sync.syncing) {
    detail = ' · sending ${_changes(waiting)}…';
  } else if (fresh && !report.clean) {
    detail = report.sent > 0
        ? ' · ${report.sent} synced, ${report.problems.length} not applied'
        : ' · ${report.problems.length} not applied';
  } else if (fresh && report.sent > 0) {
    detail = ' · ${_changes(report.sent)} synced';
  } else {
    detail = '';
  }
  return StripContent(StripKind.backOnline, 'Back online$detail');
});
