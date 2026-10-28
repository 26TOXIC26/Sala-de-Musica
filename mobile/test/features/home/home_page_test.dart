import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/events/create_room_page.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/home/beacon_card.dart';
import 'package:app/features/home/community_queue_card.dart';
import 'package:app/features/home/home_event_card.dart';
import 'package:app/features/home/home_greeting.dart';
import 'package:app/features/home/home_page.dart';
import 'package:app/features/home/home_section_heading.dart';
import 'package:app/features/home/quick_actions.dart';
import 'package:app/features/home/taste_row.dart';
import 'package:app/features/playlists/new_playlist_sheet.dart';
import 'package:app/features/playlists/playlist_editor_page.dart';
import 'package:app/shared/widgets/app_header.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Home page, its top (mini phase 6.1), on a phone of 390 like the Figma frame `1:779`:
// the header, then 16 under it the greeting (y 80), the card of a live room (y 140) and the
// three buttons (y 243).

final _evening = DateTime(2026, 10, 27, 20);

Future<(FakeAuthBackend, GoRouter)> _open(
  WidgetTester tester, {
  FakeAuthBackend? backend,
  DateTime? now,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake = backend ?? FakeAuthBackend();
  fake
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  final router = await pumpApp(
    tester,
    adapter: fake.adapter,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => now ?? _evening)],
  );
  return (fake, router);
}

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the places (Figma 1:779)', () {
    testWidgets('the header: Music Room and Home, 64 high', (tester) async {
      await _open(tester);

      expect(find.byType(HomePage), findsOneWidget);
      expect(
        tester.getRect(find.byType(AppHeader)),
        const Rect.fromLTWH(0, 0, 390, 64),
      );
      expect(find.text('Music Room'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppHeader),
          matching: find.text('Home'),
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'the page is under the bottom bar: no safe space at the bottom, 24 at the end of the scroll',
      (tester) async {
        await _open(tester);

        final safe = tester.widget<SafeArea>(
          find
              .descendant(
                of: find.byType(HomePage),
                matching: find.byType(SafeArea),
              )
              .first,
        );
        expect(safe.bottom, isFalse);
        final scroll = tester.widget<SingleChildScrollView>(
          find.descendant(
            of: find.byType(HomePage),
            matching: find.byType(SingleChildScrollView),
          ),
        );
        // The 68 of the bar of the tabs (the page is under it), and 24 more at the end.
        expect(scroll.padding, const EdgeInsets.only(top: 16, bottom: 68 + 24));
      },
    );

    testWidgets('the card shows sample words until 6.3', (tester) async {
      await _open(tester);

      expect(find.text('Sunday Rooftop Session'), findsOneWidget);
      expect(find.text('120 M AWAY'), findsOneWidget);
      expect(find.text('Playing: Tom Misch'), findsOneWidget);
    });

    testWidgets('the greeting at (20, 80), 350 x 48', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(HomeGreeting)),
        const Rect.fromLTWH(20, 80, 350, 48),
      );
    });

    testWidgets('the card at (20, 140), 350 x 91', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(BeaconCard)),
        const Rect.fromLTWH(20, 140, 350, 91),
      );
    });

    testWidgets('the three buttons at (20, 243), 350 x 81', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(QuickActions)),
        const Rect.fromLTWH(20, 243, 350, 81),
      );
    });

    testWidgets('the style guide has no link on the Home page any more', (
      tester,
    ) async {
      await _open(tester);

      expect(find.textContaining('style guide'), findsNothing);
      expect(find.textContaining('Phase 6'), findsNothing);
    });
  });

  group('the words', () {
    testWidgets('the evening: Good evening and the first name of the profile', (
      tester,
    ) async {
      await _open(tester);

      expect(find.text('Good evening, Maya'), findsOneWidget);
    });

    testWidgets('the morning and the afternoon follow the clock of the phone', (
      tester,
    ) async {
      await _open(tester, now: DateTime(2026, 10, 27, 9));
      expect(find.text('Good morning, Maya'), findsOneWidget);
    });

    testWidgets('the afternoon', (tester) async {
      await _open(tester, now: DateTime(2026, 10, 27, 15));
      expect(find.text('Good afternoon, Maya'), findsOneWidget);
    });

    testWidgets('the line above says the day', (tester) async {
      await _open(tester);

      expect(find.text('TUESDAY · 27 OCTOBER'), findsOneWidget);
    });

    testWidgets(
      'a profile that cannot be loaded: the greeting without a name',
      (tester) async {
        final backend = FakeAuthBackend()..profileAnswer = _serverIsOff;
        await _open(tester, backend: backend);

        expect(find.text('Good evening'), findsOneWidget);
        expect(find.textContaining('Maya'), findsNothing);
      },
    );

    testWidgets('the chip says Synced', (tester) async {
      await _open(tester);

      expect(find.text('Synced'), findsOneWidget);
    });
  });

  group('the buttons', () {
    testWidgets('Join Event opens the Events tab', (tester) async {
      final (_, router) = await _open(tester);

      await tester.tap(find.text('Join Event'));
      await tester.pumpAndSettle();

      expect(find.byType(EventsPage), findsOneWidget);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.events,
      );
    });

    testWidgets('Join on the card opens the Events tab too', (tester) async {
      await _open(tester);

      await tester.tap(find.text('Join'));
      await tester.pumpAndSettle();

      expect(find.byType(EventsPage), findsOneWidget);
    });

    testWidgets(
      'Create Room opens the page Create Room, and its arrow comes back to Home',
      (tester) async {
        await _open(tester);

        await tester.tap(find.text('Create Room'));
        await tester.pumpAndSettle();
        expect(find.byType(CreateRoomPage), findsOneWidget);

        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        expect(find.byType(HomePage), findsOneWidget);
        expect(find.byType(CreateRoomPage), findsNothing);
      },
    );

    testWidgets('New Playlist opens the sheet New playlist', (tester) async {
      await _open(tester);

      await tester.tap(find.text('New Playlist'));
      await tester.pumpAndSettle();

      expect(find.byType(NewPlaylistSheet), findsOneWidget);
    });

    testWidgets(
      'a playlist that is made: the backend gets it and its editor opens',
      (tester) async {
        final (backend, router) = await _open(tester);
        await tester.tap(find.text('New Playlist'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.descendant(
            of: find
                .descendant(
                  of: find.byType(NewPlaylistSheet),
                  matching: find.byType(AppTextField),
                )
                .first,
            matching: find.byType(EditableText),
          ),
          'Late Night',
        );
        await tester.pump();
        await tester.tap(
          find.descendant(
            of: find.byType(NewPlaylistSheet),
            matching: find.text('Create playlist'),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpAndSettle();

        expect(backend.createdPlaylists.single['title'], 'Late Night');
        expect(find.byType(NewPlaylistSheet), findsNothing);
        expect(find.byType(PlaylistEditorPage), findsOneWidget);
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          startsWith('${AppRoutes.playlists}/'),
        );
      },
    );

    testWidgets(
      'a sheet that is closed without a playlist leaves Home as it was',
      (tester) async {
        final (backend, _) = await _open(tester);
        await tester.tap(find.text('New Playlist'));
        await tester.pumpAndSettle();

        await tester.tapAt(const Offset(195, 20));
        await tester.pumpAndSettle();

        expect(find.byType(NewPlaylistSheet), findsNothing);
        expect(find.byType(HomePage), findsOneWidget);
        expect(backend.createdPlaylists, isEmpty);
      },
    );
  });

  group('the lists (6.2)', () {
    const tall = Size(390, 1400);

    Finder heading(String title) => find.ancestor(
      of: find.text(title),
      matching: find.byType(HomeSectionHeading),
    );

    testWidgets(
      'Community Queue In Play: the heading 20 under the buttons, its card 4 under it',
      (tester) async {
        await _open(tester, size: tall);

        expect(
          tester.getRect(heading('Community Queue In Play')),
          const Rect.fromLTWH(20, 344, 350, 24),
        );
        expect(
          tester.getRect(find.byType(CommunityQueueCard)),
          const Rect.fromLTWH(20, 372, 350, 136),
        );
      },
    );

    testWidgets(
      'Curated Active Events: 24 under the card, the cards 8 under it and 8 apart',
      (tester) async {
        await _open(tester, size: tall);

        expect(
          tester.getRect(heading('Curated Active Events')),
          const Rect.fromLTWH(20, 532, 350, 42),
        );
        final cards = find.byType(HomeEventCard);
        expect(cards, findsNWidgets(2));
        expect(
          tester.getRect(cards.at(0)),
          const Rect.fromLTWH(20, 582, 350, 169),
        );
        expect(
          tester.getRect(cards.at(1)),
          const Rect.fromLTWH(20, 759, 350, 152),
        );
      },
    );

    testWidgets(
      'Based on Your Taste: 24 under the cards, the row 8 under it, from edge to edge',
      (tester) async {
        await _open(tester, size: tall);

        expect(
          tester.getRect(heading('Based on Your Taste')),
          const Rect.fromLTWH(20, 935, 350, 42),
        );
        expect(
          tester.getRect(find.byType(TasteRow)),
          const Rect.fromLTWH(0, 985, 390, 214),
        );
        expect(iconNamed('sparkles_22.svg'), findsOneWidget);
        expectSize(tester, iconNamed('sparkles_22.svg'), 22, 22);
        expect(tester.getRect(iconNamed('sparkles_22.svg')).right, 370);
        expect(
          iconColor(tester, 'sparkles_22.svg'),
          const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
        );
      },
    );

    testWidgets('the sample words until 6.3', (tester) async {
      await _open(tester, size: tall);

      expect(find.text('Room: Midnight Grooves'), findsOneWidget);
      expect(find.text('Borderline'), findsOneWidget);
      expect(find.text('Lo-Fi Loft Sanctuary'), findsOneWidget);
      expect(find.text('Golden Hour Vinyl Club'), findsOneWidget);
      expect(find.text('INVITE-ONLY'), findsOneWidget);
      expect(find.text('in 15m'), findsOneWidget);
      expect(find.text('Warm Neo-Soul'), findsOneWidget);
      expect(find.text('Deep House Haven'), findsOneWidget);
      expect(
        find.text('Community crates woven for your rotation'),
        findsOneWidget,
      );
      expect(find.text('Live social rooms in your network'), findsOneWidget);
    });

    testWidgets('the sample cards until 6.3 have the words of Figma', (
      tester,
    ) async {
      await _open(tester, size: tall);

      final queue = tester.widget<CommunityQueueCard>(
        find.byType(CommunityQueueCard),
      );
      expect(
        (queue.roomName, queue.title, queue.artist, queue.score),
        ('Midnight Grooves', 'Borderline', 'Tame Impala · The Slow Rush', 28),
      );
      expect(iconNamed('queue_music_13.svg'), findsOneWidget);
      final live = tester.widget<HomeLink>(
        find.ancestor(
          of: find.text('Live Room'),
          matching: find.byType(HomeLink),
        ),
      );
      expect((live.strong, live.chevron), (true, false));
      final explore = tester.widget<HomeLink>(
        find.ancestor(
          of: find.text('Explore all'),
          matching: find.byType(HomeLink),
        ),
      );
      expect((explore.strong, explore.chevron), (false, true));
      final events = tester
          .widgetList<HomeEventCard>(find.byType(HomeEventCard))
          .toList();
      expect(
        [
          for (final e in events)
            (
              e.title,
              e.subtitle,
              e.isLive,
              e.timeText,
              e.isPublic,
              e.nowPlaying,
              e.hostName,
            ),
        ],
        [
          (
            'Lo-Fi Loft Sanctuary',
            'Brooklyn Soundspace',
            true,
            'Live',
            true,
            'Melancholy Hill · Gorillaz',
            'Julian K.',
          ),
          (
            'Golden Hour Vinyl Club',
            'Session by Soho Acoustics',
            false,
            'in 15m',
            false,
            null,
            'Elena Rostova',
          ),
        ],
      );
      final picks = tester.widget<TasteRow>(find.byType(TasteRow)).picks;
      expect(
        [for (final p in picks) (p.title, p.subtitle, p.tracksCount)],
        [
          ('Warm Neo-Soul', 'Cleo Sol, Joy Oladokun', 18),
          ('Deep House Haven', 'Fred again.., Bonobo', 24),
          ('Tokyo Jazz Fusion', 'Casiopea, Masayoshi Takanaka', 15),
        ],
      );
    });

    for (final (label, finder) in [
      ('Live Room', () => find.text('Live Room')),
      ('Explore all', () => find.text('Explore all')),
      ('Tune In', () => find.text('Tune In').first),
    ]) {
      testWidgets('$label opens the Events tab', (tester) async {
        await _open(tester, size: tall);

        await tester.tap(finder());
        await tester.pumpAndSettle();

        expect(find.byType(EventsPage), findsOneWidget);
      });
    }

    testWidgets(
      'on a phone the page scrolls down to the row, and 24 stay under it above the bar',
      (tester) async {
        await _open(tester);

        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -3000),
        );
        await tester.pumpAndSettle();

        final row = tester.getRect(find.byType(TasteRow));
        // The bar of the tabs is 68 high at the bottom of the screen of 844.
        expect(row.bottom, 844 - 68 - 24);
      },
    );
  });
}
