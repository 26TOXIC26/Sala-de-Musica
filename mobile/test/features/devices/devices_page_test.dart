import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/core/realtime/socket_link.dart';
import 'package:app/data/device_link.dart';
import 'package:app/features/devices/delegate_row.dart';
import 'package:app/features/devices/delegate_sheet.dart';
import 'package:app/features/devices/device_card.dart';
import 'package:app/features/devices/devices_buttons.dart';
import 'package:app/features/devices/devices_intro.dart';
import 'package:app/features/devices/devices_page.dart';
import 'package:app/features/devices/shared_controls.dart';
import 'package:app/features/search/track_search_sheet.dart';
import 'package:app/features/people/other_profile_page.dart';
import 'package:app/features/profile/my_avatar.dart';
import 'package:app/features/profile/private_vault_card.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/back_top_bar.dart';
import 'package:app/shared/widgets/list_states.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_room_socket.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The devices page (mini phases 7.3 and 7.4), in the whole app: this device registers
// itself, the devices of the user come from the backend (a small backend in memory),
// and the friends get and lose the control. The places come from the Figma frame
// "Delegated Music Control & Devices" (`1:2360`, 390 x 878).

final _now = DateTime.utc(2026, 10, 28, 12);

const _song = {
  'track_id': '3135556',
  'title': 'Midnight City',
  'artist': 'M83',
  'preview_audio_url': 'https://cdnt-preview.dzcdn.net/api/1/1/song.mp3',
  'duration_sec': 243,
};

/// The devices of Figma, as the backend gives them (this device is added by the
/// registration, at the end).
List<Map<String, Object?>> _figmaDevices() => [
  deviceRow(
    id: 'd-sonos',
    name: 'Living Room Sonos Arc',
    online: true,
    lastSeen: '2026-10-28T11:59:50Z',
    nowPlaying: {'track': _song, 'playing': true},
    delegations: [delegationRow('u-bob', 'Bob Dylan', 'FULL')],
  ),
  deviceRow(
    id: 'd-studio',
    name: 'Maya’s Studio Monitors',
    online: true,
    lastSeen: '2026-10-28T11:59:40Z',
  ),
  deviceRow(
    id: 'd-kitchen',
    name: 'Kitchen HomePod',
    lastSeen: '2026-10-25T12:00:00Z',
  ),
];

String _path(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.path;

Future<GoRouter> _open(
  WidgetTester tester, {
  required FakeAuthBackend backend,
  String location = AppRoutes.devices,
  double height = 1400,
  bool settle = true,
  FakeRoomSockets? sockets,
}) async {
  tester.view.physicalSize = Size(390, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  backend
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  return pumpApp(
    tester,
    location: location,
    signedIn: true,
    adapter: backend.adapter,
    overrides: [clockProvider.overrideWithValue(() => _now)],
    settle: settle,
    roomSockets: sockets,
  );
}

FakeAuthBackend _backend() => FakeAuthBackend()..devices = _figmaDevices();

DeviceCard _card(WidgetTester tester, String name) => tester
    .widgetList<DeviceCard>(find.byType(DeviceCard))
    .firstWhere((card) => card.name == name);

Finder _inCard(String name, Finder what) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is DeviceCard && widget.name == name,
  ),
  matching: what,
);

/// A player socket of this device that the test opens and loses by hand.
class _HandLink extends DeviceLink {
  @override
  RoomLinkStatus build() => RoomLinkStatus.connecting;

