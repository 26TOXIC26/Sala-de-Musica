import 'dart:async';

import 'package:app/app/music_room_app.dart';
import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/data/player_controller.dart';
import 'package:app/data/track.dart';
import 'package:app/features/player/now_playing_view.dart';
import 'package:app/features/player/playback_controls.dart';
import 'package:app/features/player/playback_timeline.dart';
import 'package:app/features/player/room_context_bar.dart';
import 'package:app/features/player/up_next_card.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/empty_state.dart';
import 'package:app/shared/widgets/track_artwork.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_audio_engine.dart';
import '../../helpers/fake_my_profile.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Now Playing page on every size of window (bonus VI.1). The page is not a tab,
// so its space is the whole window:
// - a phone keeps the Figma column (now_playing_view_test checks it at 390);
// - a tablet held upright: the same column in the middle, at most
//   AppLayout.formMaxWidth wide, with a cover of up to 400;
// - a big tablet or a computer: the cover (at most 480 with its frame) and the song
//   with its buttons beside it (400, or 440 on a computer), both in the middle of
//   the window;
// - a phone held sideways: the same two parts, the cover as high as the window
//   allows, so the play button is always in sight.

void _nothing() {}

/// The page as the app shows it ([full] `false`: the title, the line and the play
/// button), or with every part of Figma ([full] `true`, like the style guide).
Future<void> _open(
  WidgetTester tester,
  Size window, {
  bool full = false,
  EdgeInsets inset = EdgeInsets.zero,
}) async {
  tester.view.physicalSize = window;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: noProfile,
      child: MaterialApp(
        theme: AppTheme.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(padding: inset),
          child: child!,
        ),
        home: Scaffold(
          body: NowPlayingView(
            title: 'Sunset Flight',
            artist: 'Arlo Parks & Ezra',
            position: const Duration(seconds: 12),
            duration: const Duration(seconds: 30),
            isPlaying: true,
            onClose: _nothing,
            onProfile: _nothing,
            onPlayPause: _nothing,
            onSeek: (_) {},
            room: full
                ? const NowPlayingRoom(
                    name: 'Sunday Rooftop Session',
                    status: 'Live Sync',
                    listeners: 8,
                    faces: ['AP', 'EZ', 'ML'],
                    moreFaces: 5,
                  )
                : null,
            onVote: full ? _nothing : null,
            onShuffle: full ? _nothing : null,
            onPrevious: full ? _nothing : null,
            onNext: full ? _nothing : null,
            onRepeat: full ? _nothing : null,
            onSave: full ? _nothing : null,
            upNext: full
                ? const NowPlayingNext(
                    title: 'Borderline',
                    artist: 'Kadhja Bonet',
                    votes: 24,
                    queueSize: 14,
                  )
                : null,
            onViewQueue: full ? _nothing : null,
            onSuggest: full ? _nothing : null,
          ),
        ),
      ),
    ),
  );
}

/// The picture of the big cover (the next song has a small one).
Rect _cover(WidgetTester tester) =>
    tester.getRect(find.byType(TrackArtwork).first);

/// The player buttons: the last part of the song when the page is not [full].
Rect _songBottom(WidgetTester tester) =>
    tester.getRect(find.byType(PlaybackControls));

