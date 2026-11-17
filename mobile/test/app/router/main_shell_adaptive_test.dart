import 'package:app/app/music_room_app.dart';
import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/data/player_controller.dart';
import 'package:app/data/track.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/home/home_page.dart';
import 'package:app/features/player/mini_player_dock.dart';
import 'package:app/features/playlists/playlists_page.dart';
import 'package:app/features/settings/settings_page.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:app/shared/widgets/app_header.dart';
import 'package:app/shared/widgets/app_side_navigation.dart';
import 'package:app/shared/widgets/mini_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_audio_engine.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The frame of the 4 tabs on every size of window (bonus VI.1): the bottom bar on a
// phone, a rail on a tablet, the wide side bar on a computer; the mini player floats
// at the bottom of a wide page; the open tab stays when the window changes its size.

const _getLucky = Track(
  id: '1',
  title: 'Get Lucky',
  artist: 'Daft Punk',
  previewUrl: 'https://example.com/get-lucky.mp3',
);

void _window(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
}

Future<GoRouter> _open(
  WidgetTester tester,
  Size size, {
  String location = AppRoutes.home,
  FakeAudioEngine? engine,
}) async {
  _window(tester, size);
  addTearDown(tester.view.reset);
  return pumpApp(tester, location: location, audioEngine: engine);
}

ProviderContainer _container(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(MusicRoomApp)),
  listen: false,
);

Finder get _side => find.byType(AppSideNavigation);

/// The tab named [label] in the side bar.
Finder _sideTab(String label) =>
    find.descendant(of: _side, matching: find.text(label));

