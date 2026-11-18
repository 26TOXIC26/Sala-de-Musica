import 'dart:convert';

import 'package:app/core/clock/clock.dart';
import 'package:app/features/playlists/editor_command_bar.dart';
import 'package:app/features/playlists/editor_track_row.dart';
import 'package:app/features/search/track_search_sheet.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The editor changes the playlist (mini phase 5.10): *Add Track* opens the search sheet and
// the song goes to the end of the list; the three dots of a song open the sheet *Remove
// song*; the users who may not change the songs see neither.

const _id = 'p-changes';
final _now = DateTime.utc(2026, 10, 27, 12);

List<Map<String, Object?>> _songs() => [
  samplePlaylistTrack(
    id: 'row-a',
    trackId: '101',
    title: 'Resonance',
    artist: 'HOME',
    position: 1000.0,
  ),
  samplePlaylistTrack(
    id: 'row-b',
    trackId: '102',
    title: 'Midnight City',
    artist: 'M83',
    position: 2000.0,
  ),
  samplePlaylistTrack(
    id: 'row-c',
    trackId: '103',
    title: 'Strobe',
    artist: 'deadmau5',
    position: 3000.0,
  ),
];

Map<String, Object?> _playlist({
  String? role = 'OWNER',
  bool requiresLicense = false,
  List<Map<String, Object?>>? tracks,
}) => samplePlaylist(
  id: _id,
  title: 'My Crate',
  creatorName: 'Maya',
  myRole: role,
  requiresLicense: requiresLicense,
  tracks: tracks ?? _songs(),
);

Future<FakeAuthBackend> _open(
  WidgetTester tester, {
  FakeAuthBackend? backend,
  Map<String, Object?>? playlist,
  String location = '/playlists/$_id',
}) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake = backend ?? FakeAuthBackend();
  fake
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..playlists = [playlist ?? _playlist()];
  await pumpApp(
    tester,
    location: location,
    adapter: fake.adapter,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
  return fake;
}

Future<void> _openSearch(WidgetTester tester) async {
  await tester.tap(find.text('Add Track'));
  await tester.pumpAndSettle();
}

Future<void> _search(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  // The search waits 400 ms after the last key.
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pumpAndSettle();
}

/// A tap on the page above the sheet (the dark part) closes it.
Future<void> _closeSheet(WidgetTester tester) async {
  await tester.tapAt(const Offset(195, 20));
  await tester.pumpAndSettle();
}

List<String> _titles(WidgetTester tester) => [
  for (final row in tester.widgetList<EditorTrackRow>(
    find.byType(EditorTrackRow),
  ))
    row.title,
];

String _cardLine(WidgetTester tester) => tester
    .widget<RichText>(find.textContaining('Curated by', findRichText: true))
    .text
    .toPlainText();

/// The backend breaks (a 500): a problem that is **not** the network. (A server that cannot be reached
/// is the offline mode now, which keeps the change on the phone: see `playlist_editor_offline_test.dart`.)
Future<ResponseBody> _serverFails(RequestOptions options) async =>
    jsonAnswer('{"detail":"The server broke."}', 500);

