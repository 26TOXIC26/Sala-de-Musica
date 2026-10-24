import 'package:app/app/music_room_app.dart';
import 'package:app/app/router/app_routes.dart';
import 'package:app/data/player_controller.dart';
import 'package:app/data/track.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/home/home_page.dart';
import 'package:app/features/player/now_playing_page.dart';
import 'package:app/features/playlists/playlists_page.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/features/settings/settings_page.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:app/shared/widgets/mini_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_audio_engine.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The mini player in the shell of the 4 tabs (mini phase 3.4): it is above the tab
// bar on every tab while a preview is loaded, it stays when the tab changes, and the
// pages outside of the tabs (Settings...) have no bar, so no mini player.

const _getLucky = Track(
  id: '1',
  title: 'Get Lucky',
  artist: 'Daft Punk',
  previewUrl: 'https://example.com/get-lucky.mp3',
);

class _App {
  _App(this.tester, this.engine, this.router);

  final WidgetTester tester;
  final FakeAudioEngine engine;
  final GoRouter router;

  ProviderContainer get container => ProviderScope.containerOf(
    tester.element(find.byType(MusicRoomApp)),
    listen: false,
  );

  /// Starts a preview, as the track search does, and waits until the card is in.
  Future<void> startSong() async {
    container
        .read(playerControllerProvider.notifier)
        .toggle(_getLucky)
        .ignore();
    await settle();
  }

  Future<void> settle() async {
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> openTab(String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder get card => find.byType(MiniPlayer);

  double get barHeight => tester.getSize(find.byType(AppBottomBar)).height;

  /// The room that the page of the open tab keeps free at its bottom.
  double bottomRoom(Type page) =>
      MediaQuery.paddingOf(tester.element(find.byType(page))).bottom;
}

Future<_App> _open(
  WidgetTester tester, {
  String location = AppRoutes.home,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final engine = FakeAudioEngine();
  final router = await pumpApp(tester, location: location, audioEngine: engine);
  return _App(tester, engine, router);
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('no song: the bar has the tabs only (68 high)', (tester) async {
    final app = await _open(tester);

    expect(app.card, findsNothing);
    expect(app.barHeight, 68);
    expect(app.bottomRoom(HomePage), 68);
  });

  testWidgets('a song is loaded: the card is above the tabs, inside the bar', (
    tester,
  ) async {
    final app = await _open(tester);
    expect(app.engine.loads, isEmpty);
    await app.startSong();

    expect(app.engine.loads, ['https://example.com/get-lucky.mp3']);
    expect(app.card, findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBottomBar),
        matching: find.byType(MiniPlayer),
      ),
      findsOneWidget,
    );
    expect(find.text('Get Lucky'), findsOneWidget);
    expect(find.text('Daft Punk'), findsOneWidget);
    // 4, the card of 64, 4, the tabs of 64.
    expect(app.barHeight, 136);
    final bar = tester.getRect(find.byType(AppBottomBar));
    final card = tester.getRect(app.card);
    expect(card.top, bar.top + 4);
    expect(card.bottom + 4, bar.bottom - 64);
    // The card is 350 wide, 20 from the edges.
    expect(card.left, 20);
    expect(card.width, 350);
  });

  testWidgets('the page under the bar gets the room of the card too', (
    tester,
  ) async {
    final app = await _open(tester);
    expect(app.bottomRoom(HomePage), 68);

    await app.startSong();

    expect(app.bottomRoom(HomePage), 136);
  });

  testWidgets('the card stays on every tab, with the same song, and the line '
      'moves', (tester) async {
    final app = await _open(tester);
    await app.startSong();

    final tabs = <(String, Type)>[
      ('Events', EventsPage),
      ('Playlists', PlaylistsPage),
      ('Profile', ProfilePage),
      ('Home', HomePage),
    ];
    var seconds = 0;
    for (final (label, page) in tabs) {
      await app.openTab(label);
      expect(find.byType(page), findsOneWidget, reason: label);
      expect(app.card, findsOneWidget, reason: label);
      expect(find.text('Get Lucky'), findsOneWidget, reason: label);
      expect(app.barHeight, 136, reason: label);

      // The preview goes on while the user looks at the tab.
      seconds += 6;
      app.engine.emitPosition(Duration(seconds: seconds));
      await app.settle();
      final line = find.descendant(
        of: find.byType(FractionallySizedBox),
        matching: find.byType(ColoredBox),
      );
      expect(
        tester.getSize(line).width,
        closeTo(214 * seconds / 30, 0.01),
        reason: label,
      );
    }
    // One player, one load: the tabs did not start the song again.
    expect(app.engine.loads, hasLength(1));
  });

  testWidgets('the button of the card pauses the preview, on any tab', (
    tester,
  ) async {
    final app = await _open(tester);
    await app.startSong();
    await app.openTab('Playlists');

    // The card is an InkWell too (it opens Now Playing); the round button is the last.
    await tester.tap(
      find
          .descendant(
            of: find.byType(MiniPlayer),
            matching: find.byType(InkWell),
          )
          .last,
    );
    await app.settle();

    expect(app.engine.pauses, 1);
    expect(
      app.container.read(playerControllerProvider).status,
      PlayStatus.paused,
    );
    // The card stays (the song is still loaded).
    expect(app.card, findsOneWidget);
  });

  testWidgets(
    'a page outside of the tabs has no bar, so no card; the song goes '
    'on, and the card is back with the tabs',
    (tester) async {
      final app = await _open(tester);
      await app.startSong();

      app.router.go(AppRoutes.settings);
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.byType(AppBottomBar), findsNothing);
      expect(app.card, findsNothing);
      expect(
        app.container.read(playerControllerProvider).status,
        PlayStatus.playing,
      );
      expect(app.engine.isPlaying, isTrue);

      app.router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(app.card, findsOneWidget);
      expect(find.text('Get Lucky'), findsOneWidget);
    },
  );

