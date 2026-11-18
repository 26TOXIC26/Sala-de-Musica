import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LinkHealth extends ChangeNotifier {
  final Set<Object> _lost = {};
  bool _disposed = false;

  bool get anyLost => _lost.isNotEmpty;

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

final linkHealthProvider = Provider<LinkHealth>((ref) {
  final health = LinkHealth();
  ref.onDispose(health.dispose);
  return health;
});
