import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Which live links (sockets) of the app are lost now, for the one *Reconnecting…* pill
/// of the app (`ReconnectingLayer`, mini phase 6.5).
///
/// Each `SocketLink` tells it when it is lost (it waits to try again) and when it is live
/// again or stopped. The pill shows while at least one link is lost.
///
/// It tells its listeners a moment later (a microtask): a link can stop while the pages are
/// built or closed, and a widget must not be rebuilt in the middle of that.
class LinkHealth extends ChangeNotifier {
  final Set<Object> _lost = {};
  bool _disposed = false;

  /// Is a link lost now?
  bool get anyLost => _lost.isNotEmpty;

  /// [link] is lost ([lost] is `true`), or live or stopped (`false`).
  void report(Object link, {required bool lost}) {
    final changed = lost ? _lost.add(link) : _lost.remove(link);
    if (!changed) return;
    scheduleMicrotask(() {
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// The [LinkHealth] of the app.
final linkHealthProvider = Provider<LinkHealth>((ref) {
  final health = LinkHealth();
  ref.onDispose(health.dispose);
  return health;
});
