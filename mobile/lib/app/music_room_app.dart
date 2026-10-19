import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../shared/widgets/phone_column.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

/// The biggest widget: it holds the whole app.
///
/// A *widget* is one piece of the screen (a text, a button, a whole page).
/// Widgets sit inside other widgets, like boxes in boxes.
/// `StatefulWidget` means: this widget keeps something between two builds. Here
/// it is the router, which remembers on which page you are.
class MusicRoomApp extends StatefulWidget {
  const MusicRoomApp({super.key, this.router});

  /// A test can give its own router. When this is empty (`null`), the app
  /// makes its own.
  final GoRouter? router;

  @override
  State<MusicRoomApp> createState() => _MusicRoomAppState();
}

/// The `State` is the part that stays alive while the widget is rebuilt.
class _MusicRoomAppState extends State<MusicRoomApp> {
  // We make the router once, here. If `build` made a new one each time, the app
  // would jump back to the first page every time it is rebuilt.
  late final GoRouter _router = widget.router ?? createRouter();

  @override
  void dispose() {
    // Only a router that we made ourselves is ours to throw away.
    if (widget.router == null) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // `build` says what this widget looks like. Flutter calls it for us.
    // `MaterialApp.router` is a `MaterialApp` that asks the router which page to show.
    return MaterialApp.router(
      // The name of the app. Chrome shows it in the browser tab.
      title: 'Music Room',
      // Hide the red "DEBUG" ribbon, so the screen looks like Figma.
      debugShowCheckedModeBanner: false,
      // The look of the whole app: the colors and text styles of Figma.
      theme: AppTheme.dark,
      // `builder` wraps every page of the app.
      // On a wide window it puts the pages in a phone-sized column.
      // (`page!` means: we know `page` is not empty here.)
      builder: (context, page) => PhoneColumn(child: page!),
      // Which page goes with which address. See `createRouter`.
      routerConfig: _router,
    );
  }
}
