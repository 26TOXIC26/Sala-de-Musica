import 'package:app/app/theme/app_colors.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/playlists/editor_command_bar.dart';
import 'package:app/features/playlists/editor_header_card.dart';
import 'package:app/features/playlists/editor_queue_heading.dart';
import 'package:app/features/playlists/editor_sync_banner.dart';
import 'package:app/features/playlists/editor_track_row.dart';
import 'package:app/features/playlists/playlist_editor_page.dart';
import 'package:app/features/playlists/playlists_page.dart';
import 'package:app/features/profile/my_avatar.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:app/shared/widgets/app_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The editor of a playlist (mini phases 5.8 and 5.9), with the playlist of the Figma frame
// "Collaborative Playlist Editor" (`1:2`), 390 wide, loaded from the fake backend. The frame has
// more than the app can fill (*Sara is editing*, the bar of the pending sync, the notes on two
// songs, the card *Order Conflict Resolved*), and the bar *Real-time sync active* waits for the
// socket (5.13): the page does not draw them, so everything under the card is higher in the
// page than in the frame.

const _id = 'figma-playlist';
const _address = '/playlists/$_id';

/// The time of the tests: the first song was added 2 minutes before.
final _now = DateTime.utc(2026, 10, 27, 12);

/// The playlist of the Figma frame, as the backend gives it (6 people: 4 faces and +2).
Map<String, Object?> figmaPlaylist(String myId) => samplePlaylist(
  id: _id,
  title: 'Late Night Synthesis',
  description: '',
  creator: 'u-maya',
  creatorName: 'Maya',
  myRole: 'OWNER',
  members: 6,
  tracksCount: 28,
  tracks: [
    samplePlaylistTrack(
      id: 't1',
      title: 'Nightcall',
      artist: 'Kavinsky',
      duration: 258,
      position: 1000,
      addedBy: 'u-sara',
      addedByName: 'Sara',
      addedAt: '2026-10-27T11:58:00Z',
    ),
    samplePlaylistTrack(
      id: 't2',
      title: 'Resonance',
      artist: 'HOME',
      duration: 212,
      position: 2000,
      addedBy: 'u-devon',
      addedByName: 'Devon',
      addedAt: '2026-10-26T09:00:00Z',
    ),
    samplePlaylistTrack(
      id: 't3',
      title: 'Midnight City',
      artist: 'M83',
      duration: 243,
      position: 3000,
      addedBy: 'u-julian',
      addedByName: 'Julian',
      addedAt: '2026-10-25T09:00:00Z',
    ),
    samplePlaylistTrack(
      id: 't4',
      title: 'Awake',
      artist: 'Tycho',
      duration: 283,
      position: 4000,
      addedBy: myId,
      addedByName: 'Maya',
      addedAt: '2026-10-24T09:00:00Z',
    ),
  ],
);

/// The six people of the playlist.
List<Map<String, Object?>> figmaMembers() => [
  samplePlaylistMember(id: 'm1', user: 'u-maya', userName: 'Maya'),
  samplePlaylistMember(
    id: 'm2',
    user: 'u-sara',
    userName: 'Sara',
    role: 'EDITOR',
  ),
  samplePlaylistMember(
    id: 'm3',
    user: 'u-julian',
    userName: 'Julian',
    role: 'EDITOR',
  ),
  samplePlaylistMember(
    id: 'm4',
    user: 'u-devon',
    userName: 'Devon',
    role: 'EDITOR',
  ),
  samplePlaylistMember(
    id: 'm5',
    user: 'u-elena',
    userName: 'Elena',
    role: 'VIEWER',
  ),
  samplePlaylistMember(
    id: 'm6',
    user: 'u-kai',
    userName: 'Kai',
    role: 'VIEWER',
  ),
];

