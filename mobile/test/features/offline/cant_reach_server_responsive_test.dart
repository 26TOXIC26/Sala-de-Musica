import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/features/auth/account_page_frame.dart';
import 'package:app/features/offline/cant_reach_server_page.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/secondary_button.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http_adapter.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/memory_token_store.dart';
import '../../helpers/pump_app.dart';

// The page *Can't reach the server* on every screen (bonus VI.1). It has the
// frame of the account pages without the bar: on a phone the Figma frame (210
// from the top); on a wider window a column of 400 in the middle, in the upper
// third of the window; on a low window (a phone held sideways) 16 from the top.

/// A user with a saved login, and a server that does not answer.
Future<void> _start(WidgetTester tester, Size window) async {
  await pumpApp(
    tester,
    location: AppRoutes.home,
    tokenStore: MemoryTokenStore(fakeLogin),
    adapter: FakeHttpAdapter.down(),
    window: window,
  );
  expect(find.byType(CantReachServerPage), findsOneWidget);
}

/// The box of the badge, the texts and the 2 buttons.
Rect _content(WidgetTester tester) {
  final frame = tester.widget<AccountPageFrame>(find.byType(AccountPageFrame));
  return tester.getRect(find.byWidget(frame.child));
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('a phone of 320 x 568: the Figma frame, 210 from the top', (
    tester,
  ) async {
    await _start(tester, const Size(320, 568));

    final content = _content(tester);
    expect(content.topLeft, const Offset(20, 210));
    expect(content.width, 320 - 2 * 20);
    expect(tester.takeException(), isNull);
  });

  for (final window in const [
    Size(768, 1024),
    Size(1024, 768),
    Size(1440, 900),
    Size(1920, 1080),
  ]) {
    testWidgets('${window.width.toInt()} x ${window.height.toInt()}: a column '
        'of 400 in the middle, in the upper third', (tester) async {
      await _start(tester, window);

      expect(find.byType(AppTopBar), findsNothing);
      final content = _content(tester);
      expect(content.width, AppLayout.accountMaxWidth);
      expect(content.left, (window.width - AppLayout.accountMaxWidth) / 2);
      for (final button in [
        find.byType(PrimaryButton),
        find.byType(SecondaryButton),
      ]) {
        expect(tester.getRect(button).width, AppLayout.accountMaxWidth);
      }
      // The scroll view keeps the whole window.
      expect(
        tester.getRect(find.byType(SingleChildScrollView)),
        Offset.zero & window,
      );
      // A third of the free room above, two thirds under it.
      const gap = AccountPageFrame.bottomGap;
      final free = window.height - 2 * gap - content.height;
      expect(content.top - gap, closeTo(free / 3, 0.01));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a phone held sideways (844 x 390): 16 from the top, and Try '
      'again on the screen', (tester) async {
    await _start(tester, const Size(844, 390));

    final content = _content(tester);
    expect(content.top, AccountPageFrame.shortGap);
    expect(content.width, AppLayout.accountMaxWidth);
    expect(content.left, (844 - AppLayout.accountMaxWidth) / 2);
    expect(
      tester.getRect(find.byType(PrimaryButton)).bottom,
      lessThanOrEqualTo(390),
    );
    expect(tester.takeException(), isNull);
  });
}
