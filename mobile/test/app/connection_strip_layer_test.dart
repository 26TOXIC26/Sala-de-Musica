import 'dart:math' as math;

import 'package:app/app/connection_strip_layer.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/api/api_client.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/core/offline/server_reachability.dart';
import 'package:app/data/offline_sync.dart';
import 'package:app/data/token_store.dart';
import 'package:app/shared/widgets/connection_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_connection.dart';
import '../helpers/fake_http_adapter.dart';
import '../helpers/fake_room_socket.dart';
import '../helpers/load_fonts.dart';
import '../helpers/memory_token_store.dart';
import '../helpers/offline_world.dart';
import '../helpers/pump_app.dart';

// The strip at the edge of the app (bonus VI.4, *Offline Mode*): red *You're offline*, green *Back
// online* for five seconds, at the bottom of a phone and at the top of a wide window, and the pages
// are pushed away while it is there.

/// A phone with a status bar of 47 and a bar of gestures of 34 (the numbers of an iPhone).
const _phone = FakeViewPadding(top: 47, bottom: 34);

/// The pages' view of the screen, written down each time the pages are laid out.
class _Capture extends StatelessWidget {
  const _Capture({required this.onData, required this.child});

  final void Function(MediaQueryData data) onData;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    onData(MediaQuery.of(context));
    return child;
  }
}

/// What a test needs from the app that it drew.
class _Harness {
  _Harness(this.tester, this.wait, this.server, this.sockets, this.device);

  final WidgetTester tester;
  final FakeWait wait;

  /// The server, as the question *are you there?* finds it: away by default (the tests that want it
  /// there say so).
  final FakeHealthServer server;

  /// The network of the device.
  final FakeDeviceNetwork device;

  /// The live connections that the layer opened (the heartbeat sockets).
  final FakeRoomSockets sockets;

