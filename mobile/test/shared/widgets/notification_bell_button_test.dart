import 'package:app/app/router/app_routes.dart';
import 'package:app/shared/widgets/notification_bell_button.dart';
import 'package:app/shared/widgets/notifications_sheet.dart';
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
}