  testWidgets('a tap on a tab still changes the tab while the card is there', (
    tester,
  ) async {
    final app = await _open(tester);
    await app.startSong();

    await app.openTab('Events');

    expect(find.byType(EventsPage), findsOneWidget);
    expect(
      app.router.routeInformationProvider.value.uri.path,
      AppRoutes.events,
    );
  });

  group('a tap on the card opens Now Playing (3.6)', () {
    testWidgets(
      'on any tab: the page of the same song; the arrow comes back to '
      'that tab with the card',
      (tester) async {
        final app = await _open(tester);
        await app.startSong();

        for (final (label, page) in [
          ('Home', HomePage),
          ('Events', EventsPage),
          ('Playlists', PlaylistsPage),
        ]) {
          await app.openTab(label);
          await tester.tap(app.card);
          await tester.pumpAndSettle();

          expect(find.byType(NowPlayingPage), findsOneWidget, reason: label);
          expect(find.text('Get Lucky'), findsOneWidget, reason: label);
          expect(find.byType(AppBottomBar), findsNothing, reason: label);

          await tester.tap(find.byTooltip('Close'));
          await tester.pumpAndSettle();

          expect(find.byType(NowPlayingPage), findsNothing, reason: label);
          expect(find.byType(page), findsOneWidget, reason: label);
          expect(app.card, findsOneWidget, reason: label);
        }
        // The song was never started again.
        expect(app.engine.loads, hasLength(1));
      },
    );

    testWidgets('the page has the same time as the card', (tester) async {
      final app = await _open(tester);
      await app.startSong();
      app.engine.emitPosition(const Duration(seconds: 12));
      await app.settle();

      await tester.tap(app.card);
      await tester.pumpAndSettle();

      expect(find.text('0:12'), findsOneWidget);
    });

    testWidgets('the round button of the card does not open the page', (
      tester,
    ) async {
      final app = await _open(tester);
      await app.startSong();

      await tester.tap(
        find
            .descendant(
              of: find.byType(MiniPlayer),
              matching: find.byType(InkWell),
            )
            .last,
      );
      await app.settle();

      expect(find.byType(NowPlayingPage), findsNothing);
      expect(app.engine.pauses, 1);
    });
  });
}
