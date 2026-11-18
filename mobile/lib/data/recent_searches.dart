import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/server_address_provider.dart';

const recentSearchesKey = 'recent_track_searches';

const recentSearchesMax = 5;

class RecentSearchesNotifier extends Notifier<List<String>> {
  @override
  List<String> build() {
    final saved = ref
        .read(sharedPreferencesProvider)
        .getStringList(recentSearchesKey);
    return [
      for (final text in saved ?? const <String>[])
        if (text.trim().isNotEmpty) text.trim(),
    ].take(recentSearchesMax).toList();
  }

  Future<void> add(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final next = [
      clean,
      for (final old in state)
        if (old.toLowerCase() != clean.toLowerCase()) old,
    ].take(recentSearchesMax).toList();
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setStringList(recentSearchesKey, next);
  }

  Future<void> clear() async {
    state = const [];
    await ref.read(sharedPreferencesProvider).remove(recentSearchesKey);
  }
}

final recentSearchesProvider =
    NotifierProvider<RecentSearchesNotifier, List<String>>(
      RecentSearchesNotifier.new,
    );