  /// What the pages saw last of the screen.
  MediaQueryData? page;

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold)));

  /// The first call that gets no answer, and the slide of the strip.
  Future<void> goOffline() async {
    container.read(serverReachabilityProvider.notifier).reportNoAnswer();
    await tester.pumpAndSettle();
  }

  /// The first call that is answered, and the slide of the strip.
  Future<void> comeBack() async {
    container.read(serverReachabilityProvider.notifier).reportAnswer();
    await tester.pumpAndSettle();
  }

  Rect get stripRect => tester.getRect(find.byType(ConnectionStrip));
  Rect get pageRect => tester.getRect(find.byKey(const Key('page')));
  Size get screen => tester.view.physicalSize / tester.view.devicePixelRatio;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  StripEdge edge = StripEdge.bottom,
  Size size = const Size(390, 800),
  FakeViewPadding padding = _phone,
  FakeViewPadding insets = FakeViewPadding.zero,
  ThemeData? theme,
  Widget? page,
  bool deviceOnline = true,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1.0
    ..padding = padding
    ..viewPadding = padding
    ..viewInsets = insets;
  addTearDown(tester.view.reset);
  final wait = FakeWait();
  final server = FakeHealthServer()..there = false;
  final device = FakeDeviceNetwork(online: deviceOnline);
  final sockets = FakeRoomSockets();
  late final _Harness harness;
  harness = _Harness(tester, wait, server, sockets, device);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
        clientInfoProvider.overrideWithValue(fakeClientInfo),
        httpClientAdapterProvider.overrideWithValue(server),
        tokenStoreProvider.overrideWithValue(MemoryTokenStore(offlineLogin)),
        // The network of the device is a fake: the test turns the WiFi off and on.
        device.asOverride,
        // The app asks the server every few seconds while it is offline: not in this test.
        offlineProbeIntervalProvider.overrideWithValue(const Duration(days: 1)),
        wait.override,
        // The live connection of the layer is a fake: no test opens a real socket.
        sockets.override,
      ],
      child: MaterialApp(
        theme: theme ?? AppTheme.dark,
        builder: (context, child) =>
            ConnectionStripLayer(edge: edge, child: child!),
        home: _Capture(
          onData: (data) => harness.page = data,
          child: Scaffold(body: page ?? Container(key: const Key('page'))),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return harness;
}

Color _stripColor(WidgetTester tester) => tester
    .widget<ColoredBox>(
      find.descendant(
        of: find.byType(ConnectionStrip),
        matching: find.byType(ColoredBox),
      ),
    )
    .color;

void main() {
  setUpAll(loadAppFonts);

  group('online', () {
    testWidgets('there is no strip and the pages have the whole screen', (
      tester,
    ) async {
      final app = await _pump(tester);

      expect(find.byType(ConnectionStrip), findsNothing);
      expect(app.pageRect, Offset.zero & app.screen);
      expect(app.page!.padding.top, 47);
      expect(app.page!.padding.bottom, 34);
      expect(app.page!.size, const Size(390, 800));
    });
  });

  group('on a phone: at the bottom', () {
    testWidgets(
      'red when the connection is lost, in the bar of gestures, and the pages move up',
      (tester) async {
        final app = await _pump(tester);

        await app.goOffline();

        expect(find.text("You're offline"), findsOneWidget);
        expect(_stripColor(tester), AppColors.statusOffline);
        // At the bottom of the screen: the line (28) and, under it, the room of the bar of gestures (34).
        expect(
          app.stripRect,
          const Rect.fromLTWH(0, 800 - 28 - 34, 390, 28 + 34),
        );
        // The pages end where the strip starts, and have the screen that is left, without a bar of
        // gestures (the strip has it).
        expect(app.pageRect, const Rect.fromLTWH(0, 0, 390, 800 - 28 - 34));
        expect(app.page!.size, const Size(390, 800 - 28 - 34));
        expect(app.page!.padding.bottom, 0);
        expect(app.page!.padding.top, 47);
      },
    );

    testWidgets(
      'green when the connection is back, and gone five seconds later',
      (tester) async {
        final app = await _pump(tester);
        await app.goOffline();

        await app.comeBack();

        expect(find.text('Back online'), findsOneWidget);
        expect(find.text("You're offline"), findsNothing);
        expect(_stripColor(tester), AppColors.statusOnline);
        // No *Retry* on the green one.
        expect(find.text('Retry'), findsNothing);

        app.wait.finish(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        expect(find.byType(ConnectionStrip), findsNothing);
        expect(app.pageRect, Offset.zero & app.screen);
        expect(app.page!.padding.bottom, 34);
      },
    );

    testWidgets('red stays as long as the app is offline: nothing hides it', (
      tester,
    ) async {
      final app = await _pump(tester);

      await app.goOffline();
      await tester.pump(const Duration(minutes: 5));
      await tester.pumpAndSettle();

      expect(find.text("You're offline"), findsOneWidget);
      // No countdown of the green strip (five seconds); the live connection has its own waits.
      expect(app.wait.asked, isNot(contains(const Duration(seconds: 5))));
    });

    testWidgets(
      'has the white text and the Retry of a red strip, and a tap asks the server',
      (tester) async {
        final app = await _pump(tester);
        await app.goOffline();
        expect(find.text('Retry'), findsOneWidget);
        expect(app.server.missed, 0);

        await tester.tap(find.text('Retry'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // The question of the app: a call to the server (it gets no answer here).
        expect(app.server.missed, 1);
        final text = tester.widget<Text>(find.text("You're offline"));
        expect(text.style!.color, AppColors.textOnStatus);
      },
    );

    testWidgets(
      'the keyboard goes over the strip: the pages lose only what goes over them',
      (tester) async {
        final app = await _pump(
          tester,
          insets: const FakeViewPadding(bottom: 300),
          padding: const FakeViewPadding(top: 47),
        );
        expect(app.page!.viewInsets.bottom, 300);

        await app.goOffline();

        // The strip (28; the bar of gestures is under the keyboard now) is 28 high, and the keyboard
        // covers it: of the 300 pixels of the keyboard, 28 are over the strip, not over the pages.
        expect(app.page!.viewInsets.bottom, 300 - 28);
        expect(app.page!.size.height, 800 - 28);
      },
    );
  });

  group('on a wide window: at the top, a small header', () {
    testWidgets(
      'red at the top under the status bar, and the pages move down',
      (tester) async {
        final app = await _pump(tester, edge: StripEdge.top);

        await app.goOffline();

        expect(app.stripRect, const Rect.fromLTWH(0, 0, 390, 47 + 28));
        expect(
          app.pageRect,
          const Rect.fromLTWH(0, 47 + 28, 390, 800 - 47 - 28),
        );
        expect(app.page!.padding.top, 0);
        expect(app.page!.padding.bottom, 34);
        expect(app.page!.size, const Size(390, 800 - 47 - 28));
      },
    );

    testWidgets('without a status bar (a computer) it is 28 high', (
      tester,
    ) async {
      final app = await _pump(
        tester,
        edge: StripEdge.top,
        size: const Size(1200, 800),
        padding: FakeViewPadding.zero,
      );

      await app.goOffline();

      expect(app.stripRect, const Rect.fromLTWH(0, 0, 1200, 28));
      expect(app.pageRect.top, 28);
    });
  });

  group('it is live: a WebSocket tells the strip, no call of the REST API is needed', () {
    testWidgets('the layer opens the heartbeat socket of the server', (
      tester,
    ) async {
      final app = await _pump(tester);

      expect(app.sockets.sockets, hasLength(1));
      expect(app.sockets.last.address.path, '/ws/live/');
      expect(app.sockets.last.address.queryParameters, isEmpty);
    });

    testWidgets(
      'red when the socket is lost, green when it is back, five seconds, gone',
      (tester) async {
        final app = await _pump(tester);
        app.sockets.last.open();
        await tester.pumpAndSettle();
        expect(find.byType(ConnectionStrip), findsNothing);

        // The server stops (or the network goes): the socket closes, the one question gets no answer,
        // and the strip is red at once.
        app.server.there = false;
        app.sockets.last.lose();
        await tester.pumpAndSettle();
        expect(find.text("You're offline"), findsOneWidget);
        expect(_stripColor(tester), AppColors.statusOffline);

        // The app tries again after a second; the server is back: the strip is green.
        app.server.there = true;
        app.wait.finish(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(app.sockets.sockets, hasLength(2));
        app.sockets.last.open();
        await tester.pumpAndSettle();
        expect(find.text('Back online'), findsOneWidget);
        expect(_stripColor(tester), AppColors.statusOnline);

        // Five seconds later it goes.
        app.wait.finish(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.byType(ConnectionStrip), findsNothing);
        // Not one call of the REST API was needed: only the one question, which got no answer.
        expect(app.server.missed, 1);
        expect(app.server.asked, isEmpty);
      },
    );

    testWidgets(
      'a server that is away from the start: red at once, with no call',
      (tester) async {
        final app = await _pump(tester);

        app.sockets.last.refuse('SocketException: Connection refused');
        await tester.pumpAndSettle();

        expect(find.text("You're offline"), findsOneWidget);
        // Only the one question was asked, and nobody answered it.
        expect(app.server.missed, 1);
      },
    );

    testWidgets('a pong that does not come makes it red', (tester) async {
      final app = await _pump(tester);
      app.sockets.last.open();
      await tester.pumpAndSettle();
      expect(find.byType(ConnectionStrip), findsNothing);

      // The three seconds for the pong end, and the server said nothing (and it is away).
      app.wait.finish(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(find.text("You're offline"), findsOneWidget);
      expect(app.sockets.sockets.first.closed, isTrue);
    });

    testWidgets(
      'a pong that is late while the server is there does not make it red',
      (tester) async {
        final app = await _pump(tester);
        app.server.there = true;
        app.sockets.last.open();
        await tester.pumpAndSettle();

        app.wait.finish(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        // The connection was closed and opened again, but the question found the server: no news.
        expect(app.sockets.sockets.first.closed, isTrue);
        expect(app.server.asked, hasLength(1));
        expect(find.byType(ConnectionStrip), findsNothing);
      },
    );

    testWidgets(
      'a server that answers but whose socket does not work: the strip never moves, try after try',
      (tester) async {
        final app = await _pump(tester);
        app.server.there = true;

        for (var i = 0; i < 6; i++) {
          app.sockets.last.refuse(
            'WebSocketChannelException: was not upgraded to websocket',
          );
          await tester.pumpAndSettle();
          expect(
            find.byType(ConnectionStrip),
            findsNothing,
            reason: 'after the failure number ${i + 1}',
          );
          app.wait.finish(app.wait.asked.last);
          await tester.pumpAndSettle();
        }

        expect(app.sockets.sockets, hasLength(7));
        expect(app.server.asked, hasLength(6));
        expect(find.byType(ConnectionStrip), findsNothing);
      },
    );

    testWidgets(
      'the connection rests in the background, and starts again, with a new check, when the app is back',
      (tester) async {
        final app = await _pump(tester);
        app.sockets.last.open();
        await tester.pumpAndSettle();
        final first = app.sockets.last;

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pumpAndSettle();
        expect(first.closed, isTrue);
        expect(app.sockets.sockets, hasLength(1));

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();

        expect(app.sockets.sockets, hasLength(2));
        expect(app.sockets.last.closed, isFalse);
      },
    );

    testWidgets(
      'going inactive for a moment (a permission dialog) does not close it',
      (tester) async {
        final app = await _pump(tester);
        app.sockets.last.open();
        await tester.pumpAndSettle();

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pumpAndSettle();

        expect(app.sockets.last.closed, isFalse);
        expect(app.sockets.sockets, hasLength(1));
      },
    );
  });

  group('the network of the device', () {
    testWidgets(
      'the WiFi turned off is red at once, though the server still answers; turned on, it is green',
      (tester) async {
        final app = await _pump(tester);
        app.server.there = true;
        app.sockets.last.open();
        await tester.pumpAndSettle();
        expect(find.byType(ConnectionStrip), findsNothing);

        app.device.turn(on: false);
        await tester.pumpAndSettle();
        expect(find.text("You're offline"), findsOneWidget);
        expect(_stripColor(tester), AppColors.statusOffline);

        // A minute goes by, and the server (on the same computer) goes on answering: still red.
        await tester.pump(const Duration(minutes: 1));
        expect(find.text("You're offline"), findsOneWidget);

        app.device.turn(on: true);
        await tester.pumpAndSettle();
        expect(find.text('Back online'), findsOneWidget);
        expect(_stripColor(tester), AppColors.statusOnline);

        app.wait.finish(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.byType(ConnectionStrip), findsNothing);
      },
    );

    testWidgets(
      'a device with no network at the start: red from the first frame',
      (tester) async {
        final app = await _pump(tester, deviceOnline: false);
        app.server.there = true;

        expect(find.text("You're offline"), findsOneWidget);
        expect(_stripColor(tester), AppColors.statusOffline);
      },
    );

    testWidgets(
      'a tap on Retry with the WiFi off stays red (it does not flash green)',
      (tester) async {
        final app = await _pump(tester, deviceOnline: false);
        app.server.there = true;

        await tester.tap(find.text('Retry'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text("You're offline"), findsOneWidget);
        expect(find.text('Back online'), findsNothing);
      },
    );

    testWidgets('a tab that woke up and finds the WiFi off turns red', (
      tester,
    ) async {
      final app = await _pump(tester);
      app.server.there = true;
      app.sockets.last.open();
      await tester.pumpAndSettle();

      // The browser said nothing; the app looks again when it comes back to the screen.
      app.device.changeQuietly(on: false);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text("You're offline"), findsOneWidget);
    });
  });

  group('the pages', () {
    testWidgets('keep their state when the strip comes and goes', (
      tester,
    ) async {
      var built = 0;
      final app = await _pump(tester, page: _Counts(onInit: () => built++));
      expect(built, 1);

      await app.goOffline();
      await app.comeBack();
      app.wait.finish(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Never built again: the strip only changes the numbers of the screen that the pages see.
      expect(built, 1);
    });

    testWidgets(
      'are laid out again for the room that is left, with the slide',
      (tester) async {
        final app = await _pump(tester);
        final heights = <double>[];

        app.container
            .read(serverReachabilityProvider.notifier)
            .reportNoAnswer();
        await tester.pump();
        // Halfway through the slide the pages have a height between the two.
        await tester.pump(const Duration(milliseconds: 110));
        heights.add(app.pageRect.height);
        await tester.pumpAndSettle();
        heights.add(app.pageRect.height);

        expect(heights[0], lessThan(800));
        expect(heights[0], greaterThan(800 - 28 - 34));
        expect(heights[1], 800 - 28 - 34);
      },
    );
  });

  group('the colors', () {
    testWidgets(
      'are the same in light mode: the filter of light mode is turned back',
      (tester) async {
        final app = await _pump(tester, theme: AppTheme.light);

        await app.goOffline();

        // The strip is inside the piece that turns the filter of light mode back, as a photo is.
        expect(
          find.ancestor(
            of: find.byType(ColoredBox),
            matching: find.byType(ColorFiltered),
          ),
          findsWidgets,
        );
        expect(_stripColor(tester), AppColors.statusOffline);
      },
    );

    testWidgets('are not turned in dark mode', (tester) async {
      final app = await _pump(tester);

      await app.goOffline();

      expect(
        find.descendant(
          of: find.byType(ConnectionStrip),
          matching: find.byType(ColorFiltered),
        ),
        findsNothing,
      );
    });

    test(
      'white on the red and on the green is easy to read (4.5 to 1 at least)',
      () {
        double luminance(Color c) {
          double channel(double v) => v <= 0.03928
              ? v / 12.92
              : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
          return 0.2126 * channel(c.r) +
              0.7152 * channel(c.g) +
              0.0722 * channel(c.b);
        }

        double contrast(Color a, Color b) {
          final hi = math.max(luminance(a), luminance(b));
          final lo = math.min(luminance(a), luminance(b));
          return (hi + 0.05) / (lo + 0.05);
        }

        expect(
          contrast(AppColors.textOnStatus, AppColors.statusOffline),
          greaterThan(4.5),
        );
        expect(
          contrast(AppColors.textOnStatus, AppColors.statusOnline),
          greaterThan(4.5),
        );
      },
    );
  });

  testWidgets('with the announcement off (the tests) there is only the pages', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 800)
      ..devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final sockets = FakeRoomSockets();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sockets.override,
          announceConnectionProvider.overrideWithValue(false),
          sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
          clientInfoProvider.overrideWithValue(fakeClientInfo),
          httpClientAdapterProvider.overrideWithValue(FakeHttpAdapter.down()),
          tokenStoreProvider.overrideWithValue(MemoryTokenStore(offlineLogin)),
        ],
        child: MaterialApp(
          builder: (context, child) =>
              ConnectionStripLayer(edge: StripEdge.bottom, child: child!),
          home: Scaffold(body: Container(key: const Key('page'))),
        ),
      ),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold)),
    );

    container.read(serverReachabilityProvider.notifier).reportNoAnswer();
    await tester.pumpAndSettle();

    expect(find.byType(ConnectionStrip), findsNothing);
    expect(
      tester.getRect(find.byKey(const Key('page'))),
      const Rect.fromLTWH(0, 0, 390, 800),
    );
    // And no live connection is made either.
    expect(sockets.sockets, isEmpty);
  });
}

/// A page with a state that counts how many times it was made.
class _Counts extends StatefulWidget {
  const _Counts({required this.onInit});

  final VoidCallback onInit;

  @override
  State<_Counts> createState() => _CountsState();
}

class _CountsState extends State<_Counts> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) => Container(key: const Key('page'));
}
