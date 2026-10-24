import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/recent_searches.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_app.dart';

// The recent searches of the track search (mini phase 3.2): newest first, saved on the
// device, at most 5, the same text only once.

Future<(ProviderContainer, SharedPreferences)> _start([
  Map<String, Object> saved = const {},
]) async {
  final preferences = await fakePreferences(saved);
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
  );
  addTearDown(container.dispose);
  return (container, preferences);
}

void main() {
  test('the searches are saved under a name that must not change (an update of the '
      'app keeps the searches of the user)', () {
    expect(recentSearchesKey, 'recent_track_searches');
    expect(recentSearchesMax, 5);
  });

  test('nothing saved: an empty list', () async {
    final (container, _) = await _start();

    expect(container.read(recentSearchesProvider), isEmpty);
  });

  test('the saved list is read, in its order', () async {
    final (container, _) = await _start({
      recentSearchesKey: ['Daft Punk', 'M83'],
    });

    expect(container.read(recentSearchesProvider), ['Daft Punk', 'M83']);
  });

  test('a saved list with empty or blank texts keeps only the real ones, '
      'without the spaces', () async {
    final (container, _) = await _start({
      recentSearchesKey: ['', ' a ', '   ', 'b'],
    });

    expect(container.read(recentSearchesProvider), ['a', 'b']);
  });

  test('a saved list that is too long is cut to 5', () async {
    final (container, _) = await _start({
      recentSearchesKey: ['1', '2', '3', '4', '5', '6', '7'],
    });

    expect(container.read(recentSearchesProvider), ['1', '2', '3', '4', '5']);
  });

  test('add puts the text first and saves it on the device', () async {
    final (container, preferences) = await _start({
      recentSearchesKey: ['M83'],
    });

    await container.read(recentSearchesProvider.notifier).add('Daft Punk');

    expect(container.read(recentSearchesProvider), ['Daft Punk', 'M83']);
    expect(preferences.getStringList(recentSearchesKey), ['Daft Punk', 'M83']);
  });

  test('the spaces around the text are cut', () async {
    final (container, _) = await _start();

    await container.read(recentSearchesProvider.notifier).add('  Daft Punk ');

    expect(container.read(recentSearchesProvider), ['Daft Punk']);
  });

  test('an empty text (or only spaces) is not saved', () async {
    final (container, preferences) = await _start();
    final notifier = container.read(recentSearchesProvider.notifier);

    await notifier.add('');
    await notifier.add('   ');

    expect(container.read(recentSearchesProvider), isEmpty);
    expect(preferences.getStringList(recentSearchesKey), isNull);
  });

  test('the same text again (any case) moves to the first place, and is '
      'there once, as it was just written', () async {
    final (container, _) = await _start({
      recentSearchesKey: ['M83', 'daft punk', 'Tame Impala'],
    });

    await container.read(recentSearchesProvider.notifier).add('Daft Punk');

    expect(container.read(recentSearchesProvider), [
      'Daft Punk',
      'M83',
      'Tame Impala',
    ]);
  });

  test('only the last 5 stay: the oldest goes', () async {
    final (container, preferences) = await _start({
      recentSearchesKey: ['a', 'b', 'c', 'd', 'e'],
    });

    await container.read(recentSearchesProvider.notifier).add('f');

    expect(container.read(recentSearchesProvider), ['f', 'a', 'b', 'c', 'd']);
    expect(preferences.getStringList(recentSearchesKey), [
      'f',
      'a',
      'b',
      'c',
      'd',
    ]);
  });

  test('clear forgets everything, also on the device', () async {
    final (container, preferences) = await _start({
      recentSearchesKey: ['a', 'b'],
    });

    await container.read(recentSearchesProvider.notifier).clear();

    expect(container.read(recentSearchesProvider), isEmpty);
    expect(preferences.getStringList(recentSearchesKey), isNull);
  });

  test(
    'a second start of the app (the same device) finds the searches',
    () async {
      final (first, preferences) = await _start();
      await first.read(recentSearchesProvider.notifier).add('Daft Punk');
      await first.read(recentSearchesProvider.notifier).add('M83');

      final second = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
      );
      addTearDown(second.dispose);

      expect(second.read(recentSearchesProvider), ['M83', 'Daft Punk']);
    },
  );
}
