import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/features/settings/linked_accounts_card.dart';
import 'package:app/features/settings/security_card.dart';
import 'package:app/shared/widgets/app_card.dart';
import 'package:app/shared/widgets/secondary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http_adapter.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Settings page on every size of window (bonus VI.1): a phone keeps Figma; a
// tablet and a phone held sideways have one form column of 560 in the middle; a big
// window has the Server card on the left and the other cards on the right, each
// column a form wide (560). And the narrow phone (320): the pill of a failed test
// goes under the button instead of out of the card.

Future<void> _open(WidgetTester tester, Size window) async {
  await pumpApp(
    tester,
    location: AppRoutes.settings,
    adapter: FakeHttpAdapter.down(),
    window: window,
  );
}

/// The Server card: the first card of the page.
Rect _server(WidgetTester tester) => tester.getRect(find.byType(AppCard).first);

Finder get _logOut => find.widgetWithText(SecondaryButton, 'Log out');

void main() {
  setUpAll(loadAppFonts);

  for (final window in [const Size(768, 1024), const Size(844, 390)]) {
    testWidgets('$window: one form column of 560 in the middle', (
      tester,
    ) async {
      await _open(tester, window);
      final left = (window.width - AppLayout.formMaxWidth) / 2;

      final server = _server(tester);
      expect((server.left, server.width), (left, AppLayout.formMaxWidth));
      final linked = tester.getRect(find.byType(LinkedAccountsCard));
      expect((linked.left, linked.width), (left, AppLayout.formMaxWidth));
      expect(linked.top, server.bottom + 16);
      final logOut = tester.getRect(_logOut);
      expect((logOut.left, logOut.width), (left, AppLayout.formMaxWidth));
      expect(tester.getRect(find.byTooltip('Back')).left, left);
      expect(tester.takeException(), isNull);
    });
  }

  for (final window in [
    const Size(1024, 768),
    const Size(1440, 900),
    const Size(1920, 1080),
  ]) {
    testWidgets('$window: the Server card on the left, the other cards and Log '
        'out on the right, each column at most a form wide', (tester) async {
      await _open(tester, window);
      final side = AppLayout.sideInset(
        window.width,
        maxWidth: 2 * AppLayout.formMaxWidth + AppLayout.columnGap,
      );
      final pane = (window.width - 2 * side - AppLayout.columnGap) / 2;
      expect(pane, lessThanOrEqualTo(AppLayout.formMaxWidth));

      final server = _server(tester);
      expect((server.left, server.width), (side, pane));
      final linked = tester.getRect(find.byType(LinkedAccountsCard));
      expect(linked.left, side + pane + AppLayout.columnGap);
      expect(linked.width, pane);
      expect(linked.top, server.top);
      expect(tester.getRect(find.byType(SecurityCard)).top, linked.bottom + 16);
      final logOut = tester.getRect(_logOut);
      expect((logOut.left, logOut.width), (linked.left, pane));
      expect(tester.getRect(find.byTooltip('Back')).left, side);
      expect(tester.takeException(), isNull);
    });
  }

  group('the pill of a failed test', () {
    testWidgets('320: under the button (nothing goes out of the card)', (
      tester,
    ) async {
      await _open(tester, const Size(320, 568));
      await tester.tap(find.text('Test connection'));
      await tester.pumpAndSettle();

      final button = tester.getRect(
        find.widgetWithText(SecondaryButton, 'Test connection'),
      );
      final pill = tester.getRect(find.text("Can't reach the server"));
      expect(pill.top, greaterThan(button.bottom));
      expect(pill.right, lessThanOrEqualTo(_server(tester).right - 16));
      expect(tester.takeException(), isNull);
    });

    testWidgets('390: on the right of the button, as in Figma', (tester) async {
      await _open(tester, const Size(390, 844));
      await tester.tap(find.text('Test connection'));
      await tester.pumpAndSettle();

      final button = tester.getRect(
        find.widgetWithText(SecondaryButton, 'Test connection'),
      );
      final pill = tester.getRect(find.text("Can't reach the server"));
      expect(pill.center.dy, closeTo(button.center.dy, 0.01));
      expect(pill.left, greaterThan(button.right));
      expect(tester.takeException(), isNull);
    });
  });
}
