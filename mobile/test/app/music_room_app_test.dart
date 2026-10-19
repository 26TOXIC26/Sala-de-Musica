import 'package:app/app/music_room_app.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/dev/style_guide_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // `flutter test` is not a release app, so the app opens on the style guide.
  testWidgets('while we develop, the app opens on the style guide', (
    tester,
  ) async {
    await tester.pumpWidget(const MusicRoomApp());

    expect(find.byType(StyleGuidePage), findsOneWidget);
  });

  testWidgets('the app uses the dark theme with the Figma colors', (
    tester,
  ) async {
    await tester.pumpWidget(const MusicRoomApp());

    final context = tester.element(find.byType(StyleGuidePage));
    expect(Theme.of(context).scaffoldBackgroundColor, AppColors.backgroundPage);
  });

  testWidgets('the Hello page says "Music Room" in the title font', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const HelloPage()),
    );

    expect(find.text('Music Room'), findsOneWidget);
    final text = tester.widget<Text>(find.text('Music Room'));
    expect(text.style?.fontFamily, AppText.titleFont);
  });

  testWidgets('on a wide window the page is a 390 px column', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MusicRoomApp());

    // The page fills the column from top to bottom.
    expect(tester.getSize(find.byType(StyleGuidePage)), const Size(390, 800));
  });
}