String _address(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.path;

void main() {
  setUpAll(loadAppFonts);

  group('the bars at each size', () {
    testWidgets('a phone (390): the bottom bar of Figma, no side bar', (
      tester,
    ) async {
      await _open(tester, const Size(390, 844));

      expect(find.byType(AppBottomBar), findsOneWidget);
      expect(_side, findsNothing);
      expect(tester.getRect(find.byType(HomePage)).width, 390);
    });

    testWidgets('599 is still a phone', (tester) async {
      await _open(tester, const Size(599, 844));

      expect(find.byType(AppBottomBar), findsOneWidget);
      expect(_side, findsNothing);
    });

    testWidgets('a tablet (700): a rail of 88 on the left, the page beside it, '
        'no bottom bar', (tester) async {
      await _open(tester, const Size(700, 900));

      expect(find.byType(AppBottomBar), findsNothing);
      expect(
        tester.getRect(_side),
        const Rect.fromLTWH(0, 0, AppLayout.railWidth, 900),
      );
      expect(
        tester.widget<AppSideNavigation>(_side).extended,
        isFalse,
        reason: 'a rail: no name of the app',
      );
      expect(
        find.descendant(of: _side, matching: find.text('Sala de Musica')),
        findsNothing,
      );
      expect(
        tester.getRect(find.byType(HomePage)),
        const Rect.fromLTWH(AppLayout.railWidth, 0, 700 - 88, 900),
      );
      // The 4 tabs with their names.
      for (final label in ['Home', 'Events', 'Playlists', 'Profile']) {
        expect(_sideTab(label), findsOneWidget, reason: label);
      }
    });

    testWidgets('a big tablet or a small computer window (1024): still the '
        'rail, so the pages keep most of the width', (tester) async {
      await _open(tester, const Size(1024, 768));

      expect(find.byType(AppBottomBar), findsNothing);
      expect(tester.widget<AppSideNavigation>(_side).extended, isFalse);
      expect(
        tester.getRect(find.byType(HomePage)),
        const Rect.fromLTWH(88, 0, 1024 - 88, 768),
      );
    });

    for (final size in const [Size(1440, 900), Size(1920, 1080)]) {
      testWidgets('a computer (${size.width.toInt()}): the wide side bar of '
          '248 with the name of the app', (tester) async {
        await _open(tester, size);

        expect(find.byType(AppBottomBar), findsNothing);
        expect(tester.widget<AppSideNavigation>(_side).extended, isTrue);
        expect(tester.getSize(_side).width, AppLayout.sideBarWidth);
        expect(
          find.descendant(of: _side, matching: find.text('Sala de Musica')),
          findsOneWidget,
        );
        expect(
          tester.getRect(find.byType(HomePage)),
          Rect.fromLTWH(248, 0, size.width - 248, size.height),
        );
      });
    }

    testWidgets('a wide but low window (1300 x 450) keeps the rail', (
      tester,
    ) async {
      await _open(tester, const Size(1300, 450));

      expect(tester.widget<AppSideNavigation>(_side).extended, isFalse);
    });

    for (final size in const [Size(844, 390), Size(640, 360), Size(932, 430)]) {
      testWidgets('a phone held sideways (${size.width.toInt()} x '
          '${size.height.toInt()}): the rail, which fits (it scrolls when it '
          'must), and no error', (tester) async {
        await _open(tester, size);

        expect(find.byType(AppBottomBar), findsNothing);
        expect(tester.widget<AppSideNavigation>(_side).extended, isFalse);
        expect(tester.getSize(_side), Size(AppLayout.railWidth, size.height));
        expect(tester.takeException(), isNull);
        // The 4 tabs can still be reached.
        await tester.scrollUntilVisible(
          _sideTab('Profile'),
          50,
          scrollable: find.descendant(
            of: _side,
            matching: find.byType(Scrollable),
          ),
        );
        await tester.tap(_sideTab('Profile'));
        await tester.pumpAndSettle();
        expect(tester.widget<AppSideNavigation>(_side).currentIndex, 3);
      });
    }

    testWidgets('a notch on the left of a phone held sideways: the rail keeps '
        'its room, and the page does not keep it a second time', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(left: 47);
      addTearDown(tester.view.resetPadding);
      await _open(tester, const Size(844, 390));

      expect(
        MediaQuery.paddingOf(tester.element(find.byType(HomePage))).left,
        0,
      );
      expect(
        tester.getTopLeft(_sideTab('Home')).dx,
        greaterThan(47),
        reason: 'the tabs are right of the notch',
      );
    });

    testWidgets('a page outside of the tabs (Settings) has no side bar', (
      tester,
    ) async {
      await _open(tester, const Size(1440, 900), location: AppRoutes.settings);

      expect(find.byType(SettingsPage), findsOneWidget);
      expect(_side, findsNothing);
      expect(find.byType(AppBottomBar), findsNothing);
    });
  });

  group('the header of a tab page and the name of the app', () {
    Finder inHeader(String text) =>
        find.descendant(of: find.byType(AppHeader), matching: find.text(text));

    testWidgets('a phone: Sala de Musica with the name of the page under it '
        '(Figma)', (tester) async {
      await _open(tester, const Size(390, 844));

      expect(inHeader('Sala de Musica'), findsOneWidget);
      expect(inHeader('Home'), findsOneWidget);
    });

    for (final size in const [Size(700, 900), Size(1024, 768)]) {
      testWidgets('a rail (no name of the app in it, ${size.width.toInt()}): '
          'the header keeps Sala de Musica', (tester) async {
        await _open(tester, size);

        expect(inHeader('Sala de Musica'), findsOneWidget);
      });
    }

    testWidgets('the wide side bar shows Sala de Musica: the header shows the '
        'name of the page in its place, once', (tester) async {
      await _open(tester, const Size(1440, 900));

      expect(inHeader('Sala de Musica'), findsNothing);
      expect(inHeader('Home'), findsOneWidget);
      expect(
        find.descendant(of: _side, matching: find.text('Sala de Musica')),
        findsOneWidget,
      );
    });
  });

  group('the side bar opens the tabs', () {
    testWidgets('a tap on Events opens the Events tab, and the tab is '
        'selected for a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      final router = await _open(tester, const Size(1440, 900));

      await tester.tap(_sideTab('Events'));
      await tester.pumpAndSettle();

      expect(_address(router), AppRoutes.events);
      expect(find.byType(EventsPage), findsOneWidget);
      expect(
        tester.getSemantics(
          find.descendant(of: _side, matching: find.bySemanticsLabel('Events')),
        ),
        matchesSemantics(
          label: 'Events',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('the rail opens the tabs too', (tester) async {
      final router = await _open(tester, const Size(700, 900));

      await tester.tap(_sideTab('Playlists'));
      await tester.pumpAndSettle();

      expect(_address(router), AppRoutes.playlists);
      expect(find.byType(PlaylistsPage), findsOneWidget);
    });
  });

  group('the window changes its size', () {
    testWidgets('the open tab stays: the bars change, the page does not', (
      tester,
    ) async {
      final router = await _open(tester, const Size(390, 844));
      await tester.tap(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.text('Events'),
        ),
      );
      await tester.pumpAndSettle();
      final page = tester.state(find.byType(EventsPage));

      // The window grows: a computer.
      _window(tester, const Size(1280, 800));
      await tester.pumpAndSettle();

      expect(_address(router), AppRoutes.events);
      expect(find.byType(AppBottomBar), findsNothing);
      expect(_side, findsOneWidget);
      expect(
        tester.state(find.byType(EventsPage)),
        same(page),
        reason: 'the same page, not a new one',
      );
      expect(tester.widget<AppSideNavigation>(_side).currentIndex, 1);

      // And back to a phone.
      _window(tester, const Size(390, 844));
      await tester.pumpAndSettle();

      expect(_address(router), AppRoutes.events);
      expect(find.byType(AppBottomBar), findsOneWidget);
      expect(_side, findsNothing);
      expect(tester.state(find.byType(EventsPage)), same(page));
      expect(
        tester.widget<AppBottomBar>(find.byType(AppBottomBar)).currentIndex,
        1,
      );
    });
  });

  group('the mini player on a wide window', () {
    Future<void> startSong(WidgetTester tester) async {
      _container(tester)
          .read(playerControllerProvider.notifier)
          .toggle(_getLucky)
          .ignore();
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    double bottomRoom(WidgetTester tester) =>
        MediaQuery.paddingOf(tester.element(find.byType(HomePage))).bottom;

    testWidgets('no song: nothing at the bottom, the page keeps all its room', (
      tester,
    ) async {
      await _open(tester, const Size(1440, 900), engine: FakeAudioEngine());

      expect(find.byType(MiniPlayer), findsNothing);
      expect(bottomRoom(tester), 0);
    });

    testWidgets(
      'a song: the card floats at the bottom of the page, in the '
      'middle, 560 wide, 16 above the bottom; the page keeps that room free',
      (tester) async {
        await _open(tester, const Size(1440, 900), engine: FakeAudioEngine());
        await startSong(tester);

        expect(
          find.descendant(
            of: find.byType(MiniPlayerDock),
            matching: find.byType(MiniPlayer),
          ),
          findsOneWidget,
        );
        final card = tester.getRect(find.byType(MiniPlayer));
        expect(card.width, MiniPlayerDock.maxWidth);
        // In the middle of the page (248 to 1440), not of the window.
        expect(card.center.dx, closeTo(248 + (1440 - 248) / 2, 0.01));
        expect(card.bottom, 900 - 16);
        // The card (64) and the 16 under it.
        expect(bottomRoom(tester), card.height + 16);
      },
    );

    testWidgets('a short message floats above the card, not over it', (
      tester,
    ) async {
      await _open(tester, const Size(1440, 900), engine: FakeAudioEngine());
      await startSong(tester);

      ScaffoldMessenger.of(tester.element(find.byType(HomePage)))
          .showSnackBar(const SnackBar(content: Text('Saved.')));
      await tester.pumpAndSettle();

      final message = tester.getRect(find.text('Saved.'));
      final card = tester.getRect(find.byType(MiniPlayer));
      expect(message.bottom, lessThan(card.top));
    });

    testWidgets('on a narrow page the card is the page minus 24 on each side', (
      tester,
    ) async {
      await _open(tester, const Size(640, 900), engine: FakeAudioEngine());
      await startSong(tester);

      final card = tester.getRect(find.byType(MiniPlayer));
      expect(card.left, AppLayout.railWidth + 24);
      expect(card.right, 640 - 24);
    });
  });
}
