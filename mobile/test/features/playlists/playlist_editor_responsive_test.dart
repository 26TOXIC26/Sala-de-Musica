import 'package:app/app/theme/app_layout.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/playlists/editor_command_bar.dart';
import 'package:app/features/playlists/editor_conflict_card.dart';
import 'package:app/features/playlists/editor_header_card.dart';
import 'package:app/features/playlists/editor_queue_heading.dart';
import 'package:app/features/playlists/editor_sync_banner.dart';
import 'package:app/features/playlists/playlist_editor_page.dart';
import 'package:app/features/profile/my_avatar.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:dio/dio.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/editor_drag_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The editor of a playlist on every size of window (bonus VI.1). A phone keeps the Figma
// frame (see `playlist_editor_page_test.dart`); a tablet or a low window keeps the same
// column in the middle; a big window shows two panes: the playlist and its buttons on the
// left, the songs on the right (the same list that the user drags by its handles).

const _id = 'p-wide';
final _now = DateTime.utc(2026, 10, 27, 12);

Map<String, Object?> _playlist({int songs = 12}) => samplePlaylist(
  id: _id,
  title: 'My Crate',
  creatorName: 'Maya',
  myRole: 'OWNER',
  tracks: [
    for (var i = 0; i < songs; i++)
      samplePlaylistTrack(
        id: 'row-$i',
        trackId: '${100 + i}',
        title: 'Song ${String.fromCharCode(65 + i)}',
        artist: 'Artist',
        position: (i + 1) * 1000.0,
      ),
  ],
);

Future<FakeAuthBackend> _open(
  WidgetTester tester,
  Size window, {
  int songs = 12,
  FakeAuthBackend? backend,
}) async {
  final fake = backend ?? FakeAuthBackend();
  fake
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..playlists = [_playlist(songs: songs)];
  await pumpApp(
    tester,
    location: '/playlists/$_id',
    adapter: fake.adapter,
    window: window,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
  return fake;
}

/// The backend breaks (a 500): a problem that is **not** the network. (A server that cannot be reached
/// is the offline mode now, which keeps the change on the phone: see `playlist_editor_offline_test.dart`.)
Future<ResponseBody> _serverFails(RequestOptions options) async =>
    jsonAnswer('{"detail":"The server broke."}', 500);

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

Finder _inPage(Finder finder) =>
    find.descendant(of: find.byType(PlaylistEditorPage), matching: finder);

/// The scroll view of the songs (the only `CustomScrollView` of the page).
ScrollPosition _songsPosition(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.byType(Scrollable),
      ),
    )
    .position;

