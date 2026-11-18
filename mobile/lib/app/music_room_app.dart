import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/action_log.dart';
import '../data/device_link.dart';
import '../data/theme_controller.dart';
import '../shared/widgets/connection_strip.dart';
import '../shared/widgets/reconnecting_pill.dart';
import '../shared/widgets/sync_problems_card.dart';
import 'connection_strip_layer.dart';
import 'router/app_router.dart';
import 'theme/app_colors.dart';
import 'theme/app_layout.dart';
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
    // The opening of the app is an action too: it is written once in the log of the backend, with the
    // platform, the device and the version of the app (see `ActionLog`).
    ref.listen(appOpenLogProvider, (previous, next) {});

    // `MaterialApp.router` is a `MaterialApp` that asks the router which page to show.
    return MaterialApp.router(
      // The name of the app. Chrome shows it in the browser tab.
      title: 'Sala de Musica',
      // The color of the app for the system: the bar of a browser and the card
      // of the app among the open apps (the page color, like web/index.html).
      color: AppColors.backgroundPage,
      // Hide the red "DEBUG" ribbon, so the screen looks like Figma.
      debugShowCheckedModeBanner: false,
      // The look of the whole app: the colors and text styles of Figma.
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      // No slow change between the two themes. The filter of light mode (below) comes at
      // once, and a picture turns its colors back by looking at the brightness of the
      // theme (`PreserveImageColors`): if the theme changed slowly, the pictures would show
      // turned colors for the first moments of the change.
      themeAnimationDuration: Duration.zero,
      // `builder` wraps every page of the app. The pages fill the window at
      // every size: each one adapts its layout to the room that it has (bonus
      // VI.1, see `WindowSize`). (`page!` means: we know `page` is not empty.)
      builder: (context, page) {
        // Over the pages: the strip that says whether the server can be reached (red *You're
        // offline*, green *Back online*; it pushes the pages away), the card of the changes that
        // the server refused, and the pill *Reconnecting…* of a lost live link. (The card also
        // keeps the synchronisation of the offline changes alive.)
        Widget content = ConnectionStripLayer(
          // On a phone the strip is at the bottom (the top is for the header of the page); on a wide
          // window it is a small header at the top.
          edge: WindowSize.of(context).isCompact
              ? StripEdge.bottom
              : StripEdge.top,
          child: SyncProblemsLayer(child: ReconnectingLayer(child: page!)),
        );
        // A short message (a snack bar) floats over the bottom of the window. On a
        // phone it takes the width of the screen; on a wide window it keeps the
        // width of a sheet, in the middle.
        if (!WindowSize.of(context).isCompact) {
          final theme = Theme.of(context);
          content = Theme(
            data: theme.copyWith(
              snackBarTheme: theme.snackBarTheme.copyWith(
                width: AppLayout.sheetMaxWidth,
              ),
            ),
            child: content,
          );
        }
        if (themeMode == ThemeMode.light) {
          content = ColorFiltered(
            colorFilter: const ColorFilter.matrix(
              AppTheme.lightColorFilterMatrix,
            ),
            child: content,
          );
        }
        return content;
      },
      // Which page goes with which address. See `createRouter`.
      routerConfig: router,
    );
  }
}
