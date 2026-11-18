import 'dart:async';
import 'dart:convert';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/core/location/distance.dart';
import 'package:app/features/events/create_room_draft_provider.dart';
import 'package:app/features/events/create_room_page.dart';
import 'package:app/features/events/create_room_review_page.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/events/live_room_page.dart';
import 'package:app/features/events/review_action_bar.dart';
import 'package:app/features/events/review_governance_card.dart';
import 'package:app/features/events/review_hero_card.dart';
import 'package:app/features/events/review_step_header.dart';
import 'package:app/features/events/review_window_card.dart';
import 'package:app/features/events/voting_rule.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/frosted_top_bar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The review page, step 2 of 2 of Create Room (mini phase 4.11). The numbers come from
// the Figma frame "Music Room — Create Room Review" (`1:286`), 390 wide.

/// Sunday 25 October 2026, 8:30 PM: the room starts at 9:00 PM and closes at 2:00 AM.
final _now = DateTime(2026, 10, 25, 20, 30);

class _Page {
  _Page(this.router, this.container, this.backend);

  final GoRouter router;
  final ProviderContainer container;
  final FakeAuthBackend backend;

  CreateRoomDraftNotifier get draft =>
      container.read(createRoomDraftProvider.notifier);
}

/// Opens the Events page, fills the draft, and pushes the review page over it (so the
/// stack is like the real one: Events, the form, the review is simulated by pushing the
/// form and then the review).
Future<_Page> _open(
  WidgetTester tester, {
  Size size = const Size(390, 2000),
  void Function(CreateRoomDraftNotifier draft)? fill,
  bool push = true,
  void Function(FakeAuthBackend backend)? setUpBackend,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  setUpBackend?.call(backend);
  final router = await pumpApp(
    tester,
    location: AppRoutes.events,
    adapter: backend.adapter,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp)),
  );
  final page = _Page(router, container, backend);
  page.draft.setTitle('Midnight Grooves & Modular');
  page.draft.setDescription('Downtempo soul, rare grooves, and dusty breaks.');
  fill?.call(page.draft);
  if (push) {
    router.push(AppRoutes.createRoom);
    await tester.pumpAndSettle();
    router.push(AppRoutes.createRoomReview);
    await tester.pumpAndSettle();
  }
  return page;
}

String _where(_Page page) =>
    page.router.routerDelegate.currentConfiguration.last.matchedLocation;

