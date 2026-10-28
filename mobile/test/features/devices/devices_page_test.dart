import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/devices/delegate_row.dart';
import 'package:app/features/devices/delegate_sheet.dart';
import 'package:app/features/devices/device_card.dart';
import 'package:app/features/devices/devices_buttons.dart';
import 'package:app/features/devices/devices_intro.dart';
import 'package:app/features/devices/devices_page.dart';
import 'package:app/features/people/other_profile_page.dart';
import 'package:app/features/profile/my_avatar.dart';
import 'package:app/features/profile/private_vault_card.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/back_top_bar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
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
      tester.getRect(find.byType(DevicesHeading)),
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
    expect(
      tester.getRect(find.byType(DevicesSafetyNote)).top,
      tester.getRect(cards.last).bottom,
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
      tester.widget<DevicesHeading>(find.byType(DevicesHeading)).count,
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
    expect(find.text('0'), findsOneWidget);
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
}
