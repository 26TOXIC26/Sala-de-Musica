import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/events/create_room_page.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/events/live_room_page.dart';
import 'package:app/features/home/beacon_card.dart';
import 'package:app/features/home/community_queue_card.dart';
import 'package:app/features/home/home_empty_card.dart';
import 'package:app/features/home/home_event_card.dart';
import 'package:app/features/home/home_greeting.dart';
import 'package:app/features/home/home_page.dart';
import 'package:app/features/home/home_queue.dart';
import 'package:app/features/home/home_section_heading.dart';
import 'package:app/features/home/quick_actions.dart';
import 'package:app/features/home/taste_row.dart';
import 'package:app/features/playlists/new_playlist_sheet.dart';
import 'package:app/features/playlists/playlist_editor_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_header.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/small_pill_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_audio_engine.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Home page, its top (mini phase 6.1), on a phone of 390 like the Figma frame `1:779`:
// the header, then 16 under it the greeting (y 80), the card of a live room (y 140) and the
// three buttons (y 243). The buttons are tiles with a thin line (94 high), so everything
// under them is 13 lower than in Figma (81 high).

final _evening = DateTime(2026, 10, 27, 20);

Future<(FakeAuthBackend, GoRouter)> _open(
  WidgetTester tester, {
  FakeAuthBackend? backend,
  DateTime? now,
  Size size = const Size(390, 844),
  FakeAudioEngine? engine,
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
    audioEngine: engine,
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
    testWidgets('the header: Sala de Musica and Home, 64 high', (tester) async {
      await _open(tester);

      expect(find.byType(HomePage), findsOneWidget);
      expect(
        tester.getRect(find.byType(AppHeader)),
        const Rect.fromLTWH(0, 0, 390, 64),
      );
      expect(find.text('Sala de Musica'), findsOneWidget);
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

    testWidgets('the three buttons at (20, 243), 350 x 94', (tester) async {
      await _open(tester);

      // A tile: the line of 1, 14, the icon of 40, 8, the word of 16, 14 and the line of 1.
      expect(
        tester.getRect(find.byType(QuickActions)),
        const Rect.fromLTWH(20, 243, 350, 94),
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

  group('the places of the lists with the data of the seed (6.2 and 6.3)', () {
    const tall = Size(390, 1400);

    Finder heading(String title) => find.ancestor(
      of: find.text(title),
      matching: find.byType(HomeSectionHeading),
    );

    testWidgets(
      'Community Queue In Play: 20 under the buttons, its card 4 under the heading',
      (tester) async {
        await _open(tester, size: tall);

        // The buttons end at 243 + 94 = 337.
        expect(
          tester.getRect(heading('Community Queue In Play')),
          const Rect.fromLTWH(20, 357, 350, 24),
        );
        expect(
          tester.getRect(find.byType(CommunityQueueCard)),
          const Rect.fromLTWH(20, 385, 350, 136),
        );
      },
    );

    testWidgets(
      'Curated Active Events: 24 under the queue card, the card 8 under its heading',
      (tester) async {
        await _open(tester, size: tall);

        expect(
          tester.getRect(heading('Curated Active Events')),
          const Rect.fromLTWH(20, 545, 350, 42),
        );
        expect(
          tester.getRect(find.byType(HomeEventCard)),
          const Rect.fromLTWH(20, 595, 350, 169),
        );
      },
    );

    testWidgets(
      'Based on Your Taste: 24 under the card, the row 8 under its heading, edge to edge',
      (tester) async {
        await _open(tester, size: tall);

        expect(
          tester.getRect(heading('Based on Your Taste')),
          const Rect.fromLTWH(20, 788, 350, 42),
        );
        expect(
          tester.getRect(find.byType(TasteRow)),
          const Rect.fromLTWH(0, 838, 390, 214),
        );
        expectSize(tester, iconNamed('sparkles_22.svg'), 22, 22);
        expect(tester.getRect(iconNamed('sparkles_22.svg')).right, 370);
        expect(
          iconColor(tester, 'sparkles_22.svg'),
          const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
        );
        expect(iconNamed('queue_music_13.svg'), findsOneWidget);
      },
    );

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

    testWidgets(
      'the links: Live Room (Semi Bold) and Explore all (with the chevron)',
      (tester) async {
        await _open(tester, size: tall);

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
      },
    );
  });

  group('the live room (6.3)', () {
    final now = _evening;
    String at(Duration from) => now.add(from).toUtc().toIso8601String();

    testWidgets(
      'the card is the live room: LIVE NOW, its name and its host; Join opens it',
      (tester) async {
        await _open(tester);

        final card = tester.widget<BeaconCard>(find.byType(BeaconCard));
        expect(card.badge, 'Live now');
        expect(card.title, '42 School Rooftop Party');
        // The line is *Hosted by* and the host, who is a link to their profile (8.5).
        expect(card.hostName, 'Alice Wonder');
        expect(card.hostId, '68b53d36-6477-48ac-b1c1-5bd535e9d10d');
        expect(
          find.descendant(
            of: find.byType(BeaconCard),
            matching: find.text('Hosted by Alice Wonder'),
          ),
          findsOneWidget,
        );
        expect(find.text('LIVE NOW'), findsOneWidget);

        await tester.tap(find.text('Join'));
        await tester.pumpAndSettle();
        expect(find.byType(LiveRoomPage), findsOneWidget);
      },
    );

    testWidgets('the room that went live last is the one of the card', (
      tester,
    ) async {
      final backend = FakeAuthBackend()
        ..events = [
          sampleEvent(
            id: 'e-old',
            title: 'Old Room',
            windowStart: at(const Duration(hours: -3)),
          ),
          sampleEvent(
            id: 'e-new',
            title: 'New Room',
            windowStart: at(const Duration(minutes: -10)),
          ),
          sampleEvent(
            id: 'e-soon',
            title: 'Soon Room',
            windowStart: at(const Duration(minutes: 15)),
          ),
        ];
      await _open(tester, backend: backend);

      expect(
        tester.widget<BeaconCard>(find.byType(BeaconCard)).title,
        'New Room',
      );
    });

    testWidgets(
      'no live room: no card, and the buttons come 12 under the greeting',
      (tester) async {
        final backend = FakeAuthBackend()
          ..events = [
            sampleEvent(
              id: 'e-soon',
              title: 'Soon Room',
              windowStart: at(const Duration(minutes: 15)),
            ),
          ];
        await _open(tester, backend: backend);

        expect(find.byType(BeaconCard), findsNothing);
        expect(tester.getRect(find.byType(QuickActions)).top, 80 + 48 + 12);
      },
    );
  });

  group('the community queue (6.3)', () {
    final now = _evening;
    String at(Duration from) => now.add(from).toUtc().toIso8601String();

    testWidgets('the song that leads the queue of the busiest live room', (
      tester,
    ) async {
      final (backend, _) = await _open(tester, size: const Size(390, 1400));

      final card = tester.widget<CommunityQueueCard>(
        find.byType(CommunityQueueCard),
      );
      expect(
        (card.roomName, card.title, card.artist, card.score),
        (
          '42 School Rooftop Party',
          'Harder, Better, Faster, Stronger',
          'Daft Punk',
          15,
        ),
      );
      expect(backend.queueCalls, 1);
    });

    testWidgets('the busiest room is the live one with the most songs', (
      tester,
    ) async {
      final backend = FakeAuthBackend()
        ..events = [
          sampleEvent(id: 'e-small', title: 'Small Room', tracks: 2),
          sampleEvent(id: 'e-big', title: 'Big Room', tracks: 9),
          sampleEvent(
            id: 'e-later',
            title: 'Later Room',
            tracks: 30,
            windowStart: at(const Duration(hours: 1)),
          ),
        ];
      backend.queues = {
        'e-small': seedQueue(),
        'e-big': [
          sampleQueueRow(title: 'Big Song', artist: 'Big Artist', score: 40),
        ],
      };
      await _open(tester, backend: backend, size: const Size(390, 1400));

      final card = tester.widget<CommunityQueueCard>(
        find.byType(CommunityQueueCard),
      );
      expect(
        (card.roomName, card.title, card.score),
        ('Big Room', 'Big Song', 40),
      );
    });

    testWidgets('Live Room opens that room', (tester) async {
      await _open(tester, size: const Size(390, 1400));

      await tester.tap(find.text('Live Room'));
      await tester.pumpAndSettle();

      expect(find.byType(LiveRoomPage), findsOneWidget);
    });

    testWidgets('an empty queue: the part is not there', (tester) async {
      final backend = FakeAuthBackend();
      backend.queues = {};
      await _open(tester, backend: backend, size: const Size(390, 1400));

      expect(find.byType(CommunityQueueCard), findsNothing);
      expect(find.text('Community Queue In Play'), findsNothing);
      // An empty queue is "no song", not a problem.
      final queue = ProviderScope.containerOf(
        tester.element(find.byType(HomePage)),
      ).read(homeQueueProvider);
      expect(
        (queue.hasError, queue.hasValue, queue.value),
        (false, true, null),
      );
      // Curated Active Events comes 24 under the buttons.
      expect(
        tester.getRect(find.text('Curated Active Events')).top,
        243 + 94 + 24,
      );
    });

    testWidgets(
      'a queue that cannot be read: the part is not there, and nothing breaks',
      (tester) async {
        final backend = FakeAuthBackend()..queueAnswer = _serverIsOff;
        await _open(tester, backend: backend, size: const Size(390, 1400));

        expect(find.byType(CommunityQueueCard), findsNothing);
        expect(tester.takeException(), isNull);
        expect(find.byType(HomeEventCard), findsOneWidget);
      },
    );

    testWidgets('no live room with a song: no queue is asked', (tester) async {
      final backend = FakeAuthBackend()
        ..events = [sampleEvent(id: 'e-empty', title: 'Empty Room', tracks: 0)];
      await _open(tester, backend: backend);

      expect(find.byType(CommunityQueueCard), findsNothing);
      expect(backend.queueCalls, 0);
    });
  });

  group('the curated rooms (6.3)', () {
    final now = _evening;
    String at(Duration from) => now.add(from).toUtc().toIso8601String();

    testWidgets(
      'the seed room: live, public, its description, its host, and the song that leads',
      (tester) async {
        await _open(tester, size: const Size(390, 1400));

        final card = tester.widget<HomeEventCard>(find.byType(HomeEventCard));
        expect(card.title, '42 School Rooftop Party');
        expect(
          card.subtitle,
          'Live collaborative queue for the weekend party at 42!',
        );
        expect(
          (card.isLive, card.timeText, card.isPublic),
          (true, 'Live', true),
        );
        expect(card.nowPlaying, 'Harder, Better, Faster, Stronger · Daft Punk');
        expect(card.hostName, 'Alice Wonder');
      },
    );

    testWidgets(
      'live rooms first, then the ones that start the soonest; 2 at most; no room that is over',
      (tester) async {
        final backend = FakeAuthBackend()
          ..events = [
            sampleEvent(
              id: 'e-later',
              title: 'Later',
              windowStart: at(const Duration(hours: 2)),
              tracks: 0,
            ),
            sampleEvent(
              id: 'e-over',
              title: 'Over',
              windowStart: at(const Duration(hours: -5)),
              windowEnd: at(const Duration(hours: -1)),
              tracks: 0,
            ),
            sampleEvent(
              id: 'e-soon',
              title: 'Soon',
              windowStart: at(const Duration(minutes: 15)),
              isPublic: false,
              tracks: 0,
            ),
            sampleEvent(id: 'e-live', title: 'Live', tracks: 0),
          ];
        await _open(tester, backend: backend, size: const Size(390, 1400));

        final cards = tester
            .widgetList<HomeEventCard>(find.byType(HomeEventCard))
            .toList();
        expect([for (final c in cards) c.title], ['Live', 'Soon']);
        expect(
          (cards[1].isLive, cards[1].timeText, cards[1].isPublic),
          (false, 'in 15m', false),
        );
        expect(cards[0].nowPlaying, isNull);
        expect(find.text('INVITE-ONLY'), findsOneWidget);
        // 8 between the two cards (no song: 152 high each).
        final first = tester.getRect(find.byType(HomeEventCard).first);
        expect(first.height, 152);
        expect(
          tester.getRect(find.byType(HomeEventCard).last).top,
          first.bottom + 8,
        );
      },
    );

    testWidgets('a room with no description has no line under its name', (
      tester,
    ) async {
      final backend = FakeAuthBackend()
        ..events = [
          sampleEvent(id: 'e-1', title: 'Plain', description: '', tracks: 0),
        ];
      await _open(tester, backend: backend, size: const Size(390, 1400));

      expect(
        tester.widget<HomeEventCard>(find.byType(HomeEventCard)).subtitle,
        isNull,
      );
    });

    testWidgets('Tune In opens the room, and its arrow comes back to Home', (
      tester,
    ) async {
      await _open(tester, size: const Size(390, 1400));

      await tester.tap(find.text('Tune In'));
      await tester.pumpAndSettle();
      expect(find.byType(LiveRoomPage), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(LiveRoomPage), findsNothing);
    });

    testWidgets('Explore all opens the Events tab', (tester) async {
      await _open(tester, size: const Size(390, 1400));

      await tester.tap(find.text('Explore all'));
      await tester.pumpAndSettle();

      expect(find.byType(EventsPage), findsOneWidget);
    });

    testWidgets('no room: a short sentence', (tester) async {
      final backend = FakeAuthBackend()..events = [];
      await _open(tester, backend: backend, size: const Size(390, 1400));

      expect(find.text('No live rooms right now.'), findsOneWidget);
      expect(find.byType(HomeEventCard), findsNothing);
      // It is a card: the sentence, a line that says what to do, and a small button.
      final cardFinder = find.byType(HomeEmptyCard);
      expect(cardFinder, findsOneWidget);
      final box = tester.getRect(cardFinder);
      expect(box.left, 20);
      expect(box.width, 350);
      // The chip color, a thin line, corners of 16, 16 inside.
      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: cardFinder,
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(decoration.color, AppColors.surfaceChip);
      expect(decoration.borderRadius, BorderRadius.circular(16));
      expect(decoration.border, Border.all(color: AppColors.borderSubtle));
      final words = find.text('No live rooms right now.');
      final text = tester.widget<Text>(words);
      expect(text.style?.color, AppColors.textPrimary);
      expect(text.style?.fontSize, 14);
      final hint = find.text('Start one and let your friends vote.');
      expect(hint, findsOneWidget);
      expect(tester.widget<Text>(hint).style?.color, AppColors.textSoft);
      // On a phone (under 560) the button is under the words, 12 under the hint.
      final button = find.widgetWithText(SmallPillButton, 'Create a room');
      expect(button, findsOneWidget);
      expect(tester.getRect(words).top, box.top + 16);
      expect(tester.getRect(words).left, box.left + 16 + 44 + 14);
      expect(tester.getRect(button).left, tester.getRect(words).left);
      expect(tester.getRect(button).top, tester.getRect(hint).bottom + 12);
      expect(tester.getRect(button).bottom, box.bottom - 16);
      // 16, the message (20), 2, the hint (18), 12, the button (32) and 16.
      expect(box.height, 16 + 20 + 2 + 18 + 12 + 32 + 16);
    });

    testWidgets(
      'rooms that cannot be read: a red banner with Try again, the chip says Offline',
      (tester) async {
        final backend = FakeAuthBackend()..eventsAnswer = _serverIsOff;
        await _open(tester, backend: backend, size: const Size(390, 1400));

        final banner = tester.widget<AppBanner>(find.byType(AppBanner));
        expect(banner.kind, AppBannerKind.error);
        expect(banner.linkLabel, 'Try again');
        expect(find.text('Offline'), findsOneWidget);
        expect(find.byType(BeaconCard), findsNothing);
        expect(tester.getRect(find.byType(AppBanner)).width, 350);

        backend.eventsAnswer = null;
        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();

        expect(find.byType(AppBanner), findsNothing);
        expect(find.byType(HomeEventCard), findsOneWidget);
        expect(find.text('Synced'), findsOneWidget);
      },
    );

    testWidgets('while the rooms come: a spinner, and the chip says Syncing', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final gate = Completer<ResponseBody>();
      final backend = FakeAuthBackend()
        ..eventsAnswer = (options) => gate.future;
      backend
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken;
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        adapter: backend.adapter,
        settle: false,
        overrides: [clockProvider.overrideWithValue(() => _evening)],
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.bySemanticsLabel('Loading the rooms'), findsOneWidget);
      expect(find.text('Syncing'), findsOneWidget);
      expect(find.bySemanticsLabel('Syncing with the server'), findsOneWidget);
      // 16 above and under the spinner (36 high), 8 under the heading.
      final spinner = tester.getRect(
        find.bySemanticsLabel('Loading the rooms'),
      );
      final heading = tester.getRect(
        find.ancestor(
          of: find.text('Curated Active Events'),
          matching: find.byType(HomeSectionHeading),
        ),
      );
      expect(spinner.top, heading.bottom + 8 + 16);
      expect(spinner.height, 36);
      expect(
        tester
            .getRect(
              find.ancestor(
                of: find.text('Based on Your Taste'),
                matching: find.byType(HomeSectionHeading),
              ),
            )
            .top,
        spinner.bottom + 16 + 24,
      );
      gate.complete(jsonAnswer('[]', 200));
      await tester.pumpAndSettle();
      handle.dispose();
    });
  });

  group('the taste row (6.3)', () {
    Map<String, Object?> playlist(
      String id,
      String title, {
      bool public = true,
      String updated = '2026-10-20T10:00:00Z',
      List<Map<String, Object?>>? tracks,
    }) => samplePlaylist(
      id: id,
      title: title,
      isPublic: public,
      updatedAt: updated,
      tracks: tracks ?? [],
    );

    testWidgets(
      'the public playlists, the newest first; a private one is not there',
      (tester) async {
        final backend = FakeAuthBackend()
          ..playlists = [
            playlist('p-old', 'Old', updated: '2026-10-01T10:00:00Z'),
            playlist(
              'p-private',
              'Private',
              public: false,
              updated: '2026-10-26T10:00:00Z',
            ),
            playlist('p-new', 'New', updated: '2026-10-25T10:00:00Z'),
          ];
        await _open(tester, backend: backend, size: const Size(390, 1400));

        final picks = tester.widget<TasteRow>(find.byType(TasteRow)).picks;
        expect([for (final p in picks) p.title], ['New', 'Old']);
      },
    );

    testWidgets('the seed playlist: the first two artists, 3 tracks', (
      tester,
    ) async {
      await _open(tester, size: const Size(390, 1400));

      final pick = tester.widget<TasteRow>(find.byType(TasteRow)).picks.single;
      expect(pick.title, 'Late Night Coding Radio');
      expect(pick.subtitle, 'HOME, M83');
      expect(pick.tracksCount, 3);
    });

    testWidgets('a tap on a card opens the editor of the playlist', (
      tester,
    ) async {
      final (_, router) = await _open(tester, size: const Size(390, 1400));

      await tester.tap(find.text('Late Night Coding Radio'));
      await tester.pumpAndSettle();

      expect(find.byType(PlaylistEditorPage), findsOneWidget);
      // The editor is a page of the Library tab: the address changes (it is not put over
      // Home).
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        '/playlists/bc1cc07a-3f31-418b-8019-ea0094138a6c',
      );
    });

    testWidgets('the play round plays the first song that has a preview', (
      tester,
    ) async {
      final engine = FakeAudioEngine();
      final backend = FakeAuthBackend()
        ..playlists = [
          playlist(
            'p-1',
            'With Previews',
            tracks: [
              samplePlaylistTrack(id: 'r-1', trackId: '1', title: 'No Preview'),
              samplePlaylistTrack(
                id: 'r-2',
                trackId: '2',
                title: 'Has Preview',
                preview: 'https://example.com/has-preview.mp3',
              ),
            ],
          ),
        ];
      await _open(
        tester,
        backend: backend,
        size: const Size(390, 1400),
        engine: engine,
      );

      await tester.tap(find.bySemanticsLabel('Play With Previews'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(engine.loads, ['https://example.com/has-preview.mp3']);
    });

    testWidgets('no song with a preview: no play round', (tester) async {
      await _open(tester, size: const Size(390, 1400));

      expect(
        tester.widget<TasteRow>(find.byType(TasteRow)).picks.single.onPlay,
        isNull,
      );
      expect(iconNamed('play_outline_7.svg'), findsNothing);
    });

    testWidgets('no public playlist: a short sentence and no row', (
      tester,
    ) async {
      final backend = FakeAuthBackend()..playlists = [];
      await _open(tester, backend: backend, size: const Size(390, 1400));

      expect(find.text('No public playlists yet.'), findsOneWidget);
      expect(find.byType(TasteRow), findsNothing);
    });

    testWidgets('while the playlists come: a spinner under the heading', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final gate = Completer<ResponseBody>();
      final backend = FakeAuthBackend()
        ..playlistsAnswer = (options) => gate.future;
      backend
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken;
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        adapter: backend.adapter,
        settle: false,
        overrides: [clockProvider.overrideWithValue(() => _evening)],
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.bySemanticsLabel('Loading the playlists'), findsOneWidget);
      expect(find.byType(TasteRow), findsNothing);
      expect(find.text('Syncing'), findsOneWidget);
      gate.complete(jsonAnswer('[]', 200));
      await tester.pumpAndSettle();
      expect(find.text('No public playlists yet.'), findsOneWidget);
      handle.dispose();
    });

    testWidgets(
      'playlists that cannot be read: a banner with Try again, and Offline',
      (tester) async {
        final backend = FakeAuthBackend()..playlistsAnswer = _serverIsOff;
        await _open(tester, backend: backend, size: const Size(390, 1400));

        expect(find.byType(AppBanner), findsOneWidget);
        expect(find.text('Offline'), findsOneWidget);

        backend.playlistsAnswer = null;
        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();

        expect(find.byType(TasteRow), findsOneWidget);
        expect(find.text('Synced'), findsOneWidget);
      },
    );
  });
}
