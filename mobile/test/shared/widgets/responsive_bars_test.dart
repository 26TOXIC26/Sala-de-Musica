import 'package:app/app/theme/app_layout.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_header.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/back_top_bar.dart';
import 'package:app/shared/widgets/frosted_top_bar.dart';
import 'package:app/shared/widgets/mouse_drag_scroll.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/fake_my_profile.dart';
import '../../helpers/load_fonts.dart';

// The bars at the top of the pages on a wide window (bonus VI.1): with the width of
// the page's content column, their buttons stand at the edges of that column.

Future<void> _show(WidgetTester tester, Widget bar, double width) async {
  tester.view.physicalSize = Size(width, 400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: noProfile,
      child: MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(body: Column(children: [bar])),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('AppTopBar', () {
    AppTopBar bar({double? contentMaxWidth}) => AppTopBar(
      title: 'Settings',
      onBack: () {},
      trailing: TopBarProfileButton(onPressed: () {}),
      contentMaxWidth: contentMaxWidth,
    );

    testWidgets('without contentMaxWidth: the back button 20 from the edge, '
        'at every width', (tester) async {
      await _show(tester, bar(), 1440);

      expect(tester.getTopLeft(find.byTooltip('Back')).dx, 20);
      expect(tester.getTopRight(find.byTooltip('Profile')).dx, 1440 - 20);
    });

    testWidgets('with it on a phone: the same 20 (nothing changes)', (
      tester,
    ) async {
      await _show(tester, bar(contentMaxWidth: 760), 390);

      expect(tester.getTopLeft(find.byTooltip('Back')).dx, 20);
      expect(tester.getTopRight(find.byTooltip('Profile')).dx, 390 - 20);
    });

    testWidgets('with it on a computer: the buttons at the edges of the '
        'column in the middle', (tester) async {
      await _show(tester, bar(contentMaxWidth: 760), 1440);

      final inset = AppLayout.sideInset(1440, maxWidth: 760);
      expect(inset, 340);
      expect(tester.getTopLeft(find.byTooltip('Back')).dx, inset);
      expect(tester.getTopRight(find.byTooltip('Profile')).dx, 1440 - inset);
      // The title stays in the middle.
      expect(tester.getCenter(find.text('Settings')).dx, 720);
      expect(tester.getSize(find.byType(AppTopBar)), const Size(1440, 64));
    });
  });

  group('FrostedTopBar', () {
    testWidgets('passes contentMaxWidth on, and the blur keeps the whole '
        'width', (tester) async {
      await _show(
        tester,
        FrostedTopBar(
          title: 'Create Room',
          onClose: () {},
          onProfile: () {},
          contentMaxWidth: 600,
        ),
        1200,
      );

      expect(tester.getSize(find.byType(FrostedTopBar)).width, 1200);
      expect(tester.getTopLeft(find.byTooltip('Close')).dx, 300);
      expect(tester.getTopRight(find.byTooltip('Profile')).dx, 900);
    });
  });

  group('BackTopBar', () {
    BackTopBar bar({double? contentMaxWidth}) => BackTopBar(
      title: 'Live Room Session',
      onBack: () {},
      trailing: const SizedBox(key: Key('me'), width: 32, height: 32),
      contentMaxWidth: contentMaxWidth,
    );

    testWidgets('without contentMaxWidth: the arrow area 12 and the picture '
        '20 from the edges (Figma)', (tester) async {
      await _show(tester, bar(), 1200);

      expect(tester.getTopLeft(find.byTooltip('Back')).dx, 12);
      expect(tester.getTopRight(find.byKey(const Key('me'))).dx, 1180);
    });

    testWidgets('with it on a phone: the same', (tester) async {
      await _show(tester, bar(contentMaxWidth: 1000), 390);

      expect(tester.getTopLeft(find.byTooltip('Back')).dx, 12);
      expect(tester.getTopRight(find.byKey(const Key('me'))).dx, 370);
    });

    testWidgets('with it on a computer: at the edges of the column, 8 before '
        'it for the arrow area; the blur keeps the whole width', (
      tester,
    ) async {
      await _show(tester, bar(contentMaxWidth: 1000), 1200);

      expect(tester.getSize(find.byType(BackTopBar)).width, 1200);
      expect(tester.getTopLeft(find.byTooltip('Back')).dx, 100 - 8);
      expect(tester.getTopRight(find.byKey(const Key('me'))).dx, 1100);
    });
  });

  group('AppHeader', () {
    AppHeader header({double? contentMaxWidth}) => AppHeader(
      title: 'Events',
      trailing: const SizedBox(key: Key('right'), width: 32, height: 32),
      contentMaxWidth: contentMaxWidth,
    );

    testWidgets('without contentMaxWidth: 20 at both sides', (tester) async {
      await _show(tester, header(), 1200);

      expect(tester.getTopLeft(find.text('Sala de Musica')).dx, 20);
      expect(tester.getTopRight(find.byKey(const Key('right'))).dx, 1180);
    });

    testWidgets('with it: the names and the right widget at the edges of the '
        'column', (tester) async {
      await _show(tester, header(contentMaxWidth: 1000), 1200);

      expect(tester.getTopLeft(find.text('Sala de Musica')).dx, 100);
      expect(tester.getTopRight(find.byKey(const Key('right'))).dx, 1100);
    });

    testWidgets('with it on a phone: 20, as in Figma', (tester) async {
      await _show(tester, header(contentMaxWidth: 1000), 390);

      expect(tester.getTopLeft(find.text('Sala de Musica')).dx, 20);
      expect(tester.getTopRight(find.byKey(const Key('right'))).dx, 370);
    });
  });

  testWidgets('MouseDragScroll: a mouse can drag a row that scrolls sideways', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    Widget row() => SizedBox(
      height: 40,
      child: ListView(
        controller: controller,
        scrollDirection: Axis.horizontal,
        children: [
          for (var i = 0; i < 30; i++) SizedBox(width: 100, child: Text('$i')),
        ],
      ),
    );

    await _show(tester, row(), 400);
    await tester.drag(
      find.byType(ListView),
      const Offset(-300, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(controller.offset, 0, reason: 'by default a mouse does not drag');

    await _show(tester, MouseDragScroll(child: row()), 400);
    await tester.drag(
      find.byType(ListView),
      const Offset(-300, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(200));
  });
}
