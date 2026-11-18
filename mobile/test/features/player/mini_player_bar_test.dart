import 'dart:async';

import 'package:app/app/theme/app_theme.dart';
import 'package:app/data/login_status.dart';
import 'package:app/data/player_controller.dart';
import 'package:app/data/track.dart';
import 'package:app/features/player/mini_player_bar.dart';
import 'package:app/shared/widgets/mini_player.dart';
import 'package:app/shared/widgets/track_artwork.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_audio_engine.dart';
import '../../helpers/load_fonts.dart';

import 'package:app/shared/widgets/live_badge.dart';

// The mini player bar (mini phase 3.4): it reads the one player of the app, so it shows
// the song that plays, and its button plays and pauses that same player.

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
const _noPreview = Track(id: '3', title: 'Digital Love', artist: 'Daft Punk');

/// The login status of the tests: a test changes it to log out.
class _Status extends Notifier<LoginStatus> {
  @override
  LoginStatus build() => LoginStatus.signedIn;

  void set(LoginStatus status) => state = status;
}

final _statusProvider = NotifierProvider<_Status, LoginStatus>(_Status.new);

class _Bar {
  _Bar(this.tester, this.container, this.engine);

  final WidgetTester tester;
  final ProviderContainer container;
  final FakeAudioEngine engine;

  PlayerController get player =>
      container.read(playerControllerProvider.notifier);

  /// Lets the events of the engine arrive and the bar draw them (the animation of the
  /// bar ends too).
  Future<void> settle() async {
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Starts a song, as the track search does, and waits until it plays.
  Future<void> play(Track track) async {
    player.toggle(track).ignore();
    await settle();
  }

  Finder get miniPlayer => find.byType(MiniPlayer);
  // The card is an InkWell too (it opens Now Playing); the round button is the last.
  Finder get button => find.byType(InkWell).last;

  Finder icon(String file) => find.byWidgetPredicate(
    (widget) =>
        widget is SvgPicture && widget.bytesLoader.toString().contains(file),
  );

  /// The width of the cyan part of the line.
  double get played => tester
      .getSize(
        find.descendant(
          of: find.byType(FractionallySizedBox),
          matching: find.byType(ColoredBox),
        ),
      )
      .width;
}

/// Puts the bar at the bottom of a page, in a column of 350, like the shell does.
Future<_Bar> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final engine = FakeAudioEngine();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        audioEngineProvider.overrideWithValue(engine),
        loginStatusProvider.overrideWith((ref) => ref.watch(_statusProvider)),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: MiniPlayerBar(),
            ),
          ),
        ),
      ),
    ),
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(MiniPlayerBar)),
    listen: false,
  );
  return _Bar(tester, container, engine);
}

