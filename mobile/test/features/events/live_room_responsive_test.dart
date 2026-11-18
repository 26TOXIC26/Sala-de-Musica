import 'dart:convert';

import 'package:app/app/theme/app_layout.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/features/events/live_room_header.dart';
import 'package:app/features/events/live_room_now_card.dart';
import 'package:app/features/events/live_room_page.dart';
import 'package:app/features/events/live_room_queue.dart';
import 'package:app/features/events/live_room_suggest_button.dart';
import 'package:app/features/events/live_room_toast.dart';
import 'package:app/features/player/mini_player_dock.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/mini_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_audio_engine.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The live room on every size of window (bonus VI.1). The room is not a tab, so its
// space is the whole window:
// - a phone keeps the Figma column (live_room_page_test checks it at 390);
// - a tablet held upright: the same column in the middle, at most
//   AppLayout.readingMaxWidth wide, and the big card puts its cover beside the song;
// - a big tablet or a computer: the room on the left (400, or 440 on a computer) and
//   the queue on the right (at most 640), together in the middle, each pane scrolling
//   by itself; the floating mini player is under the queue;
// - a phone held sideways: two panes from 720 wide (a room pane of 340), else one
//   column; the big card is the low one, and *Suggest a track* comes before it, so
//   it is in the window.

const _seedId = '1e684429-2d40-4da5-8f23-37ad4b691cf7';

/// Twelve songs; with [previews] the clock of the room says that the top one plays when the room opens
/// (the mini player shows).
List<Map<String, Object?>> _queue({int count = 12, bool previews = false}) => [
  for (var i = 0; i < count; i++)
    sampleQueueRow(
      id: 'row-$i',
      trackId: 'deezer-$i',
      title: 'Song $i',
      score: 40 - i,
      preview: previews ? 'https://p.test/$i.mp3' : null,
    ),
];

Future<FakeAuthBackend> _open(
  WidgetTester tester,
  Size window, {
  String location = '/events/$_seedId',
  List<Map<String, Object?>>? queue,
  void Function(FakeAuthBackend backend)? setUp,
}) async {
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  if (queue != null) {
    backend.queues[_seedId] = queue;
    // The clock of the room says that the top song plays, since 5 seconds: the phone plays it, and the mini
    // player shows (a room plays only what the clock says).
    if (queue.isNotEmpty && queue.first['preview_audio_url'] != null) {
      final now = DateTime.now().millisecondsSinceEpoch;
      backend.playbacks[_seedId] = playbackRow(
        track: queue.first,
        serverTime: now,
        startedAt: now - 5000,
      );
    }
  }
  setUp?.call(backend);
  await pumpApp(
    tester,
    location: location,
    adapter: backend.adapter,
    audioEngine: FakeAudioEngine(),
    window: window,
    settleTime: const Duration(milliseconds: 100),
  );
  return backend;
}

Rect _rect(WidgetTester tester, Type type) =>
    tester.getRect(find.byType(type).first);

/// The cover of the big card (a music note: the songs of the tests have no cover).
Rect _cover(WidgetTester tester) => tester.getRect(
  find.descendant(
    of: find.byType(LiveRoomNowCard),
    matching: find.byType(EventCoverPlaceholder),
  ),
);

/// The round play button of the big card (the last button of the card).
Rect _playButton(WidgetTester tester) => tester.getRect(
  find
      .descendant(
        of: find.byType(LiveRoomNowCard),
        matching: find.byType(InkWell),
      )
      .last,
);

