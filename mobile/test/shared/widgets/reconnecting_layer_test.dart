import 'package:app/core/realtime/link_health.dart';
import 'package:app/shared/widgets/reconnecting_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The layer over every page that shows the Reconnecting… pill of the app (mini phase
// 6.5).

Future<LinkHealth> _layer(WidgetTester tester, {double statusBar = 0}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  tester.view.padding = FakeViewPadding(top: statusBar);
  addTearDown(tester.view.reset);
  final health = LinkHealth();
  addTearDown(health.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [linkHealthProvider.overrideWithValue(health)],
      child: MaterialApp(
        builder: (context, page) => ReconnectingLayer(child: page!),
        home: Scaffold(
          body: TextButton(
            onPressed: () {},
            style: TextButton.styleFrom(minimumSize: const Size(390, 844)),
            child: const Text('The page'),
          ),
        ),
      ),
    ),
  );
  return health;
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('no lost link: no pill, the page is there', (tester) async {
    await _layer(tester);

    expect(find.byType(ReconnectingPill), findsNothing);
    expect(find.text('The page'), findsOneWidget);
  });

  testWidgets('a lost link: the pill in the middle, 8 under the header (64)', (
    tester,
  ) async {
    final health = await _layer(tester);

    health.report(Object(), lost: true);
    await tester.pump();
    await tester.pump();

    expect(
      tester.getRect(find.byType(ReconnectingPill)),
      const Rect.fromLTWH((390 - 166) / 2, 64 + 8, 166, 36),
    );
    expect(ReconnectingLayer.top, 72);
  });

  testWidgets('under the status bar of a phone', (tester) async {
    final health = await _layer(tester, statusBar: 47);

    health.report(Object(), lost: true);
    await tester.pump();
    await tester.pump();

    expect(tester.getTopLeft(find.byType(ReconnectingPill)).dy, 47 + 72);
  });

  testWidgets('the link is back: the pill goes away', (tester) async {
    final health = await _layer(tester);
    final link = Object();
    health.report(link, lost: true);
    await tester.pump();
    await tester.pump();
    expect(find.byType(ReconnectingPill), findsOneWidget);

    health.report(link, lost: false);
    await tester.pump();
    await tester.pump();

    expect(find.byType(ReconnectingPill), findsNothing);
  });

  testWidgets('the page next to the pill still gets the taps', (tester) async {
    final health = await _layer(tester);
    health.report(Object(), lost: true);
    await tester.pump();
    await tester.pump();

    // On the row of the pill, at its left.
    final result = tester.hitTestOnBinding(const Offset(40, 72 + 18));
    final button = tester.renderObject(find.byType(TextButton));
    expect(result.path.any((entry) => entry.target == button), isTrue);
    // On the pill itself, the pill.
    final onPill = tester.hitTestOnBinding(const Offset(195, 72 + 18));
    final pill = tester.renderObject(find.byType(ReconnectingPill));
    expect(onPill.path.any((entry) => entry.target == pill), isTrue);
  });
}
