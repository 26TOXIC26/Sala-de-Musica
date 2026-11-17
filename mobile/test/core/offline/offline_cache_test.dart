import 'package:app/core/offline/offline_cache.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

// The saved copy of the backend (bonus VI.4, *Offline Mode*).

void main() {
  final saved = DateTime(2026, 11, 17, 10);

  test(
    'a saved answer comes back as it was, with the time it was saved',
    () async {
      final cache = OfflineCache(await fakePreferences(), now: () => saved);
      await cache.save('playlists', [
        {'id': 'a', 'title': 'One'},
      ]);

      final copy = cache.read('playlists');

      expect(copy, isNotNull);
      expect(copy!.json, [
        {'id': 'a', 'title': 'One'},
      ]);
      expect(copy.savedAt, saved);
    },
  );

  test('there is nothing under a key that was never saved', () async {
    final cache = OfflineCache(await fakePreferences());
    expect(cache.read('playlists'), isNull);
    expect(cache.hasData, isFalse);
  });

  test('a new answer replaces the old one (no obsolete copy stays)', () async {
    final cache = OfflineCache(await fakePreferences(), now: () => saved);
    await cache.save('playlists', ['old']);
    await cache.save('playlists', ['new']);
    expect(cache.read('playlists')!.json, ['new']);
  });

  test('a copy older than a week is not given any more', () async {
    var now = saved;
    final cache = OfflineCache(await fakePreferences(), now: () => now);
    await cache.save('playlists', ['x']);

    now = saved.add(const Duration(days: 7));
    expect(
      cache.read('playlists'),
      isNotNull,
      reason: 'exactly a week is still fine',
    );
    expect(cache.hasData, isTrue);

    now = saved.add(const Duration(days: 7, minutes: 1));
    expect(cache.read('playlists'), isNull);
    expect(cache.hasData, isFalse);
  });

  test('a copy that cannot be read is ignored, not a crash', () async {
    final preferences = await fakePreferences({
      'offline.cache.playlists': 'not json at all',
      'offline.cache.events': '{"savedAt": "never", "data": []}',
      'offline.cache.members': '[1, 2]',
    });
    final cache = OfflineCache(preferences);

    expect(cache.read('playlists'), isNull);
    expect(cache.read('events'), isNull);
    expect(cache.read('members'), isNull);
    expect(cache.hasData, isFalse);
  });

  test('clear forgets every copy and nothing else', () async {
    final preferences = await fakePreferences({
      'server_address': 'http://example.test',
      'offline.queue': '[]',
    });
    final cache = OfflineCache(preferences, now: () => saved);
    await cache.save('playlists', ['x']);
    await cache.save('events.events/', ['y']);

    await cache.clear();

    expect(cache.hasData, isFalse);
    expect(preferences.getString('server_address'), 'http://example.test');
    expect(preferences.getString('offline.queue'), '[]');
  });
}