void main() {
  setUpAll(loadAppFonts);

  group('when it shows', () {
    testWidgets('no song: nothing, and no height', (tester) async {
      final bar = await _open(tester);

      expect(bar.miniPlayer, findsNothing);
      expect(tester.getSize(find.byType(MiniPlayerBar)).height, 0);
    });

    testWidgets(
      'a song is loaded: the card with the song, 64 high and 4 of room '
      'under it',
      (tester) async {
        final bar = await _open(tester);
        await bar.play(_getLucky);

        expect(bar.miniPlayer, findsOneWidget);
        expect(find.text('Get Lucky'), findsOneWidget);
        expect(find.text('Daft Punk'), findsOneWidget);
        expect(
          tester.widget<TrackArtwork>(find.byType(TrackArtwork)).url,
          'https://example.com/get-lucky.jpg',
        );
        expect(tester.getSize(find.byType(MiniPlayerBar)), const Size(350, 68));
        expect(tester.getSize(bar.miniPlayer), const Size(350, 64));
        // The 4 pixels are under the card.
        expect(
          tester.getRect(find.byType(MiniPlayerBar)).bottom -
              tester.getRect(bar.miniPlayer).bottom,
          4,
        );
      },
    );

    testWidgets('it grows in (about 200 ms), it does not jump', (tester) async {
      final bar = await _open(tester);

      bar.player.toggle(_getLucky).ignore();
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final middle = tester.getSize(find.byType(MiniPlayerBar)).height;
      expect(middle, greaterThan(0));
      expect(middle, lessThan(68));
      // It grows from its bottom edge: the card keeps its 4 pixels of room under it.
      expect(
        tester.getRect(bar.miniPlayer).bottom,
        closeTo(tester.getRect(find.byType(MiniPlayerBar)).bottom - 4, 0.01),
      );

      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.getSize(find.byType(MiniPlayerBar)).height, 68);
    });

    testWidgets('a song with no preview: a sentence in the player, no card', (
      tester,
    ) async {
      final bar = await _open(tester);
      await bar.play(_noPreview);

      expect(bar.container.read(playerControllerProvider).problem, isNotNull);
      expect(bar.miniPlayer, findsNothing);
    });

    testWidgets('a preview that cannot be loaded: no card', (tester) async {
      final bar = await _open(tester);
      bar.engine.loadError = Exception('404');
      await bar.play(_getLucky);

      expect(bar.miniPlayer, findsNothing);
    });

    testWidgets('the user logs out: the song is forgotten and the card goes', (
      tester,
    ) async {
      final bar = await _open(tester);
      await bar.play(_getLucky);
      expect(bar.miniPlayer, findsOneWidget);

      bar.container.read(_statusProvider.notifier).set(LoginStatus.signedOut);
      await bar.settle();

      expect(bar.miniPlayer, findsNothing);
      expect(tester.getSize(find.byType(MiniPlayerBar)).height, 0);
    });
  });

  group('what it shows follows the player', () {
    testWidgets(
      'while the preview is fetched: the spinner, then the pause icon '
      'when it plays',
      (tester) async {
        final bar = await _open(tester);
        bar.engine.loadGate = Completer<void>();
        bar.player.toggle(_getLucky).ignore();
        await tester.pump();
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(bar.icon('play_14.svg'), findsNothing);
        expect(bar.icon('pause_14.svg'), findsNothing);

        bar.engine.loadGate!.complete();
        await bar.settle();

        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(bar.icon('pause_14.svg'), findsOneWidget);
      },
    );

    testWidgets('the line moves with the position (a share of 30 seconds)', (
      tester,
    ) async {
      final bar = await _open(tester);
      await bar.play(_getLucky);
      expect(bar.played, 0);

      bar.engine.emitPosition(const Duration(seconds: 15));
      await bar.settle();
      // The line is 214 wide.
      expect(bar.played, closeTo(107, 0.01));

      bar.engine.emitPosition(const Duration(seconds: 24));
      await bar.settle();
      expect(bar.played, closeTo(171.2, 0.01));
    });

    testWidgets('a duration that the engine tells is used (a short preview)', (
      tester,
    ) async {
      final bar = await _open(tester);
      await bar.play(_getLucky);

      bar.engine.emitDuration(const Duration(seconds: 20));
      bar.engine.emitPosition(const Duration(seconds: 10));
      await bar.settle();

      expect(bar.played, closeTo(107, 0.01));
    });

    testWidgets('another song replaces the texts and starts the line again', (
      tester,
    ) async {
      final bar = await _open(tester);
      await bar.play(_getLucky);
      bar.engine.emitPosition(const Duration(seconds: 15));
      await bar.settle();
      expect(bar.played, greaterThan(0));

      await bar.play(_oneMoreTime);

      expect(find.text('Get Lucky'), findsNothing);
      expect(find.text('One More Time'), findsOneWidget);
      expect(find.text('Daft Punk & Friends'), findsOneWidget);
      expect(bar.played, 0);
      expect(bar.engine.loads.last, 'https://example.com/one-more-time.mp3');
    });
  });

  group('the round button plays and pauses the same player', () {
    testWidgets('a tap while it plays pauses it: the triangle shows, the song '
        'stays', (tester) async {
      final bar = await _open(tester);
      await bar.play(_getLucky);
      expect(bar.icon('pause_14.svg'), findsOneWidget);

      await tester.tap(bar.button);
      await bar.settle();

      expect(bar.engine.pauses, 1);
      expect(
        bar.container.read(playerControllerProvider).status,
        PlayStatus.paused,
      );
      expect(bar.icon('play_14.svg'), findsOneWidget);
      expect(find.text('Get Lucky'), findsOneWidget);
    });

    testWidgets('a tap while it waits plays it again, from where it was', (
      tester,
    ) async {
      final bar = await _open(tester);
      await bar.play(_getLucky);
      bar.engine.emitPosition(const Duration(seconds: 6));
      await tester.tap(bar.button);
      await bar.settle();
      expect(bar.engine.plays, 1);

      await tester.tap(bar.button);
      await bar.settle();

      expect(bar.engine.plays, 2);
      expect(bar.engine.seeks, isEmpty);
      expect(bar.icon('pause_14.svg'), findsOneWidget);
      expect(bar.played, closeTo(42.8, 0.01));
    });

    testWidgets(
      'the preview ends: the line is empty, the card stays, and a tap '
      'plays it from the start',
      (tester) async {
        final bar = await _open(tester);
        await bar.play(_getLucky);
        bar.engine.emitPosition(const Duration(seconds: 30));
        bar.engine.finish();
        await bar.settle();

        expect(bar.miniPlayer, findsOneWidget);
        expect(bar.icon('play_14.svg'), findsOneWidget);
        expect(bar.played, 0);

        await tester.tap(bar.button);
        await bar.settle();

        expect(bar.engine.seeks, [Duration.zero]);
        expect(bar.engine.plays, 2);
        expect(bar.icon('pause_14.svg'), findsOneWidget);
      },
    );

    testWidgets('a tap while it is fetched cancels it: the card goes', (
      tester,
    ) async {
      final bar = await _open(tester);
      bar.engine.loadGate = Completer<void>();
      bar.player.toggle(_getLucky).ignore();
      await tester.pump();
      await tester.pump();
      // The card has grown in (the preview is still being fetched).
      await tester.pump(const Duration(milliseconds: 300));
      expect(bar.miniPlayer, findsOneWidget);

      await tester.tap(bar.button);
      await bar.settle();

      expect(bar.engine.stops, greaterThan(0));
      expect(bar.miniPlayer, findsNothing);
    });
  });

  group('the song of a live room (2026-11-18)', () {
    testWidgets(
      'the card has the badge LIVE instead of the button, and a tap on the card still opens Now Playing',
      (tester) async {
        final bar = await _open(tester);
        bar.player.playSynced(_getLucky, from: () => Duration.zero).ignore();
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(bar.miniPlayer, findsOneWidget);
        expect(
          find.descendant(of: bar.miniPlayer, matching: find.byType(LiveBadge)),
          findsOneWidget,
        );
        expect(bar.icon('pause_14.svg'), findsNothing);
        expect(bar.icon('play_14.svg'), findsNothing);
      },
    );

    testWidgets(
      'when the room lets the player go the card goes, and a new song has its button again',
      (tester) async {
        final bar = await _open(tester);
        bar.player.playSynced(_getLucky, from: () => Duration.zero).ignore();
        await bar.settle();

        await bar.player.releaseRoom();
        await bar.settle();
        expect(bar.miniPlayer, findsNothing);

        bar.player.toggle(_getLucky).ignore();
        await bar.settle();

        expect(find.byType(LiveBadge), findsNothing);
        expect(bar.icon('pause_14.svg'), findsOneWidget);
      },
    );
  });
}