Future<FakeAuthBackend> _open(
  WidgetTester tester, {
  Size size = const Size(390, 1000),
  String location = _address,
  FakeAuthBackend? backend,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake = backend ?? FakeAuthBackend();
  fake
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  if (backend == null) {
    fake
      ..playlists = [figmaPlaylist('${fake.profile['id']}')]
      ..playlistMembers = {_id: figmaMembers()};
  }
  await pumpApp(
    tester,
    location: location,
    adapter: fake.adapter,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
  return fake;
}

void main() {
  setUpAll(loadAppFonts);

  group('the page in the app', () {
    testWidgets('/playlists/<id> opens the editor, inside the Playlists tab', (
      tester,
    ) async {
      await _open(tester);

      expect(find.byType(PlaylistEditorPage), findsOneWidget);
      // The Library page is under it, in the same tab.
      expect(find.byType(PlaylistsPage), findsNothing);
      expect(
        tester.widget<AppBottomBar>(find.byType(AppBottomBar)).currentIndex,
        2,
      );
    });

    testWidgets(
      'the page asks the backend for the playlist of the address, and for its '
      'people, once each',
      (tester) async {
        final backend = await _open(tester);

        expect(backend.playlistDetailCalls, 1);
        expect(backend.playlistMembersCalls, 1);
        expect(backend.log, contains(startsWith('GET playlists/$_id/ ')));
        expect(
          backend.log,
          contains(startsWith('GET playlists/$_id/members/ ')),
        );
      },
    );

    testWidgets(
      'a tap on the Playlists tab of the bar goes back to the Library',
      (tester) async {
        await _open(tester);

        await tester.tap(
          find.descendant(
            of: find.byType(AppBottomBar),
            matching: find.text('Playlists'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PlaylistsPage), findsOneWidget);
        expect(find.byType(PlaylistEditorPage), findsNothing);
      },
    );

    testWidgets('a user who is not signed in goes to Welcome', (tester) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await pumpApp(tester, location: _address, signedIn: false);

      expect(find.byType(PlaylistEditorPage), findsNothing);
    });
  });

  group('the places (Figma 1:2)', () {
    testWidgets(
      'the header is the one of the tabs: 64 high, Playlists, the photo of '
      'the user',
      (tester) async {
        await _open(tester);

        expect(
          tester.getRect(find.byType(AppHeader)),
          const Rect.fromLTWH(0, 0, 390, 64),
        );
        expect(
          find.descendant(
            of: find.byType(AppHeader),
            matching: find.text('Playlists'),
          ),
          findsOneWidget,
        );
        expect(find.byType(MyAvatar), findsOneWidget);
      },
    );

    testWidgets(
      'the card is 16 under the header, 20 from the sides: 350 x 128',
      (tester) async {
        await _open(tester);

        expect(
          tester.getRect(find.byType(EditorHeaderCard)),
          const Rect.fromLTWH(20, 80, 350, 128),
        );
      },
    );

    testWidgets('the heading of the list is 16 under the card', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(EditorQueueHeading)),
        const Rect.fromLTWH(20, 224, 350, 20),
      );
    });

    testWidgets(
      'the songs: 4 under the heading, 4 apart, with the heights of Figma',
      (tester) async {
        await _open(tester);

        final rows = find.byType(EditorTrackRow);
        expect(rows, findsNWidgets(4));
        expect(
          tester.getRect(rows.at(0)),
          const Rect.fromLTWH(20, 248, 350, 74),
        );
        expect(
          tester.getRect(rows.at(1)),
          const Rect.fromLTWH(20, 326, 350, 72),
        );
        expect(
          tester.getRect(rows.at(2)),
          const Rect.fromLTWH(20, 402, 350, 72),
        );
        expect(
          tester.getRect(rows.at(3)),
          const Rect.fromLTWH(20, 478, 350, 72),
        );
      },
    );

    testWidgets('the two big buttons are 24 under the last song: 350 x 48', (
      tester,
    ) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(EditorCommandBar)),
        const Rect.fromLTWH(20, 574, 350, 48),
      );
    });

    testWidgets(
      'the bar Real-time sync active is not drawn: it waits for the socket (5.13)',
      (tester) async {
        await _open(tester);

        expect(find.byType(EditorSyncBanner), findsNothing);
        expect(find.text('Real-time sync active'), findsNothing);
        expect(find.text('Live'), findsNothing);
      },
    );
  });

  group('the words come from the backend', () {
    testWidgets(
      'the card: the title, who made it, the number and the length, the '
      'faces and the button',
      (tester) async {
        await _open(tester);

        for (final text in [
          'Late Night Synthesis',
          'Public',
          'M',
          'S',
          'J',
          'D',
          '+2',
          '6 Members',
        ]) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
        // 258 + 212 + 243 + 283 = 996 seconds: 17 minutes.
        expect(
          tester
              .widget<RichText>(
                find.textContaining('Curated by', findRichText: true),
              )
              .text
              .toPlainText(),
          'Curated by Maya · 28 tracks · 17 min',
        );
      },
    );

    testWidgets(
      'the songs: the title, the length, the artist and who added it',
      (tester) async {
        await _open(tester);

        for (final text in [
          'Nightcall',
          '4:18',
          'Kavinsky',
          'Added by Sara 2m ago',
          'Resonance',
          '3:32',
          'HOME',
          'Added by Devon',
          'Midnight City',
          '4:03',
          'M83',
          'Added by Julian',
          'Awake',
          '4:43',
          'Tycho',
          'Added by You',
        ]) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
      },
    );

    testWidgets(
      'only the first song was added a short while ago: green, with a dot',
      (tester) async {
        await _open(tester);

        expect(
          styleOf(tester, 'Added by Sara 2m ago').color,
          AppColors.statusSuccess,
        );
        for (final text in [
          'Added by Devon',
          'Added by Julian',
          'Added by You',
        ]) {
          expect(styleOf(tester, text).color, AppColors.textSoft, reason: text);
        }
      },
    );

    testWidgets('the songs are in the order of the backend', (tester) async {
      await _open(tester);

      final tops = [
        for (final title in [
          'Nightcall',
          'Resonance',
          'Midnight City',
          'Awake',
        ])
          tester.getRect(find.text(title)).top,
      ];
      expect(tops, [...tops]..sort());
    });

    testWidgets('nothing that the backend cannot give', (tester) async {
      await _open(tester);

      for (final text in [
        'Sara is editing',
        'pending sync',
        'Changes stored locally offline',
        'Retry',
        'moved this up',
        'listening now',
        'Queueing upload',
        'Odyssey',
        'Order Conflict Resolved',
        'Acknowledge',
        'View History',
      ]) {
        expect(find.textContaining(text), findsNothing, reason: text);
      }
    });
  });

  group('the buttons', () {
    testWidgets('every button can be tapped and does nothing yet', (
      tester,
    ) async {
      await _open(tester);

      for (final target in [
        iconNamed('share_15.svg'),
        iconNamed('sliders_14.svg'),
        find.text('6 Members'),
        iconNamed('more_vertical_13.svg').first,
        find.text('Collaborator Settings'),
        find.text('Add Track'),
      ]) {
        await tester.tap(target, warnIfMissed: false);
        await tester.pump();
      }

      expect(tester.takeException(), isNull);
      expect(find.byType(PlaylistEditorPage), findsOneWidget);
    });
  });

  group('small windows', () {
    testWidgets(
      'a short window scrolls the page, without any overflow; the end of the '
      'page is 24 over the bottom bar',
      (tester) async {
        await _open(tester, size: const Size(390, 400));
        final bar = tester.getRect(find.byType(AppBottomBar));

        await tester.drag(find.text('QUEUE ORDER'), const Offset(0, -3000));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(find.byType(AppHeader)),
          const Rect.fromLTWH(0, 0, 390, 64),
        );
        expect(
          bar.top - tester.getRect(find.byType(EditorCommandBar)).bottom,
          closeTo(24, 0.5),
        );
      },
    );

    testWidgets('a narrow phone (320) does not overflow', (tester) async {
      await _open(tester, size: const Size(320, 700));

      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byType(EditorHeaderCard)).width, 280);
      expect(tester.getRect(find.byType(EditorCommandBar)).width, 280);
    });
  });
}