  void set(RoomLinkStatus status) => state = status;
}

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets(
    '/profile/devices opens the devices page, not the page of a user',
    (tester) async {
      final router = await _open(tester, backend: _backend());

      expect(find.byType(DevicesPage), findsOneWidget);
      expect(find.byType(OtherProfilePage), findsNothing);
      expect(_path(router), '/profile/devices');
      final bar = tester.widget<BackTopBar>(find.byType(BackTopBar));
      expect(bar.title, 'Delegated Audio Devices');
      expect(bar.trailing, isA<MyAvatar>());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('this device registers itself, then the list is the one of the '
      'backend, in its order', (tester) async {
    final backend = _backend();
    await _open(tester, backend: backend);

    expect(backend.registerBodies.single['name'], 'Pixel 8');
    final cards = tester.widgetList<DeviceCard>(find.byType(DeviceCard));
    expect(cards.map((card) => (card.look, card.name)), const [
      (DeviceCardLook.shared, 'Living Room Sonos Arc'),
      (DeviceCardLook.host, 'Maya’s Studio Monitors'),
      (DeviceCardLook.standby, 'Kitchen HomePod'),
      (DeviceCardLook.standby, 'Pixel 8'),
    ]);
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('each card says what it knows', (tester) async {
    await _open(tester, backend: _backend());

    expect(
      _card(tester, 'Living Room Sonos Arc').line,
      'Connected · Playing Midnight City',
    );
    expect(
      _card(tester, 'Maya’s Studio Monitors').line,
      'Controlled by You (Host)',
    );
    expect(_card(tester, 'Kitchen HomePod').line, 'Last seen 3d ago');
    expect(_card(tester, 'Pixel 8').line, 'Not connected yet');
    // The friend of the first device, with what they may do.
    final row = tester.widget<DelegateRow>(find.byType(DelegateRow));
    expect(row.name, 'Bob Dylan');
    expect(row.scopeText, 'Full playback + song choice');
    expect(row.picture, isNull);
    expect(find.text('Bob Dylan (Delegated)'), findsOneWidget);
  });

  testWidgets('a friend with a picture shows it', (tester) async {
    final backend = FakeAuthBackend()
      ..devices = [
        deviceRow(
          id: 'd-1',
          name: 'Phone',
          delegations: [
            delegationRow(
              'u-dina',
              'dina Lopez',
              'PLAYBACK',
              avatar: 'https://example.com/dina.png',
            ),
          ],
        ),
      ];
    await _open(tester, backend: backend);

    expect(
      tester.widget<DelegateRow>(find.byType(DelegateRow)).picture,
      const NetworkImage('https://example.com/dina.png'),
    );
    expect(find.text('Play and pause only'), findsOneWidget);
  });

  testWidgets('This device is said on the device that the user holds, and it '
      'cannot be removed', (tester) async {
    await _open(tester, backend: _backend());

    final mine = _card(tester, 'Pixel 8');
    expect(mine.footnote, 'This device');
    expect(mine.onRemove, isNull);
    for (final name in ['Living Room Sonos Arc', 'Kitchen HomePod']) {
      expect(_card(tester, name).footnote, isNull, reason: name);
    }
    // Only a device in standby that is not this one has the round button.
    expect(_card(tester, 'Kitchen HomePod').onRemove, isNotNull);
    expect(_card(tester, 'Maya’s Studio Monitors').onRemove, isNull);
    expect(find.byType(RemoveDeviceButton), findsOneWidget);
    // Every device can be given.
    expect(find.byType(DelegateControlButton), findsNWidgets(4));
  });

  testWidgets('the parts that do not move stay at the places of Figma', (
    tester,
  ) async {
    await _open(tester, backend: _backend());

    expect(
      tester.getRect(find.byType(DevicesIntro)),
      const Rect.fromLTWH(0, 64, 390, 132),
    );
    expect(
      tester.getRect(find.byType(DevicesHeading).first),
      const Rect.fromLTWH(20, 204, 350, 20),
    );
    final cards = find.byType(DeviceCard);
    expect(tester.getRect(cards.first), const Rect.fromLTWH(20, 240, 350, 222));
    for (var i = 1; i < 4; i++) {
      expect(
        tester.getRect(cards.at(i)).top,
        tester.getRect(cards.at(i - 1)).bottom + 16,
      );
    }
    // Under the devices of the user: the devices of the friends (none here), then the
    // note.
    expect(
      tester.getRect(find.byType(DevicesHeading).last).top,
      tester.getRect(cards.last).bottom + 24,
    );
    expect(
      tester.getRect(find.byType(DevicesSafetyNote)).top,
      tester.getRect(find.byType(EmptyNote)).bottom,
    );
  });

  testWidgets('while the devices load: a spinner and no number', (
    tester,
  ) async {
    final answer = Completer<ResponseBody>();
    final backend = _backend()..devicesAnswer = (options) => answer.future;
    // The spinner turns all the time: no waiting until nothing moves.
    await _open(tester, backend: backend, settle: false);

    expect(find.bySemanticsLabel('Loading your devices'), findsOneWidget);
    expect(find.byType(DeviceCard), findsNothing);
    expect(
      tester.widget<DevicesHeading>(find.byType(DevicesHeading).first).count,
      isNull,
    );
    // Rescan waits too.
    expect(
      tester.widget<RescanButton>(find.byType(RescanButton)).onPressed,
      isNull,
    );
    answer.complete(jsonAnswer('[]', 200));
    await tester.pumpAndSettle();
  });

  testWidgets('a list that cannot be loaded: the banner and Try again', (
    tester,
  ) async {
    var off = true;
    final backend = _backend();
    backend.devicesAnswer = (options) async {
      if (off) return _serverIsOff(options);
      return jsonAnswer('[]', 200);
    };
    await _open(tester, backend: backend);

    final banner = tester.widget<AppBanner>(find.byType(AppBanner));
    expect(banner.kind, AppBannerKind.error);
    expect(banner.linkLabel, 'Try again');
    expect(find.byType(DeviceCard), findsNothing);

    off = false;
    backend.devicesAnswer = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.byType(AppBanner), findsNothing);
    expect(find.byType(DeviceCard), findsNWidgets(4));
  });

  testWidgets('no device at all: a short note', (tester) async {
    final backend = _backend()
      ..devicesAnswer = (options) async => jsonAnswer('[]', 200);
    await _open(tester, backend: backend);

    expect(
      find.text('No device yet. Open the app on a phone or a browser.'),
      findsOneWidget,
    );
    expect(
      tester.widget<DevicesHeading>(find.byType(DevicesHeading).first).count,
      0,
    );
  });

  testWidgets('Rescan loads the devices again', (tester) async {
    final backend = _backend();
    await _open(tester, backend: backend);
    backend.devices.add(deviceRow(id: 'd-new', name: 'Chrome on Linux'));

    await tester.tap(find.byType(RescanButton));
    await tester.pumpAndSettle();

    expect(backend.devicesCalls, 2);
    expect(_card(tester, 'Chrome on Linux').look, DeviceCardLook.standby);
    expect(find.text('5'), findsOneWidget);
  });

  testWidgets('Revoke takes the control back: the row goes away', (
    tester,
  ) async {
    final backend = _backend();
    await _open(tester, backend: backend);

    await tester.tap(find.byType(RevokeButton));
    await tester.pumpAndSettle();

    expect(backend.deviceChanges, ['DELETE devices/d-sonos/delegate/u-bob/']);
    expect(find.byType(DelegateRow), findsNothing);
    // With nobody else, it is a device of its owner only now.
    expect(_card(tester, 'Living Room Sonos Arc').look, DeviceCardLook.host);
  });

  testWidgets('the round button removes a device in standby', (tester) async {
    final backend = _backend();
    await _open(tester, backend: backend);

    await tester.tap(find.byType(RemoveDeviceButton));
    await tester.pumpAndSettle();

    expect(backend.deviceChanges, ['DELETE devices/d-kitchen/']);
    expect(find.text('Kitchen HomePod'), findsNothing);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('while a change is on its way its button is pale; a refusal '
      'shows the sentence of the backend', (tester) async {
    final refuse = Completer<void>();
    final backend = _backend()
      ..deviceChangeAnswer = (options) => refuse.future.then(
        (_) =>
            jsonAnswer('{"error": "Only the owner can remove a device."}', 403),
      );
    await _open(tester, backend: backend);

    await tester.tap(find.byType(RemoveDeviceButton));
    await tester.pump();
    expect(_card(tester, 'Kitchen HomePod').removing, isTrue);
    await tester.tap(find.byType(RevokeButton));
    await tester.pump();
    expect(
      tester.widget<RevokeButton>(find.byType(RevokeButton)).onPressed,
      isNull,
    );

    refuse.complete();
    await tester.pumpAndSettle();

    expect(find.text('Only the owner can remove a device.'), findsOneWidget);
    expect(find.text('Kitchen HomePod'), findsOneWidget);
    expect(_card(tester, 'Kitchen HomePod').removing, isFalse);
    expect(
      tester.widget<RevokeButton>(find.byType(RevokeButton)).onPressed,
      isNotNull,
    );
    // The banner is above the devices, 16 under the heading.
    final banner = tester.getRect(find.byType(AppBanner));
    expect(banner.top, 240);
    expect(
      tester.getRect(find.byType(DeviceCard).first).top,
      banner.bottom + 16,
    );
  });

  testWidgets('Delegate Control: a friend and what they may do', (
    tester,
  ) async {
    final backend = _backend();
    await _open(tester, backend: backend);

    await tester.tap(
      _inCard('Kitchen HomePod', find.byType(DelegateControlButton)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DelegateSheet), findsOneWidget);
    expect(
      find.text('Choose a friend and what they may do on Kitchen HomePod.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Songs'));
    await tester.tap(find.text('Bob Dylan'));
    await tester.pump();
    await tester.tap(find.text('Give control'));
    await tester.pumpAndSettle();

    expect(find.byType(DelegateSheet), findsNothing);
    expect(backend.deviceChanges, ['POST devices/d-kitchen/delegate/']);
    final row = tester.widget<DelegateRow>(
      _inCard('Kitchen HomePod', find.byType(DelegateRow)),
    );
    expect(row.name, 'Bob Dylan');
    expect(row.scopeText, 'Song choice only');
  });

  testWidgets('when the player socket of this device opens, the list is read '
      'again (once each time)', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = _backend()
      ..validAccess = fakeLogin.accessToken
      ..validRefresh = fakeLogin.refreshToken;
    await pumpApp(
      tester,
      location: AppRoutes.devices,
      signedIn: true,
      adapter: backend.adapter,
      deviceLink: true,
      overrides: [
        clockProvider.overrideWithValue(() => _now),
        deviceLinkProvider.overrideWith(_HandLink.new),
      ],
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DevicesPage)),
    );
    final link = container.read(deviceLinkProvider.notifier) as _HandLink;
    expect(backend.devicesCalls, 1);
    // A first try that fails is not a new connection.
    link.set(RoomLinkStatus.reconnecting);
    await tester.pumpAndSettle();
    expect(backend.devicesCalls, 1);

    link.set(RoomLinkStatus.live);
    await tester.pumpAndSettle();
    expect(backend.devicesCalls, 2);
    link.set(RoomLinkStatus.live);
    await tester.pumpAndSettle();
    expect(backend.devicesCalls, 2, reason: 'still live: nothing new');

    link.set(RoomLinkStatus.reconnecting);
    await tester.pumpAndSettle();
    expect(backend.devicesCalls, 2);
    link.set(RoomLinkStatus.live);
    await tester.pumpAndSettle();
    expect(backend.devicesCalls, 3);
  });

  testWidgets('opened at its address, the arrow goes to Profile', (
    tester,
  ) async {
    final router = await _open(tester, backend: _backend());

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(ProfilePage), findsOneWidget);
    expect(_path(router), AppRoutes.profile);
  });

  testWidgets('Manage Delegated Control of the Profile tab opens the page, and '
      'the arrow comes back', (tester) async {
    final router = await _open(
      tester,
      backend: _backend(),
      location: AppRoutes.profile,
      height: 3000,
    );

    await tester.tap(find.byType(ManageDevicesLink));
    await tester.pumpAndSettle();

    expect(find.byType(DevicesPage), findsOneWidget);
    expect(_path(router), AppRoutes.devices);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.byType(DevicesPage), findsNothing);
    expect(_path(router), AppRoutes.profile);
  });

  group('Shared with me (7.5)', () {
    FakeAuthBackend withShared() => _backend()
      ..sharedDevices = [
        sharedDeviceRow(
          id: 'd-bob',
          name: 'Bob phone',
          online: true,
          lastSeen: '2026-10-28T11:59:59Z',
          nowPlaying: {'track': _song, 'playing': true},
        ),
        sharedDeviceRow(
          id: 'd-dina',
          name: 'Dina laptop',
          ownerId: 'u-dina',
          ownerName: 'dina Lopez',
          scope: 'SONGS',
          lastSeen: '2026-10-25T12:00:00Z',
        ),
      ];

    DeviceCard sharedCard(WidgetTester tester, String name) =>
        _card(tester, name);

    Finder button(String device, String label) => _inCard(
      device,
      find.byWidgetPredicate(
        (widget) => widget is DeviceActionButton && widget.label == label,
      ),
    );

    testWidgets('the heading, then a card for each device of a friend', (
      tester,
    ) async {
      await _open(tester, backend: withShared(), height: 2200);

      final heading = tester
          .widgetList<DevicesHeading>(find.byType(DevicesHeading))
          .last;
      expect(heading.title, 'Shared with me');
      expect(heading.count, 2);
      expect(heading.rescan, isFalse);
      final bob = sharedCard(tester, 'Bob phone');
      expect(bob.look, DeviceCardLook.shared);
      // The line is the state, and the owner (a link to their profile) comes first.
      expect(bob.owner!.name, 'Bob Dylan');
      expect(bob.line, 'Playing Midnight City');
      expect(find.text('Bob Dylan · Playing Midnight City'), findsOneWidget);
      final dina = sharedCard(tester, 'Dina laptop');
      expect(dina.look, DeviceCardLook.standby);
      expect(dina.owner!.name, 'dina Lopez');
      expect(dina.line, 'Last seen 3d ago');
      // The devices of the friends come after the devices of the user, 24 under them.
      final mine = tester.getRect(find.byType(DeviceCard).at(3));
      final sharedHeading = tester.getRect(find.byType(DevicesHeading).last);
      expect(sharedHeading.top, mine.bottom + 24);
      expect(
        tester.getRect(find.byType(DeviceCard).at(4)).top,
        sharedHeading.bottom + 16,
      );
      // The buttons of the scope: Pause (it plays) and Choose a song for Bob (FULL);
      // only Choose a song for Dina (SONGS), pale while her laptop is not connected.
      expect(button('Bob phone', 'Pause'), findsOneWidget);
      expect(button('Bob phone', 'Choose a song'), findsOneWidget);
      expect(button('Dina laptop', 'Play'), findsNothing);
      expect(
        tester
            .widget<DeviceActionButton>(button('Dina laptop', 'Choose a song'))
            .onPressed,
        isNull,
      );
      expect(find.byType(SharedControls), findsNWidgets(2));
    });

    testWidgets('the cards of the friends are 16 apart', (tester) async {
      await _open(tester, backend: withShared(), height: 2200);

      final bob = tester.getRect(
        _inCard('Bob phone', find.byType(SharedControls)),
      );
      final cards = find.byType(DeviceCard);
      final last = tester.getRect(cards.last);
      final before = tester.getRect(cards.at(cards.evaluate().length - 2));
      expect(last.top, before.bottom + 16);
      expect(bob.bottom, lessThanOrEqualTo(before.bottom));
    });

    testWidgets(
      'a connected device with nothing loaded: Play, and Play sends play',
      (tester) async {
        final backend = _backend()
          ..sharedDevices = [
            sharedDeviceRow(id: 'd-eve', name: 'Eve tablet', online: true),
          ];
        await _open(tester, backend: backend, height: 2200);

        expect(sharedCard(tester, 'Eve tablet').line, 'Nothing playing');
        expect(sharedCard(tester, 'Eve tablet').owner!.name, 'Bob Dylan');
        expect(button('Eve tablet', 'Pause'), findsNothing);
        await tester.tap(button('Eve tablet', 'Play'));
        await tester.pumpAndSettle();

        expect(backend.commands, [
          {'device': 'd-eve', 'action': 'play'},
        ]);
      },
    );

    testWidgets('no device of a friend: a short note', (tester) async {
      await _open(tester, backend: _backend(), height: 2200);

      expect(
        find.text(
          'When a friend gives you the control of a device, it is here.',
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widgetList<DevicesHeading>(find.byType(DevicesHeading))
            .last
            .count,
        0,
      );
    });

    testWidgets('a list that cannot be loaded: its banner and Try again', (
      tester,
    ) async {
      var off = true;
      final backend = withShared();
      backend.sharedAnswer = (options) async {
        if (off) return _serverIsOff(options);
        return jsonAnswer(
          '[${backend.sharedDevices.map((row) => '"x"').join(',')}]',
          200,
        );
      };
      await _open(tester, backend: backend, height: 2200);

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.linkLabel, 'Try again');
      expect(find.byType(SharedControls), findsNothing);
      off = false;
      backend.sharedAnswer = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.byType(SharedControls), findsNWidgets(2));
    });

    testWidgets('while they load: a spinner', (tester) async {
      final wait = Completer<ResponseBody>();
      final backend = withShared()..sharedAnswer = (options) => wait.future;
      await _open(tester, backend: backend, height: 2200, settle: false);

      expect(
        find.bySemanticsLabel('Loading the devices of your friends'),
        findsOneWidget,
      );
      wait.complete(jsonAnswer('[]', 200));
      await tester.pumpAndSettle();
    });

    testWidgets(
      'Pause goes to the backend; while it goes the buttons are pale',
      (tester) async {
        final release = Completer<void>();
        final backend = withShared()
          ..commandAnswer = (options) =>
              release.future.then((_) => jsonAnswer('{"status": "sent"}', 202));
        await _open(tester, backend: backend, height: 2200);

        await tester.tap(button('Bob phone', 'Pause'));
        // The call goes through the interceptors before it reaches the server.
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 10));
        }
        expect(backend.commands, [
          {'device': 'd-bob', 'action': 'pause'},
        ]);
        expect(
          tester
              .widget<DeviceActionButton>(button('Bob phone', 'Pause'))
              .onPressed,
          isNull,
        );
        release.complete();
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<DeviceActionButton>(button('Bob phone', 'Pause'))
              .onPressed,
          isNotNull,
        );
      },
    );

    testWidgets('a refusal: the sentence of the backend above the devices', (
      tester,
    ) async {
      final backend = withShared()
        ..commandAnswer = (options) async =>
            jsonAnswer('{"error": "This device is not connected."}', 409);
      await _open(tester, backend: backend, height: 2200);

      await tester.tap(button('Bob phone', 'Pause'));
      await tester.pumpAndSettle();

      expect(find.text('This device is not connected.'), findsOneWidget);
    });

    testWidgets('Choose a song: the search, and Add plays it on the device', (
      tester,
    ) async {
      final backend = withShared();
      await _open(tester, backend: backend, height: 2200);

      await tester.tap(button('Bob phone', 'Choose a song'));
      await tester.pumpAndSettle();
      expect(find.byType(TrackSearchSheet), findsOneWidget);
      expect(find.textContaining('Bob phone'), findsWidgets);

      await tester.enterText(find.byType(TextField), 'get lucky');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Add').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(backend.commands.single['device'], 'd-bob');
      expect(backend.commands.single['action'], 'play_track');
      expect((backend.commands.single['track']! as Map)['title'], 'Get Lucky');
    });

    testWidgets('each device of a friend has its socket: STATE makes the card '
        'live, REVOKED takes it out', (tester) async {
      final sockets = FakeRoomSockets();
      await _open(
        tester,
        backend: withShared(),
        height: 2200,
        sockets: sockets,
      );

      final bob = sockets.sockets.firstWhere(
        (socket) => socket.address.path == '/ws/devices/d-bob/',
      );
      expect(bob.address.queryParameters.containsKey('player'), isFalse);
      expect(
        sockets.sockets.where(
          (socket) => socket.address.path == '/ws/devices/d-dina/',
        ),
        hasLength(1),
      );
      bob.open();
      await tester.pump();
      bob.receive(
        '{"type": "STATE", "online": true, "now_playing": {"track": null, "playing": false}}',
      );
      await tester.pump();
      expect(sharedCard(tester, 'Bob phone').line, 'Nothing playing');
      expect(sharedCard(tester, 'Bob phone').owner!.name, 'Bob Dylan');
      expect(button('Bob phone', 'Play'), findsOneWidget);

      bob.receive('{"type": "REVOKED"}');
      await tester.pumpAndSettle();
      expect(find.text('Bob phone'), findsNothing);
      expect(
        tester
            .widgetList<DevicesHeading>(find.byType(DevicesHeading))
            .last
            .count,
        1,
      );
    });

    testWidgets('Rescan loads the two lists', (tester) async {
      final backend = withShared();
      await _open(tester, backend: backend, height: 2200);

      await tester.tap(find.byType(RescanButton));
      await tester.pumpAndSettle();

      expect(backend.devicesCalls, 2);
      expect(backend.sharedCalls, 2);
    });
  });
}
