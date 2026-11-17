import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The active theme mode of the app (dark or light mode).
///
/// Starts in dark mode, which matches the original Figma designs.
class ThemeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.dark;

  /// Toggles between dark mode and light mode.
  void toggle() {
    state = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
  }

  /// Sets the theme mode explicitly.
  void setMode(ThemeMode mode) {
    state = mode;
  }
}

/// Provides the active [ThemeMode] and lets screens toggle it.
final themeControllerProvider = NotifierProvider<ThemeController, ThemeMode>(
  ThemeController.new,
);
