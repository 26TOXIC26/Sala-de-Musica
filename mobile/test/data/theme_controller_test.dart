import 'package:app/data/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