void main() {
  setUpAll(loadAppFonts);

  group('Add Track', () {
    testWidgets('opens the search with this playlist as the target', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Add a track'), findsNothing);

      await _openSearch(tester);

      expect(find.byType(TrackSearchSheet), findsOneWidget);
      expect(find.text('Add a track'), findsOneWidget);
      expect(find.text('Adding to: My Crate'), findsOneWidget);
    });

    testWidgets('a song that is chosen goes to the backend and to the end of '
        'the list', (tester) async {
      final backend = await _open(tester);
      await _openSearch(tester);
      await _search(tester, 'get lucky');

      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();

      expect(find.text('Added'), findsOneWidget);
      final sent = backend.addedPlaylistTracks.single;
      expect(sent['track_id'], '1');
      expect(sent['title'], 'Get Lucky');
      expect(sent['artist'], 'Daft Punk');
      expect(sent['duration_sec'], 369);
      await _closeSheet(tester);
      expect(find.text('Add a track'), findsNothing);
      expect(_titles(tester), [
        'Resonance',
        'Midnight City',
        'Strobe',
        'Get Lucky',
      ]);
    });

    testWidgets('the new song says who added it and when; the card counts it', (
      tester,
    ) async {
      await _open(tester);
      expect(_cardLine(tester), 'Curated by Maya · 3 tracks · 12 min');
      await _openSearch(tester);
      await _search(tester, 'get lucky');
      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();
      await _closeSheet(tester);

      expect(find.text('Added by You just now'), findsOneWidget);
      expect(_cardLine(tester), 'Curated by Maya · 4 tracks · 18 min');
      final row = tester.widgetList<EditorTrackRow>(
        find.byType(EditorTrackRow),
      );
      expect(row.last.isRecent, isTrue);
      expect(row.first.isRecent, isFalse);
    });

    testWidgets('the songs that are in the playlist already show as added', (
      tester,
    ) async {
      final backend = FakeAuthBackend()
        ..tracks = [
          trackRow(id: '101', title: 'Resonance', artist: 'HOME'),
          trackRow(id: '555', title: 'Resonance Again', artist: 'Other'),
        ];
      await _open(tester, backend: backend);
      await _openSearch(tester);
      await _search(tester, 'resonance');

      // One *Added* (the song that is there) and one *Add* (the other one).
      expect(find.text('Added'), findsOneWidget);
      expect(find.text('Add'), findsOneWidget);
    });

    testWidgets('a problem of the backend is told in the sheet; the list is '
        'the same', (tester) async {
      final backend = FakeAuthBackend()..addPlaylistTrackAnswer = _serverFails;
      await _open(tester, backend: backend);
      await _openSearch(tester);
      await _search(tester, 'get lucky');

      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();

      expect(find.byType(AppBanner), findsWidgets);
      expect(find.text('Added'), findsNothing);
      await _closeSheet(tester);
      expect(_titles(tester), ['Resonance', 'Midnight City', 'Strobe']);
      expect(_cardLine(tester), 'Curated by Maya · 3 tracks · 12 min');
    });

    testWidgets('the first song of an empty playlist replaces the empty card', (
      tester,
    ) async {
      await _open(tester, playlist: _playlist(tracks: []));
      expect(find.text('No songs yet'), findsOneWidget);
      await _openSearch(tester);
      await _search(tester, 'get lucky');
      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();
      await _closeSheet(tester);

      expect(find.text('No songs yet'), findsNothing);
      expect(_titles(tester), ['Get Lucky']);
      expect(_cardLine(tester), 'Curated by Maya · 1 track · 6 min');
    });

    testWidgets('a song can be added twice in a row; both stay', (
      tester,
    ) async {
      await _open(tester);
      await _openSearch(tester);
      await _search(tester, 'daft');
      await tester.tap(find.text('Add').at(0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add').at(0));
      await tester.pumpAndSettle();
      await _closeSheet(tester);

      expect(_titles(tester), hasLength(5));
      expect(_cardLine(tester), contains('5 tracks'));
    });
  });

  group('the three dots of a song', () {
    Future<void> openMenu(WidgetTester tester, String title) async {
      await tester.tap(find.bySemanticsLabel('More options for $title'));
      await tester.pumpAndSettle();
    }

    testWidgets('open the sheet Remove song with that song', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester);

      await openMenu(tester, 'Midnight City');

      expect(find.text('Remove song'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Midnight City'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('M83'),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets(
      'Remove from playlist takes the song out; the others keep their '
      'order and the card counts',
      (tester) async {
        final handle = tester.ensureSemantics();
        final backend = await _open(tester);
        await openMenu(tester, 'Midnight City');

        await tester.tap(find.text('Remove from playlist'));
        await tester.pumpAndSettle();

        expect(find.text('Remove song'), findsNothing);
        expect(backend.removedPlaylistTracks, ['row-b']);
        expect(_titles(tester), ['Resonance', 'Strobe']);
        expect(_cardLine(tester), 'Curated by Maya · 2 tracks · 8 min');
        // The rows are still 4 apart.
        final rows = find.byType(EditorTrackRow);
        expect(
          tester.getRect(rows.at(1)).top - tester.getRect(rows.at(0)).bottom,
          4,
        );
        handle.dispose();
      },
    );

    testWidgets('the last song removed brings the empty card back', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester, playlist: _playlist(tracks: [_songs().first]));
      await openMenu(tester, 'Resonance');

      await tester.tap(find.text('Remove from playlist'));
      await tester.pumpAndSettle();

      expect(find.byType(EditorTrackRow), findsNothing);
      expect(find.text('No songs yet'), findsOneWidget);
      expect(_cardLine(tester), 'Curated by Maya · 0 tracks');
      handle.dispose();
    });

    testWidgets('a problem keeps the song and says it in the sheet', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final backend = FakeAuthBackend()
        ..removePlaylistTrackAnswer = _serverFails;
      await _open(tester, backend: backend);
      await openMenu(tester, 'Strobe');

      await tester.tap(find.text('Remove from playlist'));
      await tester.pumpAndSettle();

      expect(find.text('Remove song'), findsOneWidget);
      expect(find.byType(AppBanner), findsOneWidget);
      await _closeSheet(tester);
      expect(_titles(tester), ['Resonance', 'Midnight City', 'Strobe']);
      handle.dispose();
    });

    testWidgets('closing the sheet removes nothing', (tester) async {
      final handle = tester.ensureSemantics();
      final backend = await _open(tester);
      await openMenu(tester, 'Strobe');

      await tester.tap(iconNamed('chevron_down.svg'));
      await tester.pumpAndSettle();

      expect(find.text('Remove song'), findsNothing);
      expect(backend.removedPlaylistTracks, isEmpty);
      expect(_titles(tester), hasLength(3));
      handle.dispose();
    });
  });

  group('who may change the songs', () {
    testWidgets('the owner and an editor see Add Track and the three dots', (
      tester,
    ) async {
      for (final role in ['OWNER', 'EDITOR']) {
        await _open(
          tester,
          playlist: _playlist(role: role, requiresLicense: true),
        );

        expect(find.text('Add Track'), findsOneWidget, reason: role);
        expect(iconNamed('more_vertical_13.svg'), findsNWidgets(3));
      }
    });

    testWidgets('a playlist with no license: everybody who sees it may change '
        'it, a viewer too', (tester) async {
      await _open(tester, playlist: _playlist(role: 'VIEWER'));

      expect(find.text('Add Track'), findsOneWidget);
      expect(iconNamed('more_vertical_13.svg'), findsNWidgets(3));
    });

    testWidgets('a viewer of a playlist with the license sees neither; '
        'Collaborator Settings has the whole row', (tester) async {
      await _open(
        tester,
        playlist: _playlist(role: 'VIEWER', requiresLicense: true),
      );

      expect(find.text('Add Track'), findsNothing);
      expect(iconNamed('more_vertical_13.svg'), findsNothing);
      expect(find.byType(EditorTrackRow), findsNWidgets(3));
      expect(tester.getRect(find.byType(EditorCommandBar)).width, 350);
      expect(
        tester.getRect(find.text('Collaborator Settings')).center.dx,
        closeTo(195, 40),
      );
    });

    testWidgets('someone who is not a member of a licensed public playlist '
        'sees neither', (tester) async {
      await _open(
        tester,
        playlist: _playlist(role: null, requiresLicense: true),
      );

      expect(find.text('Add Track'), findsNothing);
      expect(iconNamed('more_vertical_13.svg'), findsNothing);
    });
  });

  group('the Library under the editor', () {
    testWidgets('shows the new count after a change, and does not load again', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final backend = await _open(tester, location: '/playlists');
      // (The only playlist is the big card: the count and the length are two texts.)
      expect(find.text('3 tracks'), findsOneWidget);
      expect(find.text('12 min'), findsOneWidget);
      await tester.tap(find.text('Edit Tracks'));
      await tester.pumpAndSettle();
      await _openSearch(tester);
      await _search(tester, 'get lucky');
      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();
      await _closeSheet(tester);

      GoRouter.of(tester.element(find.byType(EditorCommandBar))).pop();
      await tester.pumpAndSettle();

      expect(find.byType(EditorTrackRow), findsNothing);
      expect(backend.playlistsCalls, 1);
      expect(find.text('4 tracks'), findsOneWidget);
      expect(find.text('18 min'), findsOneWidget);
      expect(find.text('3 tracks'), findsNothing);
      expect(jsonEncode(backend.playlists), contains('Get Lucky'));
      handle.dispose();
    });
  });
}
