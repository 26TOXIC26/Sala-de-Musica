import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'action_log.dart';

/// The active theme mode of the app (dark or light mode).
///
/// Starts in dark mode, which matches the original Figma designs.
class ThemeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.dark;

  /// Toggles between dark mode and light mode.
  void toggle() {
    setMode(state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
  }

  /// Sets the theme mode explicitly. A change is an action of the user: it is written in the log of the
  /// backend (see [ActionLog]).
  void setMode(ThemeMode mode) {
    if (mode == state) return;
    state = mode;
    ref.read(actionLogProvider).log(ActionNames.theme, detail: mode.name);
  }
}

/// Provides the active [ThemeMode] and lets screens toggle it.
final themeControllerProvider = NotifierProvider<ThemeController, ThemeMode>(
  ThemeController.new,
);
