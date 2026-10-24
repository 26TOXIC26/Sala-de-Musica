import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/server_address_provider.dart';

/// The key under which the recent searches are saved on the device.
const recentSearchesKey = 'recent_track_searches';

/// How many recent searches the app keeps.
const recentSearchesMax = 5;

/// The last searches of the track search, newest first, saved on the device (they
/// are still there after the app is closed). They are for the device, not for one
/// user: a log out does not clear them.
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

  /// Puts [text] first. The spaces around it are cut; the same text (the case does
  /// not matter) moves to the first place instead of being there twice; only the
  /// last [recentSearchesMax] stay. An empty text is not saved.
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

  /// Forgets all of them.
  Future<void> clear() async {
    state = const [];
    await ref.read(sharedPreferencesProvider).remove(recentSearchesKey);
  }
}

/// The recent searches, for a page to watch.
final recentSearchesProvider =
    NotifierProvider<RecentSearchesNotifier, List<String>>(
      RecentSearchesNotifier.new,
    );
