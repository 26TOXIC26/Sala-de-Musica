import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';

import '../features/dev/style_guide_page.dart';
import '../shared/widgets/phone_column.dart';
import 'theme/app_text.dart';
import 'theme/app_theme.dart';

/// The biggest widget: it holds the whole app.
///
/// A *widget* is one piece of the screen (a text, a button, a whole page).
/// Widgets sit inside other widgets, like boxes in boxes.
/// `StatelessWidget` means: this widget has nothing that changes by itself.
class MusicRoomApp extends StatelessWidget {
  const MusicRoomApp({super.key});

  @override
  Widget build(BuildContext context) {
    // `build` says what this widget looks like. Flutter calls it for us.
    return MaterialApp(
      // The name of the app. Chrome shows it in the browser tab.
      title: 'Music Room',
      // Hide the red "DEBUG" ribbon, so the screen looks like Figma.
      debugShowCheckedModeBanner: false,
      // The look of the whole app: the colors of Figma. See `AppTheme`.
      theme: AppTheme.dark,
      // `builder` wraps every page of the app.
      // On a wide window it puts the pages in a phone-sized column.
      // (`page!` means: we know `page` is not empty here.)
      builder: (context, page) => PhoneColumn(child: page!),
      home: const HelloPage(),
      // Pages for developers. They do not exist in the release app (the real
      // one). The `if` inside the `{ }` adds the line only when it is true.
      routes: {
        if (!kReleaseMode)
          StyleGuidePage.routeName: (context) => const StyleGuidePage(),
      },
      // While we develop, the app opens on the style guide.
      // The Hello page waits behind it. In the release app we start on Hello.
      initialRoute: kReleaseMode ? null : StyleGuidePage.routeName,
    );
  }
}

/// A temporary page that only says "Music Room".
/// Mini phase 0.7 replaces it with the real pages.
class HelloPage extends StatelessWidget {
  const HelloPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // `Scaffold` is the frame of a page: background, top bar, body...
      body: Center(
        // `Center` puts its child in the middle.
        // `Text` shows words. `AppText.title28` is the biggest title of Figma.
        child: Text('Music Room', style: AppText.title28),
      ),
    );
  }
}