/// Where the two panes start, for a page that starts at [pageLeft] and is [pageWidth] wide
/// with a left pane [paneWidth] wide.
({double left, double listLeft, double right}) _panes(
  double pageLeft,
  double pageWidth,
  double paneWidth,
) {
  final side = AppLayout.sideInset(pageWidth, maxWidth: AppLayout.wideMaxWidth);
  final left = pageLeft + side;
  return (
    left: left,
    listLeft: left + paneWidth + AppLayout.columnGap,
    right: pageLeft + pageWidth - side,
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('one column in the middle', () {
    testWidgets('a tablet held upright (768 x 1024): the column of the phone, '
        'centred, the buttons after the songs', (tester) async {
      await _open(tester, const Size(768, 1024));

      expect(tester.takeException(), isNull);
      // The page is 680 wide (the rail is 88): the column takes 680 - 2 x 32.
      final side = AppLayout.sideInset(680, maxWidth: 640);
      final card = _rect(tester, find.byType(EditorHeaderCard));
      expect(card, Rect.fromLTWH(88 + side, 80, 680 - 2 * side, 128));
      expect(_inPage(find.byType(CustomScrollView)), findsOneWidget);
      expect(_inPage(find.byType(SingleChildScrollView)), findsNothing);
      final first = _rect(tester, rowOf('Song A'));
      expect(first.left, card.left);
      expect(first.width, card.width);
      expect(
        _rect(tester, find.byType(MyAvatar)).right,
        card.right,
        reason: 'the header lines up with the column',
      );

      await tester.drag(find.text('Song A'), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(
        _rect(tester, find.byType(EditorCommandBar)).top,
        _rect(tester, rowOf('Song L')).bottom + 24,
      );
    });

    testWidgets('a phone held sideways (844 x 390): the same column, 640 wide '
        'in the middle (a low window has no panes)', (tester) async {
      await _open(tester, const Size(844, 390));

      expect(tester.takeException(), isNull);
      final card = _rect(tester, find.byType(EditorHeaderCard));
      expect(card.width, 640);
      expect(card.center.dx, closeTo(88 + (844 - 88) / 2, 0.01));
      expect(_inPage(find.byType(CustomScrollView)), findsOneWidget);
      expect(find.byType(SliverReorderableList), findsOneWidget);
    });

    testWidgets('a big window that is low (1024 x 400) keeps the one column', (
      tester,
    ) async {
      await _open(tester, const Size(1024, 400));

      expect(tester.takeException(), isNull);
      final card = _rect(tester, find.byType(EditorHeaderCard));
      expect(card.width, 640);
      expect(_inPage(find.byType(SingleChildScrollView)), findsNothing);
    });

    testWidgets('a small phone (320 x 568) keeps the Figma frame', (
      tester,
    ) async {
      await _open(tester, const Size(320, 568));

      expect(tester.takeException(), isNull);
      expect(
        _rect(tester, find.byType(EditorHeaderCard)),
        const Rect.fromLTWH(20, 80, 280, 128),
      );
      expect(_rect(tester, rowOf('Song A')).left, 20);
    });
  });

  group('two panes', () {
    testWidgets('a big tablet (1024 x 768): the playlist and its buttons on '
        'the left (400), the songs on the right', (tester) async {
      await _open(tester, const Size(1024, 768));

      expect(tester.takeException(), isNull);
      final panes = _panes(88, 1024 - 88, 400);
      final card = _rect(tester, find.byType(EditorHeaderCard));
      expect(card, Rect.fromLTWH(panes.left, 80, 400, 128));
      final banner = _rect(tester, find.byType(EditorSyncBanner));
      expect(banner, Rect.fromLTWH(panes.left, 216, 400, 40));
      // The two big buttons come right under the bar of the live link: always in sight.
      final buttons = _rect(tester, find.byType(EditorCommandBar));
      expect(buttons, Rect.fromLTWH(panes.left, 272, 400, 48));

      final heading = _rect(tester, find.byType(EditorQueueHeading));
      expect(heading.left, panes.listLeft);
      expect(heading.right, panes.right);
      expect(heading.top, card.top);
      final first = _rect(tester, rowOf('Song A'));
      expect(first.left, panes.listLeft);
      expect(first.right, panes.right);
      expect(first.top, heading.bottom + 4);
      // The header lines up with the two panes.
      expect(_rect(tester, find.byType(MyAvatar)).right, panes.right);
    });

    testWidgets('the narrowest two panes (928 x 700, a page of 840): a left '
        'pane of 360, so the songs keep room', (tester) async {
      await _open(tester, const Size(928, 700));

      expect(tester.takeException(), isNull);
      final panes = _panes(88, 928 - 88, 360);
      expect(_rect(tester, find.byType(EditorHeaderCard)).width, 360);
      final first = _rect(tester, rowOf('Song A'));
      expect(first.left, panes.listLeft);
      expect(first.right, panes.right);
      expect(first.width, greaterThanOrEqualTo(360));
    });

    testWidgets('a computer (1440 x 900): the panes start after the side bar; '
        'the left pane is 480 (the songs keep more than 560 beside it)', (
      tester,
    ) async {
      await _open(tester, const Size(1440, 900));

      expect(tester.takeException(), isNull);
      final panes = _panes(248, 1440 - 248, 480);
      expect(_rect(tester, find.byType(EditorHeaderCard)).left, panes.left);
      expect(_rect(tester, find.byType(EditorHeaderCard)).width, 480);
      final first = _rect(tester, rowOf('Song A'));
      expect(first.left, panes.listLeft);
      expect(first.right, panes.right);
      expect(first.width, greaterThanOrEqualTo(560));
    });

    testWidgets('a big screen (1920 x 1080): a left pane of 480, both panes '
        'at most the widest width, in the middle', (tester) async {
      await _open(tester, const Size(1920, 1080));

      expect(tester.takeException(), isNull);
      final panes = _panes(248, 1920 - 248, 480);
      expect(panes.right - panes.left, AppLayout.wideMaxWidth);
      final card = _rect(tester, find.byType(EditorHeaderCard));
      expect(card.left, panes.left);
      expect(card.width, 480);
      expect(_rect(tester, rowOf('Song A')).right, panes.right);
      expect(_rect(tester, find.byType(MyAvatar)).right, panes.right);
    });

    testWidgets('the songs scroll alone: the card and the buttons stay', (
      tester,
    ) async {
      await _open(tester, const Size(1024, 768));
      final buttons = _rect(tester, find.byType(EditorCommandBar));

      await tester.drag(find.text('Song B'), const Offset(0, -300));
      await tester.pumpAndSettle();

      expect(_songsPosition(tester).pixels, greaterThan(0));
      expect(_rect(tester, find.byType(EditorCommandBar)), buttons);
      expect(_rect(tester, find.byType(EditorHeaderCard)).top, 80);
    });

    testWidgets('a song is still dragged by its handle, in one list', (
      tester,
    ) async {
      await _open(tester, const Size(1440, 900), songs: 4);

      expect(find.byType(SliverReorderableList), findsOneWidget);
      await dragRow(tester, 'Song A', 90);

      expect(rowTitles(tester), ['Song B', 'Song A', 'Song C', 'Song D']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a song held at the bottom of the pane scrolls the songs', (
      tester,
    ) async {
      await _open(tester, const Size(1024, 768));
      expect(_songsPosition(tester).pixels, 0);

      final gesture = await tester.startGesture(
        tester.getCenter(gripOf('Song A')),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.moveBy(const Offset(0, 300));
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.moveBy(const Offset(0, 330));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(_songsPosition(tester).pixels, greaterThan(100));
      await gesture.up();
      // The drop saves the move: the call and its answer.
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(rowTitles(tester).first, isNot('Song A'));
    });

    testWidgets('a problem shows under the buttons, in the left pane', (
      tester,
    ) async {
      final backend = FakeAuthBackend()..reorderAnswer = _serverFails;
      await _open(tester, const Size(1024, 768), songs: 4, backend: backend);

      await dragRow(tester, 'Song A', 90);

      final banner = _rect(tester, find.byType(AppBanner));
      final buttons = _rect(tester, find.byType(EditorCommandBar));
      expect(banner.left, buttons.left);
      expect(banner.width, buttons.width);
      expect(banner.top, buttons.bottom + 16);
    });

    testWidgets('the card of a conflict shows under the buttons too', (
      tester,
    ) async {
      final backend = await _open(tester, const Size(1024, 768), songs: 4);
      backend.anotherUserMoves(_id, 'row-3', 500.0);

      await dragRow(tester, 'Song A', 90);

      final card = _rect(tester, find.byType(EditorConflictCard));
      final buttons = _rect(tester, find.byType(EditorCommandBar));
      expect(card.left, buttons.left);
      expect(card.top, buttons.bottom + 16);
    });

    testWidgets('a playlist with no song says so in the right pane, and '
        'points to the button on the left', (tester) async {
      await _open(tester, const Size(1440, 900), songs: 0);

      expect(tester.takeException(), isNull);
      final empty = _rect(tester, find.text('No songs yet'));
      final buttons = _rect(tester, find.byType(EditorCommandBar));
      expect(empty.left, greaterThan(buttons.right));
      expect(
        find.text('Add the first song with the button Add Track.'),
        findsOneWidget,
      );
    });
  });

  group('a playlist that does not load', () {
    testWidgets('on a computer (1440 x 900) the banner of a problem lines up '
        'with the two panes, as wide as the Library banner', (tester) async {
      final backend = FakeAuthBackend()..playlistDetailAnswer = _serverFails;
      await _open(tester, const Size(1440, 900), backend: backend);

      expect(tester.takeException(), isNull);
      final panes = _panes(248, 1440 - 248, 480);
      final banner = _rect(tester, find.byType(AppBanner));
      expect(banner.left, panes.left);
      expect(banner.right, panes.right);
    });

    testWidgets('on a tablet (768 x 1024) it stays in the one column', (
      tester,
    ) async {
      final backend = FakeAuthBackend()..playlistDetailAnswer = _serverFails;
      await _open(tester, const Size(768, 1024), backend: backend);

      final side = AppLayout.sideInset(680, maxWidth: 640);
      final banner = _rect(tester, find.byType(AppBanner));
      expect(banner.left, 88 + side);
      expect(banner.width, 680 - 2 * side);
    });
  });

  group('on a computer the words of a song answer the mouse', () {
    testWidgets('a hand over the name of the song, a grabbing hand over the '
        'handle', (tester) async {
      await _open(tester, const Size(1440, 900));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      MouseCursor cursor() =>
          RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1)!;

      await mouse.addPointer(location: tester.getCenter(find.text('Song A')));
      await tester.pump();
      expect(cursor(), SystemMouseCursors.click);

      await mouse.moveTo(tester.getCenter(gripOf('Song A')));
      await tester.pump();
      expect(cursor(), SystemMouseCursors.grab);
    });
  });

  group('a bigger text (the setting of the device)', () {
    void bigText(WidgetTester tester, double scale) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }

    for (final scale in const [1.25, 1.5]) {
      for (final window in const [Size(1024, 768), Size(1440, 900)]) {
        testWidgets('${window.width.round()} x ${window.height.round()} at '
            'x$scale: the two panes do not overflow', (tester) async {
          bigText(tester, scale);
          await _open(tester, window);

          expect(tester.takeException(), isNull);
          expect(find.byType(EditorCommandBar), findsOneWidget);
        });
      }
    }
  });

  group('a window that is resized', () {
    testWidgets('across the sizes of the layout nothing breaks and the songs '
        'stay', (tester) async {
      await _open(tester, const Size(1440, 900));
      expect(find.byType(SingleChildScrollView), findsWidgets);

      for (final window in const [
        Size(768, 1024),
        Size(390, 844),
        Size(844, 390),
        Size(1920, 1080),
        Size(320, 568),
      ]) {
        tester.view.physicalSize = window;
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: '$window');
        expect(rowOf('Song A'), findsOneWidget, reason: '$window');
      }
    });
  });
}
