import 'package:app/app/router/app_routes.dart';
import 'package:app/features/dev/track_search_demo.dart';
import 'package:app/features/search/track_row.dart';
import 'package:app/features/search/track_search_sheet.dart';
import 'package:app/features/search/track_search_view.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_bottom_sheet.dart';
import 'package:app/shared/widgets/empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The track search with the sample songs (mini phase 3.1): the style guide opens it
// with a button, and it answers like a search: "daft" gives the songs, any other
// text gives no result.

Future<GoRouter> _openSheet(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  final router = await pumpApp(
    tester,
    location: AppRoutes.styleGuide,
    signedIn: true,
    adapter: backend.adapter,
    // (The style guide has buttons that spin for ever: it never settles.)
    settle: false,
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.scrollUntilVisible(
    find.text('Track search sheet'),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.text('Track search sheet'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  return router;
}

/// The search box of the sheet (the style guide behind it has fields too).
Finder get _box => find.descendant(
  of: find.byType(TrackSearchView),
  matching: find.byType(TextField),
);

/// The banners of the sheet (the style guide behind it shows banners too).
Finder get _banners => find.descendant(
  of: find.byType(TrackSearchView),
  matching: find.byType(AppBanner),
);

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(_box, text);
  await tester.pump();
}

void main() {
  setUpAll(loadAppFonts);

  test('the 7 sample songs are the ones of the Figma frame', () {
    expect(sampleTracks.map((track) => track.title), [
      'Get Lucky',
      'One More Time',
      'Instant Crush',
      'Harder, Better, Faster, Stronger',
      'Digital Love',
      'Around the World',
      'Lose Yourself to Dance',
    ]);
    expect(
      sampleTracks.map((track) => track.id).toSet(),
      hasLength(7),
      reason: 'each song has its own id',
    );
  });

  testWidgets('the style guide has the button, and the sheet opens at the '
      'start: the recent searches and the hint', (tester) async {
    await _openSheet(tester);

    expect(find.text('Add a track'), findsOneWidget);
    expect(find.text('Adding to: Sunday Rooftop Session'), findsOneWidget);
    for (final text in ['RECENT', 'Daft Punk', 'Tame Impala', 'M83']) {
      expect(find.text(text), findsOneWidget);
    }
    expect(find.text('Try an artist or a song name.'), findsOneWidget);
  });

  testWidgets('typing "daft punk" shows the 7 songs; Added on One More Time', (
    tester,
  ) async {
    await _openSheet(tester);

    await _type(tester, 'daft punk');

    expect(find.byType(TrackRow), findsAtLeastNWidgets(3));
    expect(find.text('Get Lucky'), findsOneWidget);
    expect(find.text('Added'), findsOneWidget);
    expect(find.text('RECENT'), findsNothing);
  });

  testWidgets('any other text shows No songs found for it', (tester) async {
    await _openSheet(tester);

    await _type(tester, 'zzzxq');

    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('No songs found for “zzzxq”.'), findsOneWidget);
    expect(find.byType(TrackRow), findsNothing);
  });

  testWidgets('spaces around the text do not count: "  zzzxq " is shown as '
      '"zzzxq"', (tester) async {
    await _openSheet(tester);

    await _type(tester, '  zzzxq ');

    expect(find.text('No songs found for “zzzxq”.'), findsOneWidget);
  });

  testWidgets('an empty box (or only spaces) is the start again', (
    tester,
  ) async {
    await _openSheet(tester);
    await _type(tester, 'daft');

    await _type(tester, '   ');

    expect(find.text('RECENT'), findsOneWidget);
    expect(find.byType(TrackRow), findsNothing);
  });

  testWidgets('a tap on a recent search puts it in the box and searches it', (
    tester,
  ) async {
    await _openSheet(tester);

    await tester.tap(find.text('Daft Punk'));
    await tester.pump();

    expect(
      tester
          .widget<EditableText>(
            find.descendant(of: _box, matching: find.byType(EditableText)),
          )
          .controller
          .text,
      'Daft Punk',
    );
    expect(find.text('Get Lucky'), findsOneWidget);
    expect(find.text('Previews are 30 seconds long.'), findsOneWidget);
  });

  testWidgets('a tap on a recent search that finds nothing shows no result', (
    tester,
  ) async {
    await _openSheet(tester);

    await tester.tap(find.text('M83'));
    await tester.pump();

    expect(find.text('No songs found for “M83”.'), findsOneWidget);
  });

  testWidgets('Add on a song makes it Added', (tester) async {
    await _openSheet(tester);
    await _type(tester, 'daft');

    await tester.tap(find.text('Add').at(1));
    await tester.pump();

    expect(find.text('Added'), findsNWidgets(2));
    expect(_banners, findsNothing);
  });

  testWidgets('Add on Get Lucky pretends that the backend has it already: the '
      'banner shows, the row stays with Add, and the link hides the banner', (
    tester,
  ) async {
    await _openSheet(tester);
    await _type(tester, 'daft');

    await tester.tap(find.text('Add').first);
    await tester.pump();

    expect(_banners, findsOneWidget);
    expect(
      find.text(
        'This track is already in the queue. You can upvote it instead.',
      ),
      findsOneWidget,
    );
    // Get Lucky still has its button: only One More Time says Added.
    expect(find.text('Added'), findsOneWidget);
    expect(find.text('Add'), findsNWidgets(6));

    await tester.tap(find.text('Go to the queue'));
    await tester.pump();
    expect(_banners, findsNothing);
  });

  testWidgets('typing again hides the banner', (tester) async {
    await _openSheet(tester);
    await _type(tester, 'daft');
    await tester.tap(find.text('Add').first);
    await tester.pump();
    expect(_banners, findsOneWidget);

    await _type(tester, 'daft p');

    expect(_banners, findsNothing);
  });

  testWidgets('the play buttons are not pale (the demo gives them an action)', (
    tester,
  ) async {
    await _openSheet(tester);
    await _type(tester, 'daft');

    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Play preview of Get Lucky')),
      isSemantics(
        label: 'Play preview of Get Lucky',
        isButton: true,
        hasTapAction: true,
        hasEnabledState: true,
        isEnabled: true,
        hasFocusAction: true,
        isFocusable: true,
      ),
    );
    await tester.tap(find.bySemanticsLabel('Play preview of Get Lucky'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    handle.dispose();
  });

  testWidgets('the sheet stops 100 from the top of the screen: 744 high', (
    tester,
  ) async {
    await _openSheet(tester);
    await _type(tester, 'daft');

    expect(
      tester.getRect(find.byType(AppBottomSheet)),
      const Rect.fromLTWH(0, 100, 390, 744),
    );
  });

  testWidgets('the profile button closes the sheet and opens the Profile tab', (
    tester,
  ) async {
    final router = await _openSheet(tester);

    // (The style guide behind the sheet has profile buttons too: take the one of
    // the sheet.)
    await tester.tap(
      find.descendant(
        of: find.byType(TrackSearchSheet),
        matching: find.byTooltip('Profile'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(router.routeInformationProvider.value.uri.path, AppRoutes.profile);
    expect(find.byType(TrackSearchView), findsNothing);
  });
}