void main() {
  setUpAll(loadAppFonts);

  group('the page', () {
    testWidgets(
      'opens at /events/create/review with the blocks in the order of '
      'Figma: the header, the hero, the governance, the window',
      (tester) async {
        await _open(tester);

        expect(find.byType(CreateRoomReviewPage), findsOneWidget);
        final header = tester.getRect(find.byType(ReviewStepHeader));
        final hero = tester.getRect(find.byType(ReviewHeroCard));
        final governance = tester.getRect(find.byType(ReviewGovernanceCard));
        final window = tester.getRect(find.byType(ReviewWindowCard));
        expect(header.bottom, lessThan(hero.top));
        expect(hero.bottom, lessThan(governance.top));
        expect(governance.bottom, lessThan(window.top));
      },
    );

    testWidgets(
      'the content starts 64 down with 20 on the sides, and the blocks are '
      '32 apart',
      (tester) async {
        await _open(tester);

        final header = tester.getRect(find.byType(ReviewStepHeader));
        final hero = tester.getRect(find.byType(ReviewHeroCard));
        final governance = tester.getRect(find.byType(ReviewGovernanceCard));
        final window = tester.getRect(find.byType(ReviewWindowCard));
        expect(header.left, 20);
        expect(header.width, 350);
        expect(header.top, 64);
        expect(hero.top - header.bottom, 32);
        expect(governance.top - hero.bottom, 32);
        expect(window.top - governance.bottom, 32);
        expect(hero.left, 20);
        expect(hero.width, 350);
        expect(window.width, 350);
      },
    );

    testWidgets(
      'the page ends 136 under the last block (the bar at the bottom is '
      '120 high)',
      (tester) async {
        await _open(tester, size: const Size(390, 600));

        await tester.drag(find.byType(ReviewHeroCard), const Offset(0, -5000));
        await tester.pumpAndSettle();

        final window = tester.getRect(find.byType(ReviewWindowCard));
        final scroll = tester.getRect(find.byType(SingleChildScrollView));
        expect(scroll.bottom - window.bottom, 136);
      },
    );

    testWidgets(
      'the top bar is the one of the form: Create Room, with the arrow and '
      'the profile button',
      (tester) async {
        await _open(tester);

        final bar = tester.widget<FrostedTopBar>(find.byType(FrostedTopBar));
        expect(bar.title, 'Create Room');
        expect(bar.onProfile, isNotNull);
        expect(tester.getRect(find.byType(FrostedTopBar)).top, 0);
      },
    );

    group('the picture of the user (the Google account, 2026-11-18)', () {
      const google = 'https://lh3.googleusercontent.com/a/me=s256-c';

      void withPicture(FakeAuthBackend backend) {
        backend.profile = {...sampleProfile(), 'avatar_url': google};
      }

      testWidgets(
        'the host face of the card shows it, in place of the letters',
        (tester) async {
          await _open(tester, setUpBackend: withPicture);

          final picture = find.descendant(
            of: find.byType(ReviewHeroCard),
            matching: find.byType(AppAvatar),
          );
          expect(picture, findsOneWidget);
          expect(
            ((tester.widget<AppAvatar>(picture).image)! as NetworkImage).url,
            google,
          );
          expect(
            find.descendant(
              of: find.byType(ReviewHeroCard),
              matching: find.text('ML'),
            ),
            findsNothing,
          );
        },
      );

      testWidgets('the profile button of the top bar shows it too', (
        tester,
      ) async {
        await _open(tester, setUpBackend: withPicture);

        final picture = find.descendant(
          of: find.byType(FrostedTopBar),
          matching: find.byType(AppAvatar),
        );
        expect(picture, findsOneWidget);
        expect(tester.getSize(picture), const Size(32, 32));
      });

      testWidgets('a user with no picture keeps the letters in the face', (
        tester,
      ) async {
        await _open(tester);

        expect(
          find.descendant(
            of: find.byType(ReviewHeroCard),
            matching: find.byType(AppAvatar),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(ReviewHeroCard),
            matching: find.text('ML'),
          ),
          findsOneWidget,
        );
      });
    });

    testWidgets(
      'the bar at the bottom is 390 wide, 120 high with two lines of text, '
      'and sits at the bottom',
      (tester) async {
        await _open(tester);

        final bar = tester.getRect(find.byType(ReviewActionBar));
        expect(bar.left, 0);
        expect(bar.width, 390);
        expect(bar.bottom, 2000);
        // 12 + the sentence of one line (18) + 8 + 48 + 16.
        expect(bar.height, 12 + 18 + 8 + 48 + 16);
      },
    );

    testWidgets(
      'with a title that is wrong or empty the page goes back to the form',
      (tester) async {
        final page = await _open(tester, fill: (draft) => draft.setTitle('  '));

        expect(find.byType(CreateRoomPage), findsOneWidget);
        expect(find.byType(CreateRoomReviewPage), findsNothing);
        expect(_where(page), AppRoutes.createRoom);
      },
    );

    testWidgets('and also with a close before the start', (tester) async {
      await _open(
        tester,
        fill: (draft) => draft.setEnd(DateTime(2026, 10, 25, 20)),
      );

      expect(find.byType(CreateRoomPage), findsOneWidget);
      expect(find.byType(CreateRoomReviewPage), findsNothing);
    });

    testWidgets('and also for the rule Location + Time with no position', (
      tester,
    ) async {
      await _open(
        tester,
        fill: (draft) => draft.setRule(VotingRule.locationAndTime),
      );

      expect(find.byType(CreateRoomPage), findsOneWidget);
      expect(find.byType(CreateRoomReviewPage), findsNothing);
    });

    testWidgets('the form it goes back to shows no sentence of a problem yet', (
      tester,
    ) async {
      await _open(tester, fill: (draft) => draft.setTitle(''));

      expect(find.text('Give your room a name.'), findsNothing);
    });
  });

  group('the buttons', () {
    testWidgets('Edit goes back to the form, with the values kept', (
      tester,
    ) async {
      final page = await _open(tester);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      expect(find.byType(CreateRoomPage), findsOneWidget);
      expect(find.text('Midnight Grooves & Modular'), findsOneWidget);
      expect(_where(page), AppRoutes.createRoom);
    });

    testWidgets('Edit of a page that has no page under it goes to the form', (
      tester,
    ) async {
      final page = await _open(tester, push: false);
      page.router.go(AppRoutes.createRoomReview);
      await tester.pumpAndSettle();
      expect(find.byType(CreateRoomReviewPage), findsOneWidget);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      expect(find.byType(CreateRoomPage), findsOneWidget);
      expect(_where(page), AppRoutes.createRoom);
    });

    testWidgets(
      'the arrow of the top bar leaves the whole flow: back to Events',
      (tester) async {
        final page = await _open(tester);

        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();

        expect(find.byType(EventsPage), findsOneWidget);
        expect(find.byType(CreateRoomPage), findsNothing);
        expect(find.byType(CreateRoomReviewPage), findsNothing);
        expect(_where(page), AppRoutes.events);
      },
    );

    testWidgets(
      'the arrow, when the review was opened by the form only, goes to '
      'Events',
      (tester) async {
        final page = await _open(tester, push: false);
        page.router.go(AppRoutes.createRoom);
        await tester.pumpAndSettle();
        page.router.push(AppRoutes.createRoomReview);
        await tester.pumpAndSettle();
        expect(find.byType(CreateRoomReviewPage), findsOneWidget);

        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();

        expect(find.byType(EventsPage), findsOneWidget);
        expect(_where(page), AppRoutes.events);
      },
    );

    testWidgets(
      'the draft is kept after the arrow: the form has the title again',
      (tester) async {
        final page = await _open(tester);

        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        page.router.push(AppRoutes.createRoom);
        await tester.pumpAndSettle();

        expect(find.text('Midnight Grooves & Modular'), findsOneWidget);
      },
    );
  });

  group('what the page says', () {
    testWidgets(
      'the hero shows the title, the weekday, the description and the '
      'badge of the room',
      (tester) async {
        await _open(tester);

        expect(find.text('Midnight Grooves & Modular'), findsOneWidget);
        expect(find.text('SUNDAY SESSION'), findsOneWidget);
        expect(
          find.text('“Downtempo soul, rare grooves, and dusty breaks.”'),
          findsOneWidget,
        );
        expect(find.text('Public Room'), findsOneWidget);
        expect(find.text('50 m Perimeter'), findsNothing);
      },
    );

    testWidgets('a private room says Private Room, and a note for it', (
      tester,
    ) async {
      await _open(tester, fill: (draft) => draft.setPublic(false));

      expect(find.text('Private Room'), findsOneWidget);
      expect(
        find.text('Launching opens a private room. You invite friends next.'),
        findsOneWidget,
      );
    });

    testWidgets('a public room says what Launching does', (tester) async {
      await _open(tester);

      expect(
        find.text('Launching puts the room in Events for everyone.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'the rule Location + Time shows the pill with the radius, and the '
      'geofence texts',
      (tester) async {
        await _open(
          tester,
          fill: (draft) {
            draft.setRule(VotingRule.locationAndTime);
            draft.setRadius(80);
            draft.setPosition(const GeoPoint(48.8966, 2.3184));
          },
        );

        expect(find.text('80 m Perimeter'), findsOneWidget);
        expect(find.text('80 m Radial'), findsOneWidget);
        expect(find.text('Geofence'), findsOneWidget);
        expect(find.text('Perimeter Permissions Enforced'), findsOneWidget);
      },
    );

    testWidgets('the window says how long the room is open and when', (
      tester,
    ) async {
      await _open(tester);

      expect(find.text('5 Hours Live'), findsOneWidget);
      expect(find.text('Tonight · 9:00 PM — 2:00 AM +1 Day'), findsOneWidget);
    });

    testWidgets(
      'the header says Step 2 of 2 and the sentence about what to check',
      (tester) async {
        await _open(tester);

        expect(find.text('STEP 2 OF 2'), findsOneWidget);
        expect(find.text('Review & Broadcast'), findsOneWidget);
        expect(find.text('Review Room Architecture'), findsOneWidget);
      },
    );

    testWidgets(
      'nothing is drawn for the hardware, the crowd, the promotion mark or '
      'the crossfade (the backend has nothing for them)',
      (tester) async {
        await _open(tester);

        for (final word in [
          'Sound Node',
          'Sonos',
          'Nearby Audiophiles',
          'Promotion Mark',
          'crossfade',
          'Crate Library',
          'Master Host',
          'IoT',
        ]) {
          expect(find.textContaining(word), findsNothing, reason: word);
        }
      },
    );
  });

  group('more checks from the break run (4.11)', () {
    testWidgets('the header says what to check', (tester) async {
      await _open(tester);

      expect(
        find.text(
          'Check the voting rules, the time and the place before going live.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the top bar covers the whole width, from the left edge', (
      tester,
    ) async {
      await _open(tester);

      final bar = tester.getRect(find.byType(FrostedTopBar));
      expect(bar.left, 0);
      expect(bar.width, 390);
    });
  });

  group('Launch (4.12)', () {
    testWidgets('sends the room with POST events/ and opens the Events page', (
      tester,
    ) async {
      final page = await _open(tester);

      await tester.tap(find.text('Launch Room & Open Queue'));
      await tester.pumpAndSettle();

      expect(page.backend.createdEvents, hasLength(1));
      final body = page.backend.createdEvents.single;
      expect(body['title'], 'Midnight Grooves & Modular');
      expect(
        body['description'],
        'Downtempo soul, rare grooves, and dusty breaks.',
      );
      expect(body['is_public'], isTrue);
      expect(find.byType(LiveRoomPage), findsOneWidget);
      expect(find.byType(CreateRoomReviewPage), findsNothing);
      expect(find.byType(CreateRoomPage), findsNothing);
      expect(_where(page), AppRoutes.eventRoomFor('new-event-1'));
      expect(find.text('Midnight Grooves & Modular'), findsOneWidget);
      // The arrow of the room comes back to the Events tab.
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(EventsPage), findsOneWidget);
      expect(_where(page), AppRoutes.events);
    });

    testWidgets('the new room is in the Events list', (tester) async {
      // The tab starts with the chip *Live now* on, so the room must be live: it
      // started at 8:00 PM and it is 8:30 PM.
      await _open(
        tester,
        fill: (draft) => draft.setStart(DateTime(2026, 10, 25, 20)),
      );

      await tester.tap(find.text('Launch Room & Open Queue'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(EventsPage), findsOneWidget);
      expect(find.text('Midnight Grooves & Modular'), findsOneWidget);
    });

    testWidgets(
      'a room that starts later is not in the list while the chip Live now '
      'is on, and comes with Starting soon',
      (tester) async {
        await _open(tester);

        await tester.tap(find.text('Launch Room & Open Queue'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.text('Midnight Grooves & Modular'), findsNothing);

        await tester.tap(find.text('Starting soon'));
        await tester.pumpAndSettle();
        expect(find.text('Midnight Grooves & Modular'), findsOneWidget);
      },
    );

    testWidgets('the form is cleared: the next Create Room is empty', (
      tester,
    ) async {
      final page = await _open(tester);

      await tester.tap(find.text('Launch Room & Open Queue'));
      await tester.pumpAndSettle();

      expect(page.container.read(createRoomDraftProvider).title, '');
      page.router.push(AppRoutes.createRoom);
      await tester.pumpAndSettle();
      expect(find.text('Midnight Grooves & Modular'), findsNothing);
    });

    testWidgets(
      'while the room is on its way: a spinner, and both buttons wait',
      (tester) async {
        final answer = Completer<ResponseBody>();
        final page = await _open(
          tester,
          setUpBackend: (backend) =>
              backend.createEventAnswer = (options) => answer.future,
        );

        await tester.tap(find.text('Launch Room & Open Queue'));
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(iconNamed('arrow_right_12.svg'), findsNothing);
        await tester.tap(find.text('Edit'));
        await tester.pump();
        expect(find.byType(CreateRoomReviewPage), findsOneWidget);
        expect(_where(page), AppRoutes.createRoomReview);

        answer.complete(
          jsonAnswer(jsonEncode(sampleEvent(title: 'Midnight Grooves')), 201),
        );
        await tester.pumpAndSettle();
        expect(find.byType(LiveRoomPage), findsOneWidget);
      },
    );

    testWidgets('a second tap while it is on its way sends only one room', (
      tester,
    ) async {
      final answer = Completer<ResponseBody>();
      final page = await _open(
        tester,
        setUpBackend: (backend) =>
            backend.createEventAnswer = (options) => answer.future,
      );

      await tester.tap(find.text('Launch Room & Open Queue'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Launch Room & Open Queue'));
      await tester.pump(const Duration(milliseconds: 50));

      expect(page.backend.createdEvents, hasLength(1));
      answer.complete(
        jsonAnswer(jsonEncode(sampleEvent(title: 'Midnight Grooves')), 201),
      );
      await tester.pumpAndSettle();
    });

    testWidgets(
      'the page does not go back to the form while the form is cleared',
      (tester) async {
        final answer = Completer<ResponseBody>();
        await _open(
          tester,
          setUpBackend: (backend) =>
              backend.createEventAnswer = (options) => answer.future,
        );

        await tester.tap(find.text('Launch Room & Open Queue'));
        await tester.pump();
        answer.complete(
          jsonAnswer(jsonEncode(sampleEvent(title: 'Midnight Grooves')), 201),
        );
        await tester.pump();
        await tester.pump();

        // The form was cleared when the room was made, and the review page still shows
        // the room that was sent (it does not turn into an empty page).
        expect(find.byType(CreateRoomPage), findsNothing);
        await tester.pumpAndSettle();
        expect(find.byType(LiveRoomPage), findsOneWidget);
      },
    );

    testWidgets(
      'the backend says no: its sentence is above the buttons, in the error '
      'color, and the page stays',
      (tester) async {
        final page = await _open(
          tester,
          setUpBackend: (backend) =>
              backend.createEventAnswer = (options) async => jsonAnswer(
                '{"title": ["Ensure this field has no more than 200 characters."]}',
                400,
              ),
        );

        await tester.tap(find.text('Launch Room & Open Queue'));
        await tester.pumpAndSettle();

        const sentence = 'Ensure this field has no more than 200 characters.';
        expect(find.text(sentence), findsOneWidget);
        expect(styleOf(tester, sentence).color, AppColors.textError);
        expect(find.byType(CreateRoomReviewPage), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(iconNamed('arrow_right_12.svg'), findsOneWidget);
        expect(
          find.text('Launching puts the room in Events for everyone.'),
          findsNothing,
        );
        // Nothing is lost.
        expect(
          page.container.read(createRoomDraftProvider).title,
          'Midnight Grooves & Modular',
        );
      },
    );

    testWidgets(
      'after a problem Launch works again, and the sentence goes away',
      (tester) async {
        var refuse = true;
        final page = await _open(
          tester,
          setUpBackend: (backend) =>
              backend.createEventAnswer = (options) async {
                if (refuse) return jsonAnswer('{"title": ["No."]}', 400);
                return jsonAnswer(jsonEncode(sampleEvent(title: 'Done')), 201);
              },
        );
        await tester.tap(find.text('Launch Room & Open Queue'));
        await tester.pumpAndSettle();
        expect(find.text('No.'), findsOneWidget);

        refuse = false;
        await tester.tap(find.text('Launch Room & Open Queue'));
        await tester.pump();
        expect(find.text('No.'), findsNothing);
        await tester.pumpAndSettle();

        expect(page.backend.createdEvents, hasLength(2));
        expect(find.byType(LiveRoomPage), findsOneWidget);
      },
    );

    testWidgets(
      'after a problem Edit still goes back to the form with the values',
      (tester) async {
        await _open(
          tester,
          setUpBackend: (backend) =>
              backend.createEventAnswer = (options) async =>
                  jsonAnswer('{"title": ["No."]}', 400),
        );
        await tester.tap(find.text('Launch Room & Open Queue'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();

        expect(find.byType(CreateRoomPage), findsOneWidget);
        expect(find.text('Midnight Grooves & Modular'), findsOneWidget);
      },
    );

    testWidgets('a server that is off: the sentence says so', (tester) async {
      await _open(
        tester,
        setUpBackend: (backend) =>
            backend.createEventAnswer = (options) async =>
                throw DioException.connectionError(
                  requestOptions: options,
                  reason: 'The server is off (a fake, for the test).',
                ),
      );

      await tester.tap(find.text('Launch Room & Open Queue'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          "Can't reach the server. Check your connection and the server address.",
        ),
        findsOneWidget,
      );
      expect(find.byType(CreateRoomReviewPage), findsOneWidget);
    });

    testWidgets(
      'the user leaves while the room is on its way: the room is still '
      'made, the form is cleared, nothing breaks',
      (tester) async {
        final answer = Completer<ResponseBody>();
        final page = await _open(
          tester,
          setUpBackend: (backend) =>
              backend.createEventAnswer = (options) => answer.future,
        );
        await tester.tap(find.text('Launch Room & Open Queue'));
        await tester.pump();

        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        expect(find.byType(EventsPage), findsOneWidget);
        answer.complete(
          jsonAnswer(jsonEncode(sampleEvent(title: 'Midnight Grooves')), 201),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(page.container.read(createRoomDraftProvider).title, '');
        expect(find.byType(EventsPage), findsOneWidget);
      },
    );

    testWidgets('the user leaves, and the backend says no: nothing breaks', (
      tester,
    ) async {
      final answer = Completer<ResponseBody>();
      final page = await _open(
        tester,
        setUpBackend: (backend) =>
            backend.createEventAnswer = (options) => answer.future,
      );
      await tester.tap(find.text('Launch Room & Open Queue'));
      await tester.pump();

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      answer.complete(jsonAnswer('{"title": ["No."]}', 400));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        page.container.read(createRoomDraftProvider).title,
        'Midnight Grooves & Modular',
      );
    });
  });
}
