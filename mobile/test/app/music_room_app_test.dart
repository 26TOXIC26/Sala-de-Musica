import 'package:app/app/music_room_app.dart';
import 'package:app/app/router/main_shell.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/home/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the app opens on the Home tab', (tester) async {
    await tester.pumpWidget(const MusicRoomApp());
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('the app uses the dark theme with the Figma colors', (
    tester,
  ) async {
    await tester.pumpWidget(const MusicRoomApp());
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(HomePage));
    expect(Theme.of(context).scaffoldBackgroundColor, AppColors.backgroundPage);
  });

  testWidgets('on a wide window the page is a 390 px column', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MusicRoomApp());
    await tester.pumpAndSettle();

    // The page fills the column from top to bottom.
    expect(tester.getSize(find.byType(MainShell)), const Size(390, 800));
  });
}
