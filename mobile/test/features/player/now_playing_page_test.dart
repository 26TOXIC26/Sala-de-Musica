import 'dart:async';

import 'package:app/app/music_room_app.dart';
import 'package:app/app/router/app_routes.dart';
import 'package:app/core/share/share_text.dart';
import 'package:app/data/player_controller.dart';
import 'package:app/data/track.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/home/home_page.dart';
import 'package:app/features/player/now_playing_page.dart';
import 'package:app/features/player/now_playing_view.dart';
import 'package:app/features/player/playback_controls.dart';
import 'package:app/features/player/playback_timeline.dart';
import 'package:app/features/player/room_context_bar.dart';
import 'package:app/features/player/up_next_card.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/mini_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_audio_engine.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The live Now Playing page (mini phase 3.6): it shows the song of the one player of the
// app and its buttons are the player's buttons. The page opens from the mini player.

const _getLucky = Track(
  id: '1',
  title: 'Get Lucky',
  artist: 'Daft Punk',
  artworkUrl: 'https://example.com/get-lucky.jpg',
  previewUrl: 'https://example.com/get-lucky.mp3',
);
const _oneMoreTime = Track(
  id: '2',
  title: 'One More Time',
  artist: 'Daft Punk & Friends',
  previewUrl: 'https://example.com/one-more-time.mp3',
);

class _App {
  _App(this.tester, this.engine, this.router, this.shared);

  final WidgetTester tester;
  final FakeAudioEngine engine;
  final GoRouter router;

  /// The texts that the page gave to the share sheet.
  final List<String> shared;

  ProviderContainer get container => ProviderScope.containerOf(
    tester.element(find.byType(MusicRoomApp)),
    listen: false,
  );

  PlayerController get player =>
      container.read(playerControllerProvider.notifier);

  String get address => router.routeInformationProvider.value.uri.path;

