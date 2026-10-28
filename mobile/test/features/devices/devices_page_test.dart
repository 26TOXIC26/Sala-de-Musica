import 'package:app/app/router/app_routes.dart';
import 'package:app/features/devices/delegate_row.dart';
import 'package:app/features/devices/device_card.dart';
import 'package:app/features/devices/devices_buttons.dart';
import 'package:app/features/devices/devices_intro.dart';
import 'package:app/features/devices/devices_page.dart';
import 'package:app/features/people/other_profile_page.dart';
import 'package:app/features/profile/my_avatar.dart';
import 'package:app/features/profile/private_vault_card.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/shared/widgets/back_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The devices page (mini phase 7.3), in the whole app. The places come from the Figma
// frame "Delegated Music Control & Devices" (`1:2360`, 390 x 878).

String _path(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.path;

Future<GoRouter> _open(
  WidgetTester tester, {
  String location = AppRoutes.devices,
  double height = 878,
}) async {
  tester.view.physicalSize = Size(390, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  return pumpApp(
    tester,
    location: location,
    signedIn: true,
    adapter: backend.adapter,
  );
}

void _rect(WidgetTester tester, Finder finder, Rect rect) {
  final actual = tester.getRect(finder);
  expect(actual.left, closeTo(rect.left, 0.01), reason: 'left');
  expect(actual.top, closeTo(rect.top, 0.01), reason: 'top');
  expect(actual.width, closeTo(rect.width, 0.01), reason: 'width');
  expect(actual.height, closeTo(rect.height, 0.01), reason: 'height');
}

Finder get _scroll => find.descendant(
  of: find.byType(DevicesPage),
  matching: find.byType(Scrollable),
);

void main() {
  setUpAll(loadAppFonts);

  testWidgets(
    '/profile/devices opens the devices page, not the page of a user',
    (tester) async {
      final router = await _open(tester);

      expect(find.byType(DevicesPage), findsOneWidget);
      expect(find.byType(OtherProfilePage), findsNothing);
      expect(_path(router), '/profile/devices');
      final bar = tester.widget<BackTopBar>(find.byType(BackTopBar));
      expect(bar.title, 'Delegated Audio Devices');
      expect(bar.trailing, isA<MyAvatar>());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the parts are at the places of Figma, and the page is 878 high',
    (tester) async {
      await _open(tester);

      _rect(
        tester,
        find.byType(BackTopBar),
        const Rect.fromLTWH(0, 0, 390, 64),
      );
      _rect(
        tester,
        find.byType(DevicesIntro),
        const Rect.fromLTWH(0, 64, 390, 132),
      );
      _rect(
        tester,
        find.byType(DevicesHeading),
        const Rect.fromLTWH(20, 204, 350, 20),
      );
      final cards = find.byType(DeviceCard);
      expect(cards, findsNWidgets(3));
      _rect(tester, cards.at(0), const Rect.fromLTWH(20, 240, 350, 166));
      _rect(tester, cards.at(1), const Rect.fromLTWH(20, 422, 350, 156));
      _rect(tester, cards.at(2), const Rect.fromLTWH(20, 594, 350, 98));
      _rect(
        tester,
        find.byType(DevicesSafetyNote),
        const Rect.fromLTWH(0, 692, 390, 146),
      );
      // 40 under the note: the page ends at 878, so a screen of 878 does not scroll.
      expect(
        tester.state<ScrollableState>(_scroll).position.maxScrollExtent,
        0,
      );
    },
  );

  testWidgets('the devices of Figma, with the words of the app', (
    tester,
  ) async {
    await _open(tester);

    final looks = tester
        .widgetList<DeviceCard>(find.byType(DeviceCard))
        .map((card) => (card.look, card.name))
        .toList();
    expect(looks, const [
      (DeviceCardLook.shared, 'Living Room Sonos Arc'),
      (DeviceCardLook.host, 'Maya’s Studio Monitors'),
      (DeviceCardLook.standby, 'Kitchen HomePod'),
    ]);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Sara Chen (Delegated)'), findsOneWidget);
    expect(find.text('Full playback + song choice'), findsOneWidget);
    expect(find.text('This device'), findsOneWidget);
    expect(find.byType(DelegateRow), findsOneWidget);
    expect(find.byType(DelegateControlButton), findsOneWidget);
    expect(find.byType(RemoveDeviceButton), findsOneWidget);
    expect(find.text('Online'), findsNWidgets(2));
    expect(find.text('Standby'), findsOneWidget);
    for (final line in [
      'Connected · Playing Midnight City',
      'Controlled by You (Host)',
      'Last seen 3 days ago',
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    expect(
      tester.widget<DelegateRow>(find.byType(DelegateRow)).picture,
      const AssetImage('assets/images/devices_delegate_sample.jpg'),
    );
  });

  testWidgets('the page scrolls under the bar, which stays at the top', (
    tester,
  ) async {
    await _open(tester, height: 600);

    expect(
      tester.state<ScrollableState>(_scroll).position.maxScrollExtent,
      278,
    );
    await tester.drag(_scroll, const Offset(0, -200));
    await tester.pumpAndSettle();

    expect(tester.getRect(find.byType(BackTopBar)).top, 0);
    expect(tester.getRect(find.byType(DevicesIntro)).top, 64 - 200);
    // The bar is drawn over the page.
    final stack = tester.widget<Stack>(
      find
          .descendant(
            of: find.byType(DevicesPage),
            matching: find.byType(Stack),
          )
          .first,
    );
    expect(stack.children.last, isA<Positioned>());
  });

  testWidgets('opened at its address, the arrow goes to Profile', (
    tester,
  ) async {
    final router = await _open(tester);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(ProfilePage), findsOneWidget);
    expect(_path(router), AppRoutes.profile);
  });

  testWidgets('Manage Delegated Control of the Profile tab opens the page, and '
      'the arrow comes back', (tester) async {
    final router = await _open(
      tester,
      location: AppRoutes.profile,
      height: 3000,
    );

    expect(find.byType(ManageDevicesLink), findsOneWidget);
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
