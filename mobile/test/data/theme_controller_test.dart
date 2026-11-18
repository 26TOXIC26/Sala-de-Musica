import 'package:app/data/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/recording_action_log.dart';

void main() {
  test('themeController starts in dark mode', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(themeControllerProvider), ThemeMode.dark);
  });

  test('toggle switches between dark and light mode', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(themeControllerProvider.notifier).toggle();
    expect(container.read(themeControllerProvider), ThemeMode.light);

    container.read(themeControllerProvider.notifier).toggle();
    expect(container.read(themeControllerProvider), ThemeMode.dark);
  });

  test('setMode explicitly sets theme mode', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(themeControllerProvider.notifier).setMode(ThemeMode.light);
    expect(container.read(themeControllerProvider), ThemeMode.light);

    container.read(themeControllerProvider.notifier).setMode(ThemeMode.dark);
    expect(container.read(themeControllerProvider), ThemeMode.dark);
  });

  group('a change of the look is written in the log of the backend', () {
    (ProviderContainer, RecordingActionLog) start() {
      final log = RecordingActionLog();
      final container = ProviderContainer(overrides: [log.asOverride]);
      addTearDown(container.dispose);
      return (container, log);
    }

    test('setMode logs the new look', () {
      final (container, log) = start();

      container.read(themeControllerProvider.notifier).setMode(ThemeMode.light);
      container
          .read(themeControllerProvider.notifier)
          .setMode(ThemeMode.system);

      expect(log.names, ['settings.theme', 'settings.theme']);
      expect(log.actions.map((action) => action.detail), ['light', 'system']);
    });

    test('toggle logs it too', () {
      final (container, log) = start();

      container.read(themeControllerProvider.notifier).toggle();

      expect(log.actions.single, (action: 'settings.theme', detail: 'light'));
    });

    test('the same look again is no change, and no log', () {
      final (container, log) = start();

      container.read(themeControllerProvider.notifier).setMode(ThemeMode.dark);

      expect(container.read(themeControllerProvider), ThemeMode.dark);
      expect(log.actions, isEmpty);
    });
  });
}
