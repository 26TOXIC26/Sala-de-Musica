import 'dart:async';
import 'dart:convert';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/playlists/create_playlist_prompt.dart';
import 'package:app/features/playlists/library_view_all.dart';
import 'package:app/features/playlists/playlist_grid_card.dart';
import 'package:app/features/playlists/recently_edited_card.dart';
import 'package:app/features/playlists/shared_playlist_card.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/empty_state.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Library with the playlists of the real backend and with the cases that Figma does not
// draw (mini phase 5.6): loading, a problem and *Try again*, a user with nothing, the seed
// playlist as Bob (owner) and as Alice (editor), more than 4 playlists (*View all*), and
// the three other tabs.

final _now = DateTime.utc(2026, 10, 26, 12);

Future<FakeAuthBackend> _open(
  WidgetTester tester, {
  List<Map<String, Object?>>? playlists,
  FakeAuthBackend? backend,
  Size size = const Size(390, 1300),
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake = backend ?? FakeAuthBackend();
  fake
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  if (playlists != null) fake.playlists = playlists;
  await pumpApp(
    tester,
    location: AppRoutes.playlists,
    adapter: fake.adapter,
    settle: settle,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
  return fake;
}

/// A playlist that the user made, with the time of its last edit.
Map<String, Object?> _mine(
  String id,
  String title, {
  String updated = '2026-10-20T10:00:00Z',
  bool isPublic = true,
  String? role = 'OWNER',
  int members = 1,
  String creatorName = 'Alice Wonder',
  bool requiresLicense = false,
}) => samplePlaylist(
  id: id,
  title: title,
  description: '',
  isPublic: isPublic,
  myRole: role,
  members: members,
  creatorName: creatorName,
  requiresLicense: requiresLicense,
  tracks: [],
  updatedAt: updated,
);

/// Where a word is from the top, to see the order of the cards.
double _top(WidgetTester tester, String text) =>
    tester.getRect(find.text(text)).top;

Future<void> _tab(WidgetTester tester, String label) async {
  // The last tab is cut by the edge of the phone: the row scrolls to it first.
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pump();
}

void main() {
  setUpAll(loadAppFonts);

  group('loading and problems', () {
    testWidgets('while the playlists load: the title and the tabs are there, '
        'with a spinner and no sections', (tester) async {
      final answer = Completer<ResponseBody>();
      final backend = FakeAuthBackend()
        ..playlistsAnswer = (options) => answer.future;
      await _open(tester, backend: backend, settle: false);
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Crate Library'), findsOneWidget);
      expect(find.text('Your Playlists'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is CircularProgressIndicator &&
              widget.semanticsLabel == 'Loading playlists',
        ),
        findsOneWidget,
      );
      expect(find.byType(RecentlyEditedCard), findsNothing);
      expect(find.byType(CreatePlaylistPrompt), findsNothing);
      // The spinner is in the middle, 32 under the place of the first section (y 198).
      final spinner = tester.getRect(find.byType(CircularProgressIndicator));
      expect(spinner.top, 198 + 32);
      expect(spinner.center.dx, 195);

      answer.complete(jsonAnswer(jsonEncode([samplePlaylist()]), 200));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(RecentlyEditedCard), findsOneWidget);
    });

    testWidgets('a server that is off: a banner with Try again, and the tabs '
        'stay', (tester) async {
      final backend = FakeAuthBackend()
        ..playlistsAnswer = (options) async =>
            throw DioException.connectionError(
              requestOptions: options,
              reason: 'The server is off (a fake, for the test).',
            );
      await _open(tester, backend: backend);

      expect(find.byType(AppBanner), findsOneWidget);
      // The banner has 20 at each side, like the sections.
      final banner = tester.getRect(find.byType(AppBanner));
      expect(banner.left, 20);
      expect(banner.width, 350);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Crate Library'), findsOneWidget);
      expect(find.byType(RecentlyEditedCard), findsNothing);
      expect(find.byType(CreatePlaylistPrompt), findsNothing);
    });

    testWidgets('Try again loads the playlists again, and they show', (
      tester,
    ) async {
      var serverIsBack = false;
      final backend = FakeAuthBackend()
        ..playlistsAnswer = (options) async {
          if (!serverIsBack) {
            throw DioException.connectionError(
              requestOptions: options,
              reason: 'The server is off (a fake, for the test).',
            );
          }
          return jsonAnswer(jsonEncode([samplePlaylist(title: 'Back')]), 200);
        };
      await _open(tester, backend: backend);
      expect(find.text('Try again'), findsOneWidget);

      serverIsBack = true;
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(AppBanner), findsNothing);
      expect(find.text('Back'), findsOneWidget);
      expect(backend.playlistsCalls, 2);
    });

    testWidgets('the page asks for the playlists once, when it opens', (
      tester,
    ) async {
      final backend = await _open(tester);
      await _tab(tester, 'Shared With You');
      await _tab(tester, 'Public Crates');
      await _tab(tester, 'Your Playlists');

      expect(backend.playlistsCalls, 1);
    });
  });

  group('a user with nothing', () {
    testWidgets('no playlist: "No playlists yet", and only the card that asks '
        'for one', (tester) async {
      await _open(tester, playlists: []);

      expect(find.text('No playlists yet'), findsOneWidget);
      expect(find.byType(RecentlyEditedCard), findsNothing);
      expect(find.text('YOUR PLAYLISTS'), findsNothing);
      expect(find.text('SHARED WITH YOU'), findsNothing);
      expect(find.byType(CreatePlaylistPrompt), findsOneWidget);
      // The card that asks is right under the tabs (24).
      expect(
        tester.getRect(find.byType(CreatePlaylistPrompt)).top,
        138 + 36 + 24,
      );
    });

    testWidgets('every other tab says that there is nothing', (tester) async {
      await _open(tester, playlists: []);

      await _tab(tester, 'Shared With You');
      expect(find.text('Nothing shared yet'), findsOneWidget);
      expect(
        find.text('Playlists that friends let you edit show up here.'),
        findsOneWidget,
      );
      expect(iconNamed('users_40.svg'), findsOneWidget);
      expect(find.byType(EmptyState), findsOneWidget);
      await _tab(tester, 'Recently Edited');
      expect(find.text('Nothing edited yet'), findsOneWidget);
      expect(
        find.text('Make a playlist and it shows up here.'),
        findsOneWidget,
      );
      expect(iconNamed('search_x_40.svg'), findsOneWidget);
      await _tab(tester, 'Public Crates');
      expect(find.text('No public crates'), findsOneWidget);
      expect(find.text('Public playlists show up here.'), findsOneWidget);
      expect(iconNamed('search_x_40.svg'), findsOneWidget);
      expect(find.byType(CreatePlaylistPrompt), findsNothing);
    });
  });

  group('the seed playlist of the real backend', () {
    testWidgets(
      'as Bob (the owner): the big card, 1 list, nothing else but the '
      'card that asks for a playlist',
      (tester) async {
        await _open(tester, playlists: [samplePlaylist(myRole: 'OWNER')]);

        expect(find.text('1 curated list · 1 collaborative'), findsOneWidget);
        expect(find.byType(RecentlyEditedCard), findsOneWidget);
        expect(find.text('Late Night Coding Radio'), findsOneWidget);
        expect(find.text('Collaborative crate · 2 members'), findsOneWidget);
        expect(find.text('3 tracks'), findsOneWidget);
        expect(find.text('12 min'), findsOneWidget);
        // The playlist is in the big card; it is not repeated under it.
        expect(find.text('YOUR PLAYLISTS'), findsNothing);
        expect(find.byType(PlaylistGridCard), findsNothing);
        expect(find.byType(CreatePlaylistPrompt), findsOneWidget);
      },
    );

    testWidgets('as Alice (an editor): the big card too (she can edit); '
        'Shared With You has it, with the name of Bob', (tester) async {
      await _open(tester, playlists: [samplePlaylist(myRole: 'EDITOR')]);

      expect(find.byType(RecentlyEditedCard), findsOneWidget);
      expect(find.byType(SharedPlaylistCard), findsNothing);

      await _tab(tester, 'Shared With You');

      expect(find.byType(RecentlyEditedCard), findsNothing);
      expect(find.text('SHARED WITH YOU'), findsOneWidget);
      expect(find.text('1 crate'), findsOneWidget);
      expect(find.byType(SharedPlaylistCard), findsOneWidget);
      expect(
        find.textContaining(
          'Curated by Bob Dylan · 1 collaborator',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(find.text('Everyone can edit'), findsOneWidget);
    });

    testWidgets('the numbers: 3 tracks and the sum of their length '
        '(3 songs of 240 seconds = 720 seconds = 12 minutes)', (tester) async {
      await _open(
        tester,
        playlists: [
          _mine('old', 'Older', updated: '2026-10-01T10:00:00Z'),
          samplePlaylist(myRole: 'OWNER'),
        ],
      );

      // The seed playlist is the newest: it is the big card; the older one is in the grid.
      expect(find.text('3 tracks'), findsOneWidget);
      expect(find.text('12 min'), findsOneWidget);
      expect(find.text('0 tracks'), findsOneWidget);
    });
  });

  group('a viewer', () {
    testWidgets(
      'has no big card (a viewer cannot edit), but the playlist is in '
      'Shared With You on the first tab',
      (tester) async {
        await _open(
          tester,
          playlists: [
            _mine(
              'v',
              'Read only',
              role: 'VIEWER',
              requiresLicense: true,
              members: 3,
            ),
          ],
        );

        expect(find.byType(RecentlyEditedCard), findsNothing);
        expect(find.text('RECENTLY EDITED'), findsNothing);
        expect(find.text('SHARED WITH YOU'), findsOneWidget);
        expect(find.byType(SharedPlaylistCard), findsOneWidget);
        // With the license the pill *Everyone can edit* is not there.
        expect(find.text('Everyone can edit'), findsNothing);
      },
    );

    testWidgets('a playlist with the license has a closed card padlock: no '
        'open padlock on the big card', (tester) async {
      await _open(
        tester,
        playlists: [_mine('p', 'With license', requiresLicense: true)],
      );

      expect(find.byType(RecentlyEditedCard), findsOneWidget);
      expect(iconNamed('lock_open_14.svg'), findsNothing);
    });
  });

  group('a user with many playlists', () {
    List<Map<String, Object?>> six() => [
      for (var i = 1; i <= 6; i++)
        _mine('p$i', 'Playlist $i', updated: '2026-10-2${i}T10:00:00Z'),
    ];

    testWidgets('the newest is the big card; the grid has the next 4 and a '
        'link View all (5) for the rest', (tester) async {
      await _open(tester, playlists: six());

      expect(find.text('Playlist 6'), findsOneWidget);
      expect(find.byType(RecentlyEditedCard), findsOneWidget);
      final cards = find.byType(PlaylistGridCard);
      expect(cards, findsNWidgets(4));
      expect(find.text('Playlist 5'), findsOneWidget);
      expect(find.text('Playlist 2'), findsOneWidget);
      expect(find.text('Playlist 1'), findsNothing);
      expect(find.text('View all (5)'), findsOneWidget);
    });

    testWidgets('View all shows every playlist, and the link goes away', (
      tester,
    ) async {
      await _open(tester, playlists: six());

      await tester.tap(find.text('View all (5)'));
      await tester.pump();

      expect(find.byType(PlaylistGridCard), findsNWidgets(5));
      expect(find.text('Playlist 1'), findsOneWidget);
      expect(find.byType(LibraryViewAll), findsNothing);
    });

    testWidgets('exactly 4 in the grid: no link', (tester) async {
      await _open(tester, playlists: six().take(5).toList());

      expect(find.byType(PlaylistGridCard), findsNWidgets(4));
      expect(find.byType(LibraryViewAll), findsNothing);
    });

    testWidgets('the grid is in rows of two, the newest first', (tester) async {
      await _open(tester, playlists: six());

      final cards = find.byType(PlaylistGridCard);
      final positions = [
        for (var i = 0; i < 4; i++) tester.getTopLeft(cards.at(i)),
      ];
      expect(positions[0].dy, positions[1].dy);
      expect(positions[2].dy, greaterThan(positions[0].dy));
      expect(positions[1].dx, greaterThan(positions[0].dx));
      expect(positions[2].dx, positions[0].dx);
      expect(find.text('Playlist 5'), findsOneWidget);
      expect(_top(tester, 'Playlist 5'), lessThan(_top(tester, 'Playlist 3')));
      // Rows: (5, 4) then (3, 2).
      expect(_top(tester, 'Playlist 5'), _top(tester, 'Playlist 4'));
      expect(_top(tester, 'Playlist 3'), _top(tester, 'Playlist 2'));
    });
  });

  group('the big card for other playlists', () {
    testWidgets('a playlist with one person in it is a Solo crate', (
      tester,
    ) async {
      await _open(tester, playlists: [_mine('solo', 'Just me', members: 1)]);

      expect(find.text('Solo crate'), findsOneWidget);
      expect(find.textContaining('Collaborative crate'), findsNothing);
      expect(find.text('1 curated list · 0 collaborative'), findsOneWidget);
    });

    testWidgets('songs with no length: only the count, no dot and no '
        'minutes', (tester) async {
      final row = _mine('flat', 'No length');
      row['tracks'] = [samplePlaylistTrack(duration: 0)];
      row['tracks_count'] = 1;
      await _open(tester, playlists: [row]);

      expect(find.text('1 track'), findsOneWidget);
      expect(find.text('·'), findsNothing);
      expect(find.textContaining('min'), findsNothing);
    });

    testWidgets('songs that last a few seconds are still 1 min', (
      tester,
    ) async {
      final row = _mine('short', 'Very short');
      row['tracks'] = [samplePlaylistTrack(duration: 3)];
      row['tracks_count'] = 1;
      await _open(tester, playlists: [row]);

      expect(find.text('1 min'), findsOneWidget);
    });
  });

  group('the other tabs', () {
    final mixed = [
      _mine('mine-new', 'Mine, new', updated: '2026-10-25T10:00:00Z'),
      _mine(
        'mine-old',
        'Mine, old',
        updated: '2026-10-01T10:00:00Z',
        isPublic: false,
      ),
      _mine(
        'shared',
        'Shared one',
        role: 'EDITOR',
        updated: '2026-10-10T10:00:00Z',
        creatorName: 'Julian K.',
        members: 3,
      ),
      _mine(
        'seen',
        'Only seen',
        role: null,
        updated: '2026-10-24T10:00:00Z',
        creatorName: 'Stranger',
      ),
      _mine(
        'seen-private',
        'Hidden',
        role: null,
        updated: '2026-10-23T10:00:00Z',
        isPublic: false,
      ),
    ];

    testWidgets('Shared With You: only the playlists that others made and the '
        'user is in', (tester) async {
      await _open(tester, playlists: mixed);
      await _tab(tester, 'Shared With You');

      expect(find.text('SHARED WITH YOU'), findsOneWidget);
      expect(find.text('1 crate'), findsOneWidget);
      expect(find.text('Shared one'), findsOneWidget);
      expect(find.text('Mine, new'), findsNothing);
      expect(find.text('Only seen'), findsNothing);
      expect(find.byType(CreatePlaylistPrompt), findsNothing);
      expect(
        find.textContaining(
          'Curated by Julian K. · 2 collaborators',
          findRichText: true,
        ),
        findsOneWidget,
      );
    });

    testWidgets('Shared With You: the cards are 8 apart, 8 under the heading', (
      tester,
    ) async {
      await _open(
        tester,
        playlists: [
          for (var i = 1; i <= 3; i++)
            _mine(
              's$i',
              'Shared $i',
              role: 'VIEWER',
              updated: '2026-10-1${i}T10:00:00Z',
              members: 3,
              creatorName: 'Julian K.',
            ),
        ],
      );
      await _tab(tester, 'Shared With You');

      expect(tester.getRect(find.text('SHARED WITH YOU')).top, 198);
      final cards = find.byType(SharedPlaylistCard);
      expect(cards, findsNWidgets(3));
      expect(tester.getTopLeft(cards.at(0)).dy, 226);
      expect(tester.getTopLeft(cards.at(1)).dy, 226 + 135 + 8);
      expect(tester.getTopLeft(cards.at(2)).dy, 226 + 2 * (135 + 8));
      expect(find.text('3 crates'), findsOneWidget);
    });

    testWidgets('a shared playlist with only its creator has no number of '
        'collaborators', (tester) async {
      await _open(
        tester,
        playlists: [_mine('x', 'Almost alone', role: 'VIEWER', members: 1)],
      );
      await _tab(tester, 'Shared With You');

      expect(
        find.textContaining('collaborator', findRichText: true),
        findsNothing,
      );
      expect(
        find.textContaining('Curated by Alice Wonder', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('Recently Edited: every playlist of the library, the newest '
        'first, in a grid (a playlist that is only seen is not there)', (
      tester,
    ) async {
      await _open(tester, playlists: mixed);
      await _tab(tester, 'Recently Edited');

      expect(find.text('RECENTLY EDITED'), findsOneWidget);
      // The icon of the heading is the one of the big card, in its light blue.
      expectSize(tester, iconNamed('laptop_check_17.svg'), 16.5, 13.5);
      expect(
        iconColor(tester, 'laptop_check_17.svg'),
        const ColorFilter.mode(AppColors.statusWarning, BlendMode.srcIn),
      );
      expect(find.byType(PlaylistGridCard), findsNWidgets(3));
      expect(find.byType(RecentlyEditedCard), findsNothing);
      // The grid is 8 under the heading (20 high) that starts at y 198.
      expect(tester.getTopLeft(find.byType(PlaylistGridCard).first).dy, 226);
      expect(
        _top(tester, 'Mine, new'),
        lessThanOrEqualTo(_top(tester, 'Shared one')),
      );
      expect(find.text('Mine, old'), findsOneWidget);
      expect(find.text('Only seen'), findsNothing);
      expect(find.text('Hidden'), findsNothing);
      // The three cards: new and shared on the first row, old on the second.
      final cards = find.byType(PlaylistGridCard);
      expect(
        tester.getTopLeft(cards.at(0)).dy,
        tester.getTopLeft(cards.at(1)).dy,
      );
      expect(
        tester.getTopLeft(cards.at(2)).dy,
        greaterThan(tester.getTopLeft(cards.at(0)).dy),
      );
    });

    testWidgets('Public Crates: every public playlist, the ones that are only '
        'seen too; a private one is not there', (tester) async {
      await _open(tester, playlists: mixed);
      await _tab(tester, 'Public Crates');

      expect(find.text('PUBLIC CRATES'), findsOneWidget);
      expect(tester.getTopLeft(find.byType(PlaylistGridCard).first).dy, 226);
      expect(find.byType(PlaylistGridCard), findsNWidgets(3));
      expect(find.text('Mine, new'), findsOneWidget);
      expect(find.text('Shared one'), findsOneWidget);
      expect(find.text('Only seen'), findsOneWidget);
      expect(find.text('Mine, old'), findsNothing);
      expect(find.text('Hidden'), findsNothing);
    });

    testWidgets('a playlist that is only seen is not counted in the library '
        '(the line under the title)', (tester) async {
      await _open(tester, playlists: mixed);

      // 3 playlists of the user (2 made, 1 shared); the shared one has 3 people.
      expect(find.text('3 curated lists · 1 collaborative'), findsOneWidget);
    });

    testWidgets('going back to the first tab shows the first tab again', (
      tester,
    ) async {
      await _open(tester, playlists: mixed);
      await _tab(tester, 'Public Crates');
      await _tab(tester, 'Your Playlists');

      expect(find.byType(RecentlyEditedCard), findsOneWidget);
      expect(find.text('PUBLIC CRATES'), findsNothing);
      expect(find.byType(CreatePlaylistPrompt), findsOneWidget);
    });
  });
}
