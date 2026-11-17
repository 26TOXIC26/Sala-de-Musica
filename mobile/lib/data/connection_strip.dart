import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/clock/clock.dart';
import '../core/offline/offline_cache.dart';
import '../core/offline/server_reachability.dart';
import 'offline_sync.dart';
import 'pending_queue.dart';

/// How long the green strip *Back online* stays after the connection is back (and after the last
/// waiting change was sent, when changes were going out).
const Duration backOnlineStays = Duration(seconds: 5);

/// The two looks of the strip at the top of the app (bonus VI.4, *Offline Mode*).
enum StripKind {
  /// Red: the server cannot be reached. It stays until the connection is back.
  offline,

  /// Green: the connection is back. It goes away by itself, [backOnlineStays] later.
  backOnline,
}

/// What the strip says: its look and its one line.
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

/// *The connection is back* (the green strip): the moment the app came back online after a time
/// offline, for [backOnlineStays]. `null`: no green strip.
///
/// - It starts when the first call that is answered follows calls that were not.
/// - It ends [backOnlineStays] later, and, when the waiting changes are going out at that moment,
///   [backOnlineStays] after the last one was sent (the strip tells *sending 2 changes…* meanwhile).
/// - If the connection is lost again it ends at once: the red strip is back.
///
/// The waiting is `waitProvider` (a test finishes it when it wants).
class ReconnectedNotice extends Notifier<DateTime?> {
  /// A number that says which countdown is the current one: an old one does nothing.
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
      // The last waiting change is sent while the strip is up: five more seconds to read what
      // happened.
      if (state != null && was == true && !syncing) _hideLater();
    });
    return null;
  }

  void _hideLater() {
    final mine = ++_countdown;
    unawaited(
      ref.read(waitProvider)(backOnlineStays).then((_) {
        if (!ref.mounted || mine != _countdown) return;
        // Still sending (a long synchronisation): the strip stays, and counts again when it is done.
        if (ref.read(offlineSyncProvider).syncing) return;
        state = null;
      }),
    );
  }
}

final reconnectedNoticeProvider =
    NotifierProvider<ReconnectedNotice, DateTime?>(ReconnectedNotice.new);

String _changes(int count) => '$count ${count == 1 ? 'change' : 'changes'}';

/// What the strip at the top of the app says now, or `null` for no strip (the app is online and
/// nothing was lost a moment ago).
///
/// - **Red**, as long as the app is offline: *You're offline*, and what it means for the user:
///   the changes that wait to be sent, or the saved copy that they are reading.
/// - **Green**, for five seconds after the connection is back: *Back online*, with what the
///   synchronisation did (*sending 2 changes…*, *2 changes synced*, *1 not applied*).
final connectionStripProvider = Provider<StripContent?>((ref) {
  final reachability = ref.watch(serverReachabilityProvider);
  // Both are watched whatever the state is: they must exist before the connection is lost, to see
  // it come back, and the synchronisation of the changes must be alive.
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
  // What the last synchronisation did, if it came after the connection (an old report is not news).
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
