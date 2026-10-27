import 'package:app/app/router/app_routes.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/playlists/playlist_editor_page.dart';
import 'package:app/features/playlists/playlists_page.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Library opens the editor (mini phase 5.9): a tap on a card of the grid, on a wide card
// and on *Edit Tracks* opens `/playlists/<id>` over the Library, in the same tab (the address
// of the router is `/playlists/<id>`, so a browser shows it too).

final _now = DateTime.utc(2026, 10, 27, 12);

List<Map<String, Object?>> _playlists() => [
  samplePlaylist(
    id: 'late',
    title: 'Late Night Synthesis',
    description: '',
    myRole: 'OWNER',
    members: 2,
    tracks: [],
    updatedAt: '2026-10-27T11:58:00Z',
  ),
  samplePlaylist(
    id: 'pour',
    title: 'Morning Pour Over',
    description: 'Acoustic · Solo',
    myRole: 'OWNER',
    members: 1,
    tracks: [],
    updatedAt: '2026-10-26T09:00:00Z',
  ),
  samplePlaylist(
    id: 'loft',
    title: 'Brooklyn Loft Crate',
    description: '',
    creatorName: 'Julian K.',
    myRole: 'VIEWER',
    members: 3,
    tracks: [],
    updatedAt: '2026-10-20T09:00:00Z',
  ),
];

Future<(FakeAuthBackend, GoRouter)> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 1300);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..playlists = _playlists()
    ..playlistMembers = {};
  final router = await pumpApp(
    tester,
    location: AppRoutes.playlists,
    adapter: backend.adapter,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
  return (backend, router);
}

/// The address of the router now.
String _address(GoRouter router) {
  return router.routerDelegate.currentConfiguration.uri.path;
}

/// The id of the playlist of the editor that is open, or `null` when no editor is open.
String? _openEditor(WidgetTester tester) {
  final pages = find.byType(PlaylistEditorPage);
  return pages.evaluate().isEmpty
      ? null
      : tester.widget<PlaylistEditorPage>(pages).playlistId;
}

void main() {
  setUpAll(loadAppFonts);

  group('the cards open the editor', () {
    testWidgets(
      'a tap on a card of the grid opens the editor of that playlist',
      (tester) async {
        final (backend, router) = await _open(tester);

        await tester.tap(find.text('Morning Pour Over'));
        await tester.pumpAndSettle();

        expect(_openEditor(tester), 'pour');
        expect(_address(router), '/playlists/pour');
        expect(find.byType(PlaylistEditorPage), findsOneWidget);
        expect(find.text('Morning Pour Over'), findsWidgets);
        expect(backend.log, contains(startsWith('GET playlists/pour/ ')));
        expect(
          backend.log,
          contains(startsWith('GET playlists/pour/members/ ')),
        );
      },
    );

    testWidgets('a tap on a wide card (Shared With You) opens its editor', (
      tester,
    ) async {
      final (_, router) = await _open(tester);

      await tester.tap(find.text('Brooklyn Loft Crate'));
      await tester.pumpAndSettle();

      expect(_openEditor(tester), 'loft');
      expect(_address(router), '/playlists/loft');
      expect(find.byType(PlaylistEditorPage), findsOneWidget);
    });

    testWidgets(
      'Edit Tracks of the big card opens the editor of the playlist of the '
      'card',
      (tester) async {
        final (_, router) = await _open(tester);

        await tester.tap(find.text('Edit Tracks'));
        await tester.pumpAndSettle();

        expect(_openEditor(tester), 'late');
        expect(_address(router), '/playlists/late');
        expect(find.byType(PlaylistEditorPage), findsOneWidget);
      },
    );

    testWidgets('the cards of the other tabs open it too', (tester) async {
      final (_, router) = await _open(tester);
      await tester.tap(find.text('Recently Edited'));
      await tester.pump();

      await tester.tap(find.text('Morning Pour Over'));
      await tester.pumpAndSettle();

      expect(_openEditor(tester), 'pour');
      expect(_address(router), '/playlists/pour');
    });

    testWidgets('the play buttons and the three dots do not open it', (
      tester,
    ) async {
      final (_, router) = await _open(tester);

      await tester.tap(iconNamed('play_9.svg').first);
      await tester.pump();
      await tester.tap(iconNamed('dots_13.svg'));
      await tester.pump();
      await tester.tap(find.text('Play Crate'));
      await tester.pump();

      expect(_openEditor(tester), isNull);
      expect(find.byType(PlaylistEditorPage), findsNothing);
      expect(_address(router), '/playlists');
    });
  });

  group('back to the Library', () {
    testWidgets(
      'the Library is under the editor: going back shows it again, with its '
      'cards',
      (tester) async {
        final (backend, router) = await _open(tester);
        await tester.tap(find.text('Morning Pour Over'));
        await tester.pumpAndSettle();

        router.pop();
        await tester.pumpAndSettle();

        expect(_openEditor(tester), isNull);
        expect(_address(router), '/playlists');
        // The Library was kept: its list was not asked for again.
        expect(
          backend.log.where((line) => line.startsWith('GET playlists/ ')),
          hasLength(1),
        );
        expect(find.byType(PlaylistsPage), findsOneWidget);
        expect(find.byType(PlaylistEditorPage), findsNothing);
        expect(find.text('Morning Pour Over'), findsOneWidget);
      },
    );

    testWidgets(
      'the bottom bar stays while the editor is open, with Playlists open',
      (tester) async {
        await _open(tester);
        await tester.tap(find.text('Morning Pour Over'));
        await tester.pumpAndSettle();

        expect(find.byType(AppBottomBar), findsOneWidget);
        expect(
          tester.widget<AppBottomBar>(find.byType(AppBottomBar)).currentIndex,
          2,
        );
      },
    );
  });
}
