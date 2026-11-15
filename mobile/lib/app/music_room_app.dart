import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/device_link.dart';
import '../data/theme_controller.dart';
import '../shared/widgets/phone_column.dart';
import '../shared/widgets/reconnecting_pill.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

/// The biggest widget: it holds the whole app.
///
/// A *widget* is one piece of the screen (a text, a button, a whole page).
/// Widgets sit inside other widgets, like boxes in boxes.
/// `ConsumerWidget` is a widget that can read providers (the boxes of values of
/// Riverpod) through `ref`. Here it reads the router, which remembers on which
/// page you are.
class MusicRoomApp extends ConsumerWidget {
  const MusicRoomApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // `build` says what this widget looks like. Flutter calls it for us.
    // The router is made once, by its provider. (If `build` made a new one each
    // time, the app would jump back to the first page every time it is rebuilt.)
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeControllerProvider);

    // The player socket of this device runs while the app runs (mini phase 7.5): a
    // friend who got this device can play and pause its music. Only listened to: its
    // status does not draw the app again.
    ref.listen(deviceLinkProvider, (previous, next) {});

    // `MaterialApp.router` is a `MaterialApp` that asks the router which page to show.
    return MaterialApp.router(
      // The name of the app. Chrome shows it in the browser tab.
      title: 'Music Room',
      // Hide the red "DEBUG" ribbon, so the screen looks like Figma.
      debugShowCheckedModeBanner: false,
      // The look of the whole app: the colors and text styles of Figma.
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      // `builder` wraps every page of the app.
      // On a wide window it puts the pages in a phone-sized column.
      // (`page!` means: we know `page` is not empty here.)
      builder: (context, page) {
        Widget content = ReconnectingLayer(child: page!);
        if (themeMode == ThemeMode.light) {
          content = ColorFiltered(
            colorFilter: const ColorFilter.matrix(
              AppTheme.lightColorFilterMatrix,
            ),
            child: content,
          );
        }
        return PhoneColumn(child: content);
      },
      // Which page goes with which address. See `createRouter`.
      routerConfig: router,
    );
  }
}
