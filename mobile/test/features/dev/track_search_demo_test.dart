import 'package:app/app/router/app_routes.dart';
import 'package:app/features/dev/track_search_demo.dart';
import 'package:app/features/search/track_row.dart';
import 'package:app/features/search/track_search_host.dart';
import 'package:app/features/search/track_search_sheet.dart';
import 'package:app/shared/widgets/app_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The live track search, opened from the style guide (mini phase 3.2): the button of
// the style guide opens the real search, with the real backend (a fake here).

Future<(GoRouter, FakeAuthBackend)> _openSheet(WidgetTester tester) async {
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
  return (router, backend);
}

/// The search box of the sheet (the style guide behind it has fields too).
Finder get _box => find.descendant(
  of: find.byType(TrackSearchHost),
  matching: find.byType(TextField),
);

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(_box, text);
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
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

  testWidgets('the style guide button opens the live search at the start', (
    tester,
  ) async {
    final (_, backend) = await _openSheet(tester);

    expect(find.text('Add a track'), findsOneWidget);
    expect(find.text('Adding to: Sunday Rooftop Session'), findsOneWidget);
    expect(find.text('Try an artist or a song name.'), findsOneWidget);
    expect(backend.musicSearches, isEmpty);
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

  testWidgets('typing asks the backend, and the songs show', (tester) async {
    final (_, backend) = await _openSheet(tester);

    await _type(tester, 'daft punk');

    expect(backend.musicSearches, ['q=daft punk limit=20']);
    expect(find.byType(TrackRow), findsNWidgets(3));
    expect(find.text('Get Lucky'), findsOneWidget);
  });

  testWidgets('a text that finds no song says No songs found', (tester) async {
    await _openSheet(tester);

    await _type(tester, 'qqqq');

    expect(find.text('No songs found for “qqqq”.'), findsOneWidget);
  });

  testWidgets('Add pretends: after a moment the song says Added', (
    tester,
  ) async {
    await _openSheet(tester);
    await _type(tester, 'daft punk');

    await tester.tap(find.text('Add').first);
    await tester.pump();
    expect(
      tester.widget<TrackRow>(find.byType(TrackRow).first).isAdding,
      isTrue,
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(find.text('Added'), findsOneWidget);
  });

  testWidgets('the profile button closes the sheet and opens the Profile tab', (
    tester,
  ) async {
    final (router, _) = await _openSheet(tester);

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
    expect(find.byType(TrackSearchHost), findsNothing);
  });

  testWidgets('the arrow closes the sheet', (tester) async {
    await _openSheet(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(TrackSearchSheet),
        matching: find.byTooltip('Close'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(TrackSearchHost), findsNothing);
  });
}