void main() {
  setUpAll(loadAppFonts);

  group('a tablet held upright (768 x 1024): one column in the middle', () {
    testWidgets('the blocks keep the Figma order, 704 wide (32 on each side), '
        'in one scroll view', (tester) async {
      await _open(tester, const Size(768, 1024));

      final side = AppLayout.pagePadding(WindowSize.medium);
      for (final type in [
        LiveRoomHeader,
        LiveRoomNowCard,
        LiveRoomSuggestButton,
        LiveRoomQueueHeading,
        LiveRoomTrackRow,
      ]) {
        final rect = _rect(tester, type);
        expect(rect.left, side, reason: '$type');
        expect(rect.width, 768 - 2 * side, reason: '$type');
      }
      expect(_rect(tester, LiveRoomHeader).top, 64 + 16);
      expect(
        _rect(tester, LiveRoomQueueHeading).top,
        greaterThan(_rect(tester, LiveRoomSuggestButton).bottom),
      );
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      // The arrow of the bar stands at the edge of the column (its round area
      // starts 8 before it, like the 12 of Figma on a phone).
      expect(tester.getRect(find.byTooltip('Back')).left, side - 8);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the big card puts the cover beside the song: 224 high', (
      tester,
    ) async {
      await _open(tester, const Size(768, 1024), queue: _queue());

      final card = _rect(tester, LiveRoomNowCard);
      final cover = _cover(tester);
      expect(card.width, greaterThanOrEqualTo(LiveRoomNowCard.sideMinWidth));
      expect(card.height, 16 + 192 + 16);
      expect(cover.size, const Size(176, 176));
      expect(cover.topLeft, Offset(card.left + 16, card.top + 16 + 8));
      // The song starts after the cover and its disc (24), and 24 of space.
      final title = tester.getRect(
        find.descendant(
          of: find.byType(LiveRoomNowCard),
          matching: find.text('Song 0'),
        ),
      );
      expect(title.left, cover.right + 24 + 24);
      expect(_playButton(tester).right, card.right - 16);
    });

    testWidgets('the mini player floats in the middle, 560 wide, 16 from the '
        'foot, and the end of the queue stays above it', (tester) async {
      await _open(tester, const Size(768, 1024), queue: _queue(previews: true));

      expect(
        _rect(tester, MiniPlayer),
        const Rect.fromLTWH(
          (768 - MiniPlayerDock.maxWidth) / 2,
          1024 - 16 - 64,
          MiniPlayerDock.maxWidth,
          64,
        ),
      );
      await tester.drag(
        find.byType(LiveRoomTrackRow).first,
        const Offset(0, -5000),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(LiveRoomTrackRow).last).bottom,
        1024 - 32 - 80,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('a big tablet (1024 x 768): the room and the queue side by side', () {
    testWidgets('the room pane is 400 wide on the left, the queue takes the '
        'rest on the right, 24 apart; both start 16 under the bar', (
      tester,
    ) async {
      await _open(tester, const Size(1024, 768));

      final side = AppLayout.pagePadding(WindowSize.expanded);
      const start = 400.0;
      for (final type in [
        LiveRoomHeader,
        LiveRoomNowCard,
        LiveRoomSuggestButton,
      ]) {
        final rect = _rect(tester, type);
        expect(rect.left, side, reason: '$type');
        expect(rect.width, start, reason: '$type');
      }
      final queueLeft = side + start + AppLayout.columnGap;
      for (final type in [LiveRoomQueueHeading, LiveRoomTrackRow]) {
        final rect = _rect(tester, type);
        expect(rect.left, queueLeft, reason: '$type');
        expect(rect.right, 1024 - side, reason: '$type');
      }
      expect(_rect(tester, LiveRoomHeader).top, 64 + 16);
      expect(_rect(tester, LiveRoomQueueHeading).top, 64 + 16);
      // The room pane holds the Figma card (the window is high enough for it).
      expect(_rect(tester, LiveRoomNowCard).height, 406);
      expect(find.byType(SingleChildScrollView), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a long queue scrolls by itself: the big card stays', (
      tester,
    ) async {
      await _open(tester, const Size(1024, 768), queue: _queue());
      final card = _rect(tester, LiveRoomNowCard);
      final firstRow = _rect(tester, LiveRoomTrackRow);

      await tester.drag(
        find.byType(LiveRoomTrackRow).first,
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();

      expect(_rect(tester, LiveRoomNowCard), card);
      expect(_rect(tester, LiveRoomTrackRow).top, firstRow.top - 200);
    });

    testWidgets('the mini player floats under the queue, as wide as it, and '
        'not over the big card', (tester) async {
      await _open(tester, const Size(1024, 768), queue: _queue(previews: true));

      final side = AppLayout.pagePadding(WindowSize.expanded);
      final queueLeft = side + 400 + AppLayout.columnGap;
      final mini = _rect(tester, MiniPlayer);
      expect(
        mini,
        Rect.fromLTWH(queueLeft, 768 - 80, 1024 - side - queueLeft, 64),
      );
      expect(mini.left, greaterThan(_rect(tester, LiveRoomNowCard).right));

      await tester.drag(
        find.byType(LiveRoomTrackRow).first,
        const Offset(0, -5000),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(LiveRoomTrackRow).last).bottom,
        768 - 32 - 80,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('a computer: the two panes are together in the middle', () {
    testWidgets('1440 x 900: a room pane of 440 and a queue of 640, in the '
        'middle', (tester) async {
      await _open(tester, const Size(1440, 900));

      const group = 440 + AppLayout.columnGap + 640;
      const side = (1440 - group) / 2;
      expect(_rect(tester, LiveRoomHeader).left, side);
      expect(_rect(tester, LiveRoomHeader).width, 440);
      expect(_rect(tester, LiveRoomNowCard).width, 440);
      final heading = _rect(tester, LiveRoomQueueHeading);
      expect(heading.left, side + 440 + AppLayout.columnGap);
      expect(heading.width, 640);
      expect(heading.right, 1440 - side);
      // The Figma card, with its cover in the middle of the card.
      final card = _rect(tester, LiveRoomNowCard);
      expect(_cover(tester).center.dx, card.center.dx);
      expect(tester.getRect(find.byTooltip('Back')).left, side - 8);
      expect(tester.takeException(), isNull);
    });

    testWidgets('1920 x 1080: the same panes, in the middle of the window', (
      tester,
    ) async {
      await _open(
        tester,
        const Size(1920, 1080),
        queue: _queue(previews: true),
      );

      const group = 440 + AppLayout.columnGap + 640;
      const side = (1920 - group) / 2;
      expect(_rect(tester, LiveRoomHeader).left, side);
      const queueLeft = side + 440 + AppLayout.columnGap;
      final heading = _rect(tester, LiveRoomQueueHeading);
      expect(heading.left, queueLeft);
      expect(heading.right, 1920 - side);
      // The mini player is 560 wide, in the middle of the queue.
      final mini = _rect(tester, MiniPlayer);
      expect(mini.width, MiniPlayerDock.maxWidth);
      expect(mini.center.dx, heading.center.dx);
      expect(mini.bottom, 1080 - 16);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a low window of a computer (1280 x 700) gets the low card, so '
        'Suggest a track stays in sight', (tester) async {
      await _open(tester, const Size(1280, 700));

      expect(
        _cover(tester).size,
        const Size.square(LiveRoomNowCard.shortCoverSize),
      );
      expect(_rect(tester, LiveRoomSuggestButton).bottom, lessThan(700));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a long refused vote is a message of at most 560 in the middle '
        'of the window, under the bar', (tester) async {
      await _open(
        tester,
        const Size(1440, 900),
        queue: _queue(),
        setUp: (backend) => backend.voteAnswer = (options) async => jsonAnswer(
          jsonEncode({
            'error':
                'You are outside the event perimeter (120m away, max allowed '
                '50m). Come closer to the place of the event to vote.',
          }),
          403,
        ),
      );

      await tester.tap(find.text('39'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final toast = _rect(tester, LiveRoomToast);
      expect(toast.width, AppLayout.formMaxWidth);
      expect(toast.center.dx, 720);
      expect(toast.top, 64 + 8);
      expect(tester.takeException(), isNull);
      await tester.pump(LiveRoomPage.toastTime);
    });

    testWidgets('the problem banner is 560 wide in the middle', (tester) async {
      await _open(tester, const Size(1440, 900), location: '/events/no-room');

      final banner = _rect(tester, AppBanner);
      expect(banner.width, AppLayout.formMaxWidth);
      expect(banner.center.dx, 720);
      expect(banner.top, 64 + 16);
      // The arrow stands at the edge of the sentence, not at the edge of the two
      // panes that the room would have.
      expect(tester.getRect(find.byTooltip('Back')).left, banner.left - 8);
      expect(tester.takeException(), isNull);
    });
  });

  group('a phone held sideways (short)', () {
    testWidgets('844 x 390: two panes, a room pane of 340 with the low card', (
      tester,
    ) async {
      await _open(tester, const Size(844, 390), queue: _queue());

      expect(_rect(tester, LiveRoomHeader).left, 40);
      expect(_rect(tester, LiveRoomNowCard).width, 340);
      final heading = _rect(tester, LiveRoomQueueHeading);
      expect(heading.left, 40 + 340 + AppLayout.columnGap);
      expect(heading.right, 844 - 40);
      expect(heading.top, 64 + 16);
      expect(
        _cover(tester).size,
        const Size.square(LiveRoomNowCard.shortCoverSize),
      );
      expect(find.byType(SingleChildScrollView), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the room pane puts Suggest a track before the big card', (
      tester,
    ) async {
      await _open(tester, const Size(844, 390), queue: _queue());

      final header = _rect(tester, LiveRoomHeader);
      final suggest = _rect(tester, LiveRoomSuggestButton);
      final card = _rect(tester, LiveRoomNowCard);
      expect(suggest.top, header.bottom + 16);
      expect(card.top, suggest.bottom + 16);
      expect(suggest.width, 340);
    });

    for (final window in const [
      Size(844, 390),
      Size(932, 430),
      Size(740, 360),
      Size(667, 375),
    ]) {
      testWidgets('${window.width.toInt()} x ${window.height.toInt()}: Suggest '
          'a track is in the window, without a scroll', (tester) async {
        await _open(tester, window, queue: _queue(previews: true));

        expect(
          _rect(tester, LiveRoomSuggestButton).bottom,
          lessThanOrEqualTo(window.height),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('844 x 390 with a song: the mini player is under the queue', (
      tester,
    ) async {
      await _open(tester, const Size(844, 390), queue: _queue(previews: true));

      final heading = _rect(tester, LiveRoomQueueHeading);
      final mini = _rect(tester, MiniPlayer);
      expect(mini.left, heading.left);
      expect(mini.right, heading.right);
      expect(mini.bottom, 390 - 16);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the notches of a phone held sideways stay free: the panes and '
        'the mini player are inside them', (tester) async {
      tester.view.padding = const FakeViewPadding(
        left: 47,
        right: 47,
        bottom: 21,
      );
      await _open(tester, const Size(844, 390), queue: _queue(previews: true));

      // 750 between the notches: the side room of a tablet (32) inside them.
      const left = 47 + 32.0;
      expect(_rect(tester, LiveRoomHeader).left, left);
      final heading = _rect(tester, LiveRoomQueueHeading);
      expect(heading.left, left + 340 + AppLayout.columnGap);
      expect(heading.right, 844 - left);
      expect(tester.getRect(find.byTooltip('Back')).left, left - 8);
      final mini = _rect(tester, MiniPlayer);
      expect(mini.left, heading.left);
      expect(mini.right, heading.right);
      expect(mini.bottom, 390 - 21 - 16);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '667 x 375: one column (the queue would be too narrow beside the '
      'room) with the low card',
      (tester) async {
        await _open(tester, const Size(667, 375));

        expect(_rect(tester, LiveRoomHeader).left, 32);
        expect(_rect(tester, LiveRoomHeader).width, 667 - 64);
        expect(_rect(tester, LiveRoomQueueHeading).left, 32);
        expect(
          _cover(tester).size,
          const Size.square(LiveRoomNowCard.shortCoverSize),
        );
        expect(find.byType(SingleChildScrollView), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('a small phone (320 x 568)', () {
    testWidgets('keeps the Figma column, with the cover in the middle of the '
        'card and its disc inside it', (tester) async {
      await _open(tester, const Size(320, 568));

      final card = _rect(tester, LiveRoomNowCard);
      expect(card.left, 20);
      expect(card.width, 280);
      final cover = _cover(tester);
      expect(cover.size, const Size(176, 176));
      expect(cover.center.dx, card.center.dx);
      // The disc peeks out 24 on the right, inside the 16 of the card.
      expect(cover.right + 24, lessThanOrEqualTo(card.right - 16));
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
