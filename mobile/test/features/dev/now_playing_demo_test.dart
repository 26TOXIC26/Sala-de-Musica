import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/dev/now_playing_demo.dart';
import 'package:app/features/dev/style_guide_page.dart';
import 'package:app/features/player/now_playing_view.dart';
import 'package:app/features/player/playback_controls.dart';
import 'package:app/features/player/playback_timeline.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/fake_my_profile.dart';
import '../../helpers/load_fonts.dart';

// The Now Playing page of the style guide: the whole page with the numbers of the Figma
// frame, to compare it with Figma. The play button flips; the others do nothing.

Future<void> _openFromStyleGuide(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 980);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: noProfile,
      child: MaterialApp(theme: AppTheme.dark, home: const StyleGuidePage()),
    ),
  );
  await tester.ensureVisible(find.text('Now Playing page'));
  await tester.pump();
  await tester.tap(find.text('Now Playing page'));
  await tester.pumpAndSettle();
}

Finder _icon(String file) => find.byWidgetPredicate(
  (widget) =>
      widget is SvgPicture && widget.bytesLoader.toString().contains(file),
);

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the style guide has a button that opens the page, full screen', (
    tester,
  ) async {
    await _openFromStyleGuide(tester);

    expect(find.byType(NowPlayingDemoPage), findsOneWidget);
    expect(find.byType(NowPlayingView), findsOneWidget);
    // It covers the style guide.
    expect(find.byType(StyleGuidePage), findsNothing);
    expect(find.text('Now Playing'), findsOneWidget);
  });

  testWidgets('it has the song, the room, the queue and the numbers of Figma', (
    tester,
  ) async {
    await _openFromStyleGuide(tester);

    for (final text in [
      'Sunset Flight',
      'Arlo Parks & Ezra',
      'Sunday Rooftop Session',
      'Live Sync',
      '8 listeners',
      '1:42',
      '3:35',
      'Save to Crate',
      'UP NEXT IN QUEUE',
      'View Queue (14)',
      'Borderline',
      'Kadhja Bonet',
      '24',
      'Suggest a Track for Room',
      // The last face of the room and the 3 faces before it.
      '+5',
      'AP',
      'EZ',
      'ML',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    // The heart (a vote for the song) and the 4 buttons of the queue.
    expect(_icon('heart_17.svg'), findsOneWidget);
    for (final file in [
      'shuffle_13.svg',
      'skip_back_13.svg',
      'skip_forward_13.svg',
      'repeat_15.svg',
    ]) {
      expect(_icon(file), findsOneWidget, reason: file);
    }
  });

  testWidgets('the play button flips between pause and play', (tester) async {
    await _openFromStyleGuide(tester);
    expect(_icon('pause_20.svg'), findsOneWidget);

    // The middle of the row of the 5 buttons is the big one.
    await tester.tap(find.byType(PlaybackControls));
    await tester.pump();
    expect(_icon('play_20.svg'), findsOneWidget);
    expect(_icon('pause_20.svg'), findsNothing);

    await tester.tap(find.byType(PlaybackControls));
    await tester.pump();
    expect(_icon('pause_20.svg'), findsOneWidget);
  });

  testWidgets(
    'a tap on the progress line moves it (the page keeps the place)',
    (tester) async {
      await _openFromStyleGuide(tester);
      expect(find.text('1:42'), findsOneWidget);

      final line = tester.getRect(find.byType(PlaybackTimeline));
      // A quarter of the line: a quarter of 3:35 is 53.75 seconds (shown as 0:53).
      await tester.tapAt(Offset(line.left + 87.5, line.top + 12));
      await tester.pump();

      expect(find.text('0:53'), findsOneWidget);
      expect(find.text('1:42'), findsNothing);
    },
  );

  testWidgets('the other buttons do nothing (and do not break the page)', (
    tester,
  ) async {
    await _openFromStyleGuide(tester);

    for (final text in [
      'Save to Crate',
      'View Queue (14)',
      'Suggest a Track for Room',
    ]) {
      await tester.ensureVisible(find.text(text));
      await tester.tap(find.text(text));
      await tester.pump();
    }
    await tester.tap(find.byType(TopBarProfileButton));
    await tester.pump();

    expect(find.byType(NowPlayingDemoPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the arrow goes back to the style guide', (tester) async {
    await _openFromStyleGuide(tester);

    await tester.tap(find.byTooltip('Close'));
    // (The style guide has spinners that never stop: no pumpAndSettle.)
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(NowPlayingDemoPage), findsNothing);
    expect(find.byType(StyleGuidePage), findsOneWidget);
  });
}