void main() {
  setUpAll(loadAppFonts);

  group('a tablet held upright (768 x 1024): one column in the middle', () {
    testWidgets(
      'the column is 560 wide, the cover is 400 square in its middle, '
      'and everything is in the window',
      (tester) async {
        await _open(tester, const Size(768, 1024));

        const side = (768 - AppLayout.formMaxWidth) / 2;
        // 64 for the header, 16, then 4 above the frame and 4 inside it.
        expect(
          _cover(tester),
          const Rect.fromLTWH((768 - 400) / 2, 88, 400, 400),
        );
        for (final type in [PlaybackTimeline, PlaybackControls]) {
          final rect = tester.getRect(find.byType(type));
          expect(rect.left, side, reason: '$type');
          expect(rect.width, AppLayout.formMaxWidth, reason: '$type');
        }
        expect(_songBottom(tester).bottom, lessThan(1024));
        expect(find.byType(SingleChildScrollView), findsOneWidget);
        // The arrow and the profile button stand at the edges of the column.
        expect(tester.getRect(find.byTooltip('Close')).left, side);
        expect(
          tester.getRect(find.byType(TopBarProfileButton)).right,
          768 - side,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a lower window keeps the play button in sight: the cover '
        'shrinks (700 x 700)', (tester) async {
      await _open(tester, const Size(700, 700));

      expect(_cover(tester).width, _cover(tester).height);
      expect(_cover(tester).width, lessThan(400));
      expect(
        tester.getRect(find.byType(PlaybackControls)).bottom,
        lessThan(700),
      );
      expect(tester.takeException(), isNull);
    });

    // The windows that are not low (480 high or more) but too low for the cover of
    // a phone: the cover shrinks below 310 and stays square, so the play button is
    // never under the foot of the window.
    for (final window in const [
      Size(700, 560),
      Size(760, 600),
      Size(640, 500),
      Size(600, 480),
    ]) {
      testWidgets(
        '${window.width.toInt()} x ${window.height.toInt()}: the cover shrinks '
        'and the play button is in the window',
        (tester) async {
          await _open(tester, window);

          final cover = _cover(tester);
          expect(cover.width, cover.height);
          expect(cover.width, lessThan(302));
          expect(
            tester.getRect(find.byType(PlaybackControls)).bottom,
            lessThanOrEqualTo(window.height),
          );
          expect(find.byType(SingleChildScrollView), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('a big tablet or a computer: the cover and the song side by side', () {
    testWidgets('1024 x 768: a frame of 480, 48, and the song 400 wide, in the '
        'middle of the window', (tester) async {
      await _open(tester, const Size(1024, 768));

      const group = 480 + 48 + 400;
      const left = (1024 - group) / 2;
      // The frame is in the middle of the height under the header (704).
      expect(
        _cover(tester),
        const Rect.fromLTWH(left + 4, 64 + (704 - 480) / 2 + 4, 472, 472),
      );
      for (final type in [PlaybackTimeline, PlaybackControls]) {
        final rect = tester.getRect(find.byType(type));
        expect(rect.left, left + 480 + 48, reason: '$type');
        expect(rect.width, 400, reason: '$type');
      }
      // The song is in the middle of the height too.
      final top = tester.getRect(find.text('Sunset Flight')).top;
      final bottom = _songBottom(tester).bottom;
      expect((top + bottom) / 2, closeTo(_cover(tester).center.dy, 0.01));
      expect(tester.getRect(find.byTooltip('Close')).left, left);
      expect(
        tester.getRect(find.byType(TopBarProfileButton)).right,
        1024 - left,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('1440 x 900: the song is 440 wide on a computer', (
      tester,
    ) async {
      await _open(tester, const Size(1440, 900));

      const group = 480 + 48 + 440;
      const left = (1440 - group) / 2;
      expect(_cover(tester).size, const Size(472, 472));
      expect(_cover(tester).left, left + 4);
      final controls = tester.getRect(find.byType(PlaybackControls));
      expect(controls.left, left + 480 + 48);
      expect(controls.width, 440);
      expect(tester.takeException(), isNull);
    });

    testWidgets('1920 x 1080 with every part: they all fit beside the cover', (
      tester,
    ) async {
      await _open(tester, const Size(1920, 1080), full: true);

      final cover = _cover(tester);
      expect(cover.size, const Size(472, 472));
      for (final type in [RoomContextBar, PlaybackControls, UpNextCard]) {
        final rect = tester.getRect(find.byType(type));
        expect(rect.left, cover.right + 4 + 48, reason: '$type');
        expect(rect.width, 440, reason: '$type');
        expect(rect.bottom, lessThan(1080), reason: '$type');
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('a phone held sideways (short): the play button stays in sight', () {
    testWidgets('844 x 390: a frame of 294 (the height under the header), the '
        'song 400 wide beside it', (tester) async {
      await _open(tester, const Size(844, 390));

      const group = 294 + AppLayout.columnGap + 400;
      const left = (844 - group) / 2;
      expect(
        _cover(tester),
        const Rect.fromLTWH(left + 4, 64 + 16 + 4, 286, 286),
      );
      final controls = tester.getRect(find.byType(PlaybackControls));
      expect(controls.left, left + 294 + AppLayout.columnGap);
      expect(controls.width, 400);
      expect(controls.bottom, lessThanOrEqualTo(390));
      expect(tester.takeException(), isNull);
    });

    testWidgets('844 x 390 with every part: the play button is in the window, '
        'the rest scrolls beside the cover', (tester) async {
      await _open(tester, const Size(844, 390), full: true);

      final cover = _cover(tester);
      expect(
        tester.getRect(find.byType(PlaybackControls)).bottom,
        lessThan(390),
      );
      await tester.drag(find.byType(PlaybackControls), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(UpNextCard)).bottom, lessThan(390));
      expect(_cover(tester), cover);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the notches stay free: the two parts are in the middle of the '
        'space between them', (tester) async {
      await _open(
        tester,
        const Size(844, 390),
        inset: const EdgeInsets.only(left: 47, right: 47, bottom: 21),
      );

      // 750 between the notches (a side room of 32), and 21 less in height: a frame
      // of 390 - 21 - 64 - 2 * 16 = 273, and the song takes the rest (389).
      const left = 47 + 32.0;
      expect(_cover(tester).left, left + 4);
      expect(_cover(tester).width, 273 - 8);
      final controls = tester.getRect(find.byType(PlaybackControls));
      expect(controls.left, left + 273 + AppLayout.columnGap);
      expect(controls.right, 844 - left);
      expect(tester.getRect(find.byTooltip('Close')).left, left);
      expect(tester.takeException(), isNull);
    });

    testWidgets('640 x 360: the song keeps 360 for the five buttons, the cover '
        'takes the rest', (tester) async {
      await _open(tester, const Size(640, 360), full: true);

      final controls = tester.getRect(find.byType(PlaybackControls));
      expect(controls.width, 360);
      expect(controls.bottom, lessThan(360));
      expect(
        _cover(tester).width,
        640 - 2 * 32 - AppLayout.columnGap - 360 - 8,
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a small phone (320 x 568) keeps the Figma column', (
    tester,
  ) async {
    await _open(tester, const Size(320, 568));

    final timeline = tester.getRect(find.byType(PlaybackTimeline));
    expect(timeline.left, 20);
    expect(timeline.width, 280);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('the real page, with a song that plays', () {
    const song = Track(
      id: '1',
      title: 'Get Lucky',
      artist: 'Daft Punk',
      previewUrl: 'https://example.com/get-lucky.mp3',
    );

    Future<void> openPlayer(WidgetTester tester, Size window) async {
      final router = await pumpApp(
        tester,
        window: window,
        audioEngine: FakeAudioEngine(),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MusicRoomApp)),
        listen: false,
      );
      container.read(playerControllerProvider.notifier).toggle(song).ignore();
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      unawaited(router.push(AppRoutes.player));
      await tester.pumpAndSettle();
    }

    testWidgets('1440 x 900: the cover and the song are side by side in the '
        'middle, and the bar stands at their edges', (tester) async {
      await openPlayer(tester, const Size(1440, 900));

      const group = 480 + 48 + 440;
      const left = (1440 - group) / 2;
      expect(find.text('Get Lucky'), findsOneWidget);
      expect(_cover(tester).size, const Size(472, 472));
      expect(_cover(tester).left, left + 4);
      final controls = tester.getRect(find.byType(PlaybackControls));
      expect(controls.left, left + 480 + 48);
      expect(controls.width, 440);
      expect(tester.getRect(find.byTooltip('Close')).left, left);
      expect(tester.takeException(), isNull);
    });

    testWidgets('844 x 390: the play button is in the window', (tester) async {
      await openPlayer(tester, const Size(844, 390));

      expect(find.text('Get Lucky'), findsOneWidget);
      expect(
        tester.getRect(find.byType(PlaybackControls)).bottom,
        lessThanOrEqualTo(390),
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets(
    'nothing playing on a computer: the sentence keeps the width of a '
    'form, and the arrow stands at its edge',
    (tester) async {
      await pumpApp(
        tester,
        location: AppRoutes.player,
        window: const Size(1440, 900),
      );

      expect(find.text('Nothing is playing'), findsOneWidget);
      final empty = tester.getRect(find.byType(EmptyState));
      expect(empty.width, AppLayout.formMaxWidth);
      expect(empty.center.dx, 720);
      expect(
        tester.getRect(find.byTooltip('Close')).left,
        (1440 - AppLayout.formMaxWidth) / 2,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
