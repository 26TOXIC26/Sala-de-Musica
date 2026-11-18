import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/search/track_search_sheet.dart';
import 'package:app/shared/widgets/app_bottom_sheet.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/fake_my_profile.dart';
import '../../helpers/load_fonts.dart';

// The sheet *Add a track* (Figma `17:49452`): 390 x 744 at the bottom of an 844 high
// screen, so 100 of the page stay above it.

const _childKey = Key('inside the sheet');

Future<void> _open(
  WidgetTester tester, {
  double height = 844,
  VoidCallback? onProfile,
  double childHeight = 100,
}) async {
  tester.view.physicalSize = Size(390, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: noProfile,
      child: MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => showAppBottomSheet<void>(
                  context: context,
                  topGap: 100,
                  builder: (context) => TrackSearchSheet(
                    onProfile: onProfile ?? () {},
                    child: SizedBox(key: _childKey, height: childHeight),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the title is Add a track, with SALA DE MUSICA above it', (
    tester,
  ) async {
    await _open(tester);

    expect(find.text('Add a track'), findsOneWidget);
    expect(find.text('SALA DE MUSICA'), findsOneWidget);
  });

  testWidgets('the sheet is 744 high at the bottom: 100 of the page stay '
      'above it', (tester) async {
    await _open(tester);

    expect(
      tester.getRect(find.byType(AppBottomSheet)),
      const Rect.fromLTWH(0, 100, 390, 744),
    );
  });

  testWidgets('the child is 92 under the top of the sheet plus 12: at y 204, '
      '20 from the sides', (tester) async {
    await _open(tester);

    // 100 + 12 (above the handle) + 4 + 6 + 64 + 6 = 192, and 12 more.
    expect(
      tester.getRect(find.byKey(_childKey)),
      const Rect.fromLTWH(20, 204, 350, 100),
    );
  });

  testWidgets('the top bar has the arrow Close and the profile button', (
    tester,
  ) async {
    await _open(tester);

    expect(find.byTooltip('Close'), findsOneWidget);
    expect(find.byTooltip('Profile'), findsOneWidget);
    expect(find.byType(AppTopBar), findsOneWidget);
  });

  testWidgets('the profile button calls onProfile', (tester) async {
    var taps = 0;
    await _open(tester, onProfile: () => taps++);

    await tester.tap(find.byTooltip('Profile'));
    await tester.pump();

    expect(taps, 1);
  });

  testWidgets('the arrow closes the sheet', (tester) async {
    await _open(tester);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    expect(find.byType(TrackSearchSheet), findsNothing);
  });

  testWidgets('a content that is too tall: the sheet stops 100 from the top '
      'and the content scrolls', (tester) async {
    await _open(tester, childHeight: 3000);

    expect(
      tester.getRect(find.byType(AppBottomSheet)),
      const Rect.fromLTWH(0, 100, 390, 744),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a taller screen: 100 above, and the sheet grows with the '
      'content (1118 on a screen of 1218)', (tester) async {
    await _open(tester, height: 1218, childHeight: 3000);

    expect(
      tester.getRect(find.byType(AppBottomSheet)),
      const Rect.fromLTWH(0, 100, 390, 1118),
    );
  });
}
