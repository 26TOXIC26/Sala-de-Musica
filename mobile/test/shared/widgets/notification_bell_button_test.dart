import 'package:app/app/router/app_routes.dart';
import 'package:app/shared/widgets/app_side_navigation.dart';
import 'package:app/shared/widgets/notification_bell_button.dart';
import 'package:app/shared/widgets/notifications_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('NotificationBellButton shows bell icon and opens sheet on tap', (
    tester,
  ) async {
    final backend = FakeAuthBackend()
      ..validAccess = fakeLogin.accessToken
      ..validRefresh = fakeLogin.refreshToken;
    await pumpApp(tester, location: AppRoutes.home, adapter: backend.adapter);

    expect(find.byType(NotificationBellButton), findsOneWidget);

    await tester.tap(find.byType(NotificationBellButton));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsSheet), findsOneWidget);
  });

  // Bonus VI.1: the sheet covers the whole window, and a computer shows it as a
  // window in the middle of the screen.
  for (final (window, dialog) in const [
    (Size(390, 844), false),
    (Size(768, 1024), false),
    (Size(1440, 900), true),
  ]) {
    testWidgets('${window.width.toInt()} x ${window.height.toInt()}: the '
        'notifications open over the whole window'
        '${dialog ? ', in the middle' : ', at the bottom'}', (tester) async {
      final backend = FakeAuthBackend()
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken;
      await pumpApp(
        tester,
        location: AppRoutes.home,
        adapter: backend.adapter,
        window: window,
      );

      await tester.tap(find.byType(NotificationBellButton));
      await tester.pumpAndSettle();

      expect(find.byType(NotificationsSheet), findsOneWidget);
      expect(find.byType(Dialog), dialog ? findsOneWidget : findsNothing);
      expect(find.byType(BottomSheet), dialog ? findsNothing : findsOneWidget);
      // Over the side bar too: its tabs cannot be tapped behind the dimmed layer.
      if (window.width >= 600) {
        expect(
          find
              .descendant(
                of: find.byType(AppSideNavigation),
                matching: find.text('Events'),
              )
              .hitTestable(),
          findsNothing,
        );
      }
      final sheet = tester.getRect(find.byType(NotificationsSheet));
      expect(sheet.center.dx, closeTo(window.width / 2, 1));
    });
  }
}
