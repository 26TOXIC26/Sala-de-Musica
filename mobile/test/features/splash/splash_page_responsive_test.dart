import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/splash/splash_page.dart';
import 'package:app/shared/widgets/logo_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The splash page on wide and low windows (bonus VI.1). It needs no layout of
// its own: everything is in the middle of the window, and the loading bar is
// 52 pixels above the bottom (`splash_page_test.dart` checks the Figma numbers
// on a phone).

/// Shows the splash page alone, in a window of [window].
Future<void> _openSplash(WidgetTester tester, Size window) async {
  tester.view.physicalSize = window;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(theme: AppTheme.dark, home: const SplashPage()),
  );
  // The loading bar moves all the time: wait a little, not until it stops.
  await tester.pump(const Duration(milliseconds: 300));
}

/// The track of the loading bar: the only box of 120 x 2.
Finder get _track {
  return find.byWidgetPredicate(
    (widget) => widget is SizedBox && widget.width == 120 && widget.height == 2,
  );
}

void main() {
  setUpAll(loadAppFonts);

  for (final window in const [
    Size(1920, 1080),
    Size(1024, 768),
    Size(844, 390),
  ]) {
    testWidgets('${window.width.toInt()} x ${window.height.toInt()}: the logo, '
        'the name and the tagline in the middle, the bar at the bottom', (
      tester,
    ) async {
      await _openSplash(tester, window);

      final logo = tester.getRect(find.byType(LogoMark));
      final tagline = tester.getRect(
        find.text('Music sounds better together.'),
      );
      expect(logo.size, const Size(64, 64));
      expect(logo.center.dx, window.width / 2);
      expect(tagline.center.dx, window.width / 2);
      // The block of the logo, the name and the tagline is in the middle of
      // the height.
      expect((logo.top + tagline.bottom) / 2, closeTo(window.height / 2, 1));

      final track = tester.getRect(_track);
      expect(track.center.dx, window.width / 2);
      expect(track.bottom, window.height - 52);
      // Even on a phone held sideways the block stays above the bar.
      expect(tagline.bottom, lessThan(track.top));
      expect(tester.takeException(), isNull);
    });
  }
}