  Future<void> settle() async {
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> play(Track track) async {
    player.toggle(track).ignore();
    await settle();
  }

  Future<void> openPlayer() async {
    unawaited(router.push(AppRoutes.player));
    await tester.pumpAndSettle();
  }

  Finder get timeline => find.byType(PlaybackTimeline);

  /// A point on the progress line, [dx] pixels from its left edge.
  Offset onLine(double dx) {
    final rect = tester.getRect(timeline);
    return Offset(rect.left + dx, rect.top + 12);
  }

  Finder icon(String file) => find.byWidgetPredicate(
    (widget) =>
        widget is SvgPicture && widget.bytesLoader.toString().contains(file),
  );

  Finder get bigButton => find
      .descendant(
        of: find.byType(PlaybackControls),
        matching: find.byType(InkWell),
      )
      .first;
}

Future<_App> _open(
  WidgetTester tester, {
  String location = AppRoutes.home,
  Future<void> Function(String text)? share,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final engine = FakeAudioEngine();
  final shared = <String>[];
  final router = await pumpApp(
    tester,
    location: location,
    audioEngine: engine,
    overrides: [
      shareTextProvider.overrideWithValue(
        share ?? (text) async => shared.add(text),
      ),
    ],
  );
  return _App(tester, engine, router, shared);
}

void main() {
  setUpAll(loadAppFonts);

  group('how the page comes', () {
    testWidgets(
      'it comes up from the bottom (not from the side) and stops at the '
      'top',
      (tester) async {
        final app = await _open(tester);
        await app.play(_getLucky);

        unawaited(app.router.push(AppRoutes.player));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        final middle = tester.getRect(find.byType(NowPlayingPage));
        expect(middle.top, greaterThan(100));
        expect(middle.top, lessThan(844));
        expect(middle.left, 0);

        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byType(NowPlayingPage)),
          const Rect.fromLTWH(0, 0, 390, 844),
        );
      },
    );

    testWidgets('it goes down when it closes', (tester) async {
      final app = await _open(tester);
      await app.play(_getLucky);
      await app.openPlayer();

      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));

      final middle = tester.getRect(find.byType(NowPlayingPage));
      expect(middle.top, greaterThan(50));
      expect(middle.left, 0);
      await tester.pumpAndSettle();
      expect(find.byType(NowPlayingPage), findsNothing);
    });
  });

  group('the page shows the song of the player', () {
    testWidgets(
      'the title, the artist, the cover, the times and the big button',
      (tester) async {
        final app = await _open(tester);
        await app.play(_getLucky);
        await app.openPlayer();

        expect(find.byType(NowPlayingPage), findsOneWidget);
        expect(find.text('Get Lucky'), findsOneWidget);
        expect(find.text('Daft Punk'), findsOneWidget);
        expect(find.text('Now Playing'), findsOneWidget);
        expect(find.text('0:00'), findsOneWidget);
        expect(find.text('0:30'), findsOneWidget);
        expect(app.icon('pause_20.svg'), findsOneWidget);
        expect(
          tester.widget<NowPlayingView>(find.byType(NowPlayingView)).artworkUrl,
          'https://example.com/get-lucky.jpg',
        );
      },
    );

    testWidgets('it covers the tabs: no bottom bar and no mini player', (
      tester,
    ) async {
      final app = await _open(tester);
      await app.play(_getLucky);
      expect(find.byType(MiniPlayer), findsOneWidget);

      await app.openPlayer();

      // (A page opened with a push does not change the address of the router.)
      expect(find.byType(NowPlayingPage), findsOneWidget);
      expect(find.byType(AppBottomBar), findsNothing);
      expect(find.byType(MiniPlayer), findsNothing);
    });

    testWidgets(
      'only what a single preview has: no room, no queue, no heart, no '
      'shuffle, no Save, no Suggest; but Share and the profile button',
      (tester) async {
        final handle = tester.ensureSemantics();
        final app = await _open(tester);
        await app.play(_getLucky);
        await app.openPlayer();

        expect(find.byType(RoomContextBar), findsNothing);
        expect(find.byType(UpNextCard), findsNothing);
        for (final label in [
          'Vote for this song',
          'Shuffle',
          'Previous song',
          'Next song',
          'Repeat',
          'Save to Crate',
          'Suggest a Track for Room',
        ]) {
          expect(find.bySemanticsLabel(label), findsNothing, reason: label);
        }
        expect(find.bySemanticsLabel('Share Session'), findsOneWidget);
        expect(find.byType(TopBarProfileButton), findsOneWidget);
        handle.dispose();
      },
    );

    testWidgets(
      'a playlist has Previous and Next; once a room plays a song they are '
      'gone, and only the play / pause button is left',
      (tester) async {
        final handle = tester.ensureSemantics();
        final app = await _open(tester);
        app.player.playQueue([_getLucky, _oneMoreTime]).ignore();
        await app.settle();
        await app.openPlayer();

        expect(find.bySemanticsLabel('Previous song'), findsOneWidget);
        expect(find.bySemanticsLabel('Next song'), findsOneWidget);
        expect(find.byType(UpNextCard), findsOneWidget);

        // The live room starts its top song (the votes decide the order).
        app.player.ensurePlaying(_oneMoreTime).ignore();
        await app.settle();

        expect(find.text('One More Time'), findsWidgets);
        expect(find.bySemanticsLabel('Previous song'), findsNothing);
        expect(find.bySemanticsLabel('Next song'), findsNothing);
        expect(find.byType(UpNextCard), findsNothing);
        expect(find.bySemanticsLabel('Pause preview'), findsOneWidget);
        handle.dispose();
      },
    );

    testWidgets('the time follows the player', (tester) async {
      final app = await _open(tester);
      await app.play(_getLucky);
      await app.openPlayer();

      app.engine.emitPosition(const Duration(seconds: 12));
      await app.settle();

      expect(find.text('0:12'), findsOneWidget);
      final played = tester.getSize(
        find.descendant(
          of: find.byType(FractionallySizedBox),
          matching: find.byType(ColoredBox),
        ),
      );
      expect(played.width, closeTo(350 * 12 / 30, 0.01));
    });

    testWidgets('a length that the engine tells is used', (tester) async {
      final app = await _open(tester);
      await app.play(_getLucky);
      await app.openPlayer();

      app.engine.emitDuration(const Duration(seconds: 20));
      await app.settle();

      expect(find.text('0:20'), findsOneWidget);
    });

    testWidgets('another song started elsewhere replaces the texts', (
      tester,
    ) async {
      final app = await _open(tester);
      await app.play(_getLucky);
      await app.openPlayer();

      await app.play(_oneMoreTime);

      expect(find.text('Get Lucky'), findsNothing);
      expect(find.text('One More Time'), findsOneWidget);
      expect(find.text('Daft Punk & Friends'), findsOneWidget);
    });

    testWidgets('a preview that is being fetched shows the spinner', (
      tester,
    ) async {
      final app = await _open(tester);
      app.engine.loadGate = Completer<void>();
      app.player.toggle(_getLucky).ignore();
      await tester.pump();
      await tester.pump();
      await app.openPlayerWithoutSettle();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(app.icon('pause_20.svg'), findsNothing);
      expect(app.icon('play_20.svg'), findsNothing);
    });
  });

  group('the big button is the button of the player', () {
    testWidgets('a tap pauses; a tap again plays', (tester) async {
      final app = await _open(tester);
      await app.play(_getLucky);
      await app.openPlayer();

      await tester.tap(app.bigButton);
      await app.settle();
      expect(app.engine.pauses, 1);
      expect(app.icon('play_20.svg'), findsOneWidget);

      await tester.tap(app.bigButton);
      await app.settle();
      expect(app.engine.plays, 2);
      expect(app.icon('pause_20.svg'), findsOneWidget);
    });

    testWidgets('the preview ends: 0:00 and the triangle; a tap plays it again '
        'from the start', (tester) async {
      final app = await _open(tester);
      await app.play(_getLucky);
      await app.openPlayer();
      app.engine.emitPosition(const Duration(seconds: 30));
      app.engine.finish();
      await app.settle();

      expect(find.text('0:00'), findsOneWidget);
      expect(app.icon('play_20.svg'), findsOneWidget);

      await tester.tap(app.bigButton);
      await app.settle();

      expect(app.engine.seeks, [Duration.zero]);
      expect(app.icon('pause_20.svg'), findsOneWidget);
    });

    testWidgets('a pause made elsewhere shows here', (tester) async {
      final app = await _open(tester);
      await app.play(_getLucky);
      await app.openPlayer();

      await app.player.pause();
      await app.settle();

      expect(app.icon('play_20.svg'), findsOneWidget);
    });
  });

  group('the progress line moves the preview', () {
    testWidgets(
      'a tap on the middle seeks to the middle, and the line shows it '
      'at once',
      (tester) async {
        final app = await _open(tester);
        await app.play(_getLucky);
        await app.openPlayer();

        await tester.tapAt(app.onLine(175));
        await app.settle();

        expect(app.engine.seeks, [const Duration(seconds: 15)]);
        expect(find.text('0:15'), findsOneWidget);
      },
    );

    testWidgets('a drag seeks once, where the finger is lifted', (
      tester,
    ) async {
      final app = await _open(tester);
      await app.play(_getLucky);
      await app.openPlayer();

      final finger = await tester.startGesture(app.onLine(35));
      await finger.moveTo(app.onLine(280));
      await tester.pump();
      expect(app.engine.seeks, isEmpty);
      await finger.up();
      await app.settle();

      expect(app.engine.seeks, [const Duration(seconds: 24)]);
      expect(find.text('0:24'), findsOneWidget);
    });

    testWidgets('it works while the song waits: it stays paused', (
      tester,
    ) async {
      final app = await _open(tester);
      await app.play(_getLucky);
      await app.player.pause();
      await app.openPlayer();

      await tester.tapAt(app.onLine(70));
      await app.settle();

      expect(app.engine.seeks, [const Duration(seconds: 6)]);
      expect(find.text('0:06'), findsOneWidget);
      expect(app.engine.plays, 1);
      expect(app.icon('play_20.svg'), findsOneWidget);
    });

    testWidgets('after the end a seek is a new start', (tester) async {
      final app = await _open(tester);
      await app.play(_getLucky);
      await app.openPlayer();
      app.engine.finish();
      await app.settle();

      await tester.tapAt(app.onLine(105));
      await app.settle();
      await tester.tap(app.bigButton);
      await app.settle();

      // The tap on play does not go back to 0.
      expect(app.engine.seeks, [const Duration(seconds: 9)]);
      expect(app.engine.plays, 2);
    });
  });

  group('Share Session', () {
    testWidgets('it opens the share sheet with a text about the song', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final app = await _open(tester);
      await app.play(_getLucky);
      await app.openPlayer();

      await tester.tap(find.bySemanticsLabel('Share Session'));
      await tester.pump();

      expect(app.shared, [
        'Listening to “Get Lucky” by Daft Punk on Music Room.',
      ]);
      handle.dispose();
    });

    testWidgets('it shares the song that plays now, not the one of the start', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final app = await _open(tester);
      await app.play(_getLucky);
      await app.openPlayer();
      await app.play(_oneMoreTime);

      await tester.tap(find.bySemanticsLabel('Share Session'));
      await tester.pump();

      expect(app.shared.single, contains('One More Time'));
      expect(app.shared.single, contains('Daft Punk & Friends'));
      handle.dispose();
    });

    testWidgets('a share sheet that cannot open: a snack bar with a sentence, '
        'and the page stays', (tester) async {
      final handle = tester.ensureSemantics();
      final app = await _open(
        tester,
        share: (text) async => throw Exception('no share sheet'),
      );
      await app.play(_getLucky);
      await app.openPlayer();

      await tester.tap(find.bySemanticsLabel('Share Session'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('The share sheet could not be opened.'), findsOneWidget);
      expect(find.byType(NowPlayingPage), findsOneWidget);
      handle.dispose();
    });
  });

  group('the header', () {
    testWidgets('the arrow goes back to the tab that opened the page, and the '
        'mini player is there again', (tester) async {
      final app = await _open(tester);
      await app.play(_getLucky);
      await app.openPlayer();

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.byType(NowPlayingPage), findsNothing);
      expect(find.byType(HomePage), findsOneWidget);
      expect(app.address, AppRoutes.home);
      expect(find.byType(MiniPlayer), findsOneWidget);
      // The song goes on.
      expect(app.engine.isPlaying, isTrue);
    });

    testWidgets('opened from another tab the arrow comes back to that tab', (
      tester,
    ) async {
      final app = await _open(tester);
      await app.play(_getLucky);
      app.router.go(AppRoutes.events);
      await tester.pumpAndSettle();
      await app.openPlayer();

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.byType(EventsPage), findsOneWidget);
      expect(find.byType(HomePage), findsNothing);
    });

    testWidgets('the profile button opens the Profile tab', (tester) async {
      final app = await _open(tester);
      await app.play(_getLucky);
      await app.openPlayer();

      await tester.tap(find.byType(TopBarProfileButton));
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(app.address, AppRoutes.profile);
    });
  });

  group('no song', () {
    testWidgets('opened by its address: a sentence, and the arrow goes Home', (
      tester,
    ) async {
      final app = await _open(tester, location: AppRoutes.player);

      expect(find.byType(NowPlayingPage), findsOneWidget);
      expect(find.text('Nothing is playing'), findsOneWidget);
      expect(
        find.text('Start a preview from the track search.'),
        findsOneWidget,
      );
      expect(find.byType(NowPlayingView), findsNothing);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.byType(HomePage), findsOneWidget);
      expect(app.address, AppRoutes.home);
    });

    testWidgets('the song is stopped while the page is open: the sentence '
        'comes', (tester) async {
      final app = await _open(tester);
      await app.play(_getLucky);
      await app.openPlayer();

      await app.player.stop();
      await app.settle();

      expect(find.text('Nothing is playing'), findsOneWidget);
      expect(find.byType(NowPlayingView), findsNothing);
    });

    testWidgets('a preview that could not be played tells why', (tester) async {
      final app = await _open(tester, location: AppRoutes.player);
      app.engine.loadError = Exception('404');

      await app.play(_getLucky);

      expect(
        find.text('This preview cannot be played right now.'),
        findsOneWidget,
      );
      expect(find.text('Start a preview from the track search.'), findsNothing);
    });
  });
}

extension on _App {
  /// Opens the page without waiting for the animations to end (a spinner never
  /// ends).
  Future<void> openPlayerWithoutSettle() async {
    unawaited(router.push(AppRoutes.player));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
}
