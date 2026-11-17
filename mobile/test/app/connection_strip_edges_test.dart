import 'package:app/app/router/app_routes.dart';
import 'package:app/core/offline/server_reachability.dart';
import 'package:app/shared/widgets/connection_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/load_fonts.dart';
import '../helpers/pump_app.dart';

// Where the red and green strip is, in the real app (bonus VI.4): at the bottom of a phone, and at the
// top of a tablet and of a computer (a small header under the status bar).

Future<Rect> _stripAfterLosingTheConnection(
  WidgetTester tester,
  Size window,
) async {
  await pumpApp(
    tester,
    location: AppRoutes.home,
    window: window,
    announceConnection: true,
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(Scaffold).first),
  );
  container.read(serverReachabilityProvider.notifier).reportNoAnswer();
  await tester.pumpAndSettle();
  expect(find.text("You're offline"), findsOneWidget);
  return tester.getRect(find.byType(ConnectionStrip));
}

void main() {
  setUpAll(loadAppFonts);

  const phones = [Size(320, 568), Size(390, 844), Size(599, 800)];
  for (final window in phones) {
    testWidgets('a phone of ${window.width.toInt()} wide: at the bottom', (
      tester,
    ) async {
      final strip = await _stripAfterLosingTheConnection(tester, window);

      expect(strip.bottom, window.height);
      expect(strip.width, window.width);
      expect(strip.top, greaterThan(window.height / 2));
    });
  }

  const wide = [
    ('a tablet of 600 wide', Size(600, 900)),
    ('a tablet of 768 wide', Size(768, 1024)),
    ('a tablet held sideways', Size(1024, 768)),
    ('a computer of 1280 wide', Size(1280, 800)),
    ('a big computer', Size(1920, 1080)),
  ];
  for (final (name, window) in wide) {
    testWidgets('$name: at the top, a small header', (tester) async {
      final strip = await _stripAfterLosingTheConnection(tester, window);

      expect(strip.top, 0);
      expect(strip.width, window.width);
      expect(strip.height, 28);
    });
  }

  testWidgets(
    'the window changes from a tablet to a phone: the strip goes from the top to the bottom, the page stays',
    (tester) async {
      final top = await _stripAfterLosingTheConnection(
        tester,
        const Size(768, 1024),
      );
      expect(top.top, 0);

      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1.0;
      await tester.pumpAndSettle();

      final bottom = tester.getRect(find.byType(ConnectionStrip));
      expect(bottom.bottom, 844);
      expect(find.text("You're offline"), findsOneWidget);
    },
  );
}
