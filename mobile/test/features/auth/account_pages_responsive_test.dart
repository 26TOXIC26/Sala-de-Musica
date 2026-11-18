import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/data/pending_verification.dart';
import 'package:app/features/auth/account_page_frame.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';
import '../../helpers/pending_verification_override.dart';
import '../../helpers/pump_app.dart';

const _email = 'maya@studio.cc';

class _Page {
  const _Page(
    this.title,
    this.location,
    this.phoneTopGap, {
    this.counts = false,
  });

  final String title;
  final String location;
  final double phoneTopGap;

  final bool counts;
}

final _pages = [
  const _Page('Log in', AppRoutes.login, 44),
  const _Page('Create account', AppRoutes.register, 32),
  const _Page('Forgot password', AppRoutes.forgotPassword, 60),
  const _Page('Reset password', AppRoutes.resetPassword, 48),
  _Page('Verify email', AppRoutes.verifyEmailFor(_email), 60, counts: true),
  const _Page('Password updated', AppRoutes.passwordUpdated, 160),
];

const _wideWindows = [
  Size(768, 1024),
  Size(1024, 768),
  Size(1440, 900),
  Size(1920, 1080),
];

Future<void> _open(WidgetTester tester, _Page page, Size window) async {
  await pumpApp(
    tester,
    location: page.location,
    window: window,
    overrides: [
      pendingVerification(
        const PendingVerification(email: _email, waitToken: 'secret'),
      ),
    ],
    settle: !page.counts,
    settleTime: Duration.zero,
  );
}

Rect _content(WidgetTester tester) {
  final frame = tester.widget<AccountPageFrame>(find.byType(AccountPageFrame));
  return tester.getRect(find.byWidget(frame.child));
}

Finder get _scrollView => find.byType(SingleChildScrollView);

Finder get _barInScrollView =>
    find.descendant(of: _scrollView, matching: find.byType(AppTopBar));

String _name(Size window) =>
    '${window.width.toInt()} x ${window.height.toInt()}';

void main() {
  setUpAll(loadAppFonts);

  for (final page in _pages) {
    group(page.title, () {
      testWidgets('a phone of 320 x 568: the Figma frame', (tester) async {
        await _open(tester, page, const Size(320, 568));

        final content = _content(tester);
        expect(content.left, 20);
        expect(content.width, 320 - 2 * 20);
        expect(content.top, 64 + page.phoneTopGap);
        expect(_barInScrollView, findsNothing);
        expect(tester.getTopLeft(find.byTooltip('Back')).dx, 20);
        expect(tester.takeException(), isNull);
      });

      for (final window in _wideWindows) {
        testWidgets('${_name(window)}: a column of 400 in the middle, in the '
            'upper third of the room', (tester) async {
          await _open(tester, page, window);

          final content = _content(tester);
          expect(content.width, AppLayout.accountMaxWidth);
          expect(content.left, (window.width - AppLayout.accountMaxWidth) / 2);
          expect(tester.getTopLeft(find.byTooltip('Back')).dx, content.left);
          expect(
            tester.getCenter(find.text(page.title).first).dx,
            window.width / 2,
          );

          expect(_scrollView, findsOneWidget);
          expect(_barInScrollView, findsNothing);
          final room = tester.getRect(_scrollView);
          expect(room, Rect.fromLTRB(0, 64, window.width, window.height));

          const gap = AccountPageFrame.bottomGap;
          final free = room.height - 2 * gap - content.height;
          if (free > 0) {
            expect(content.top - room.top - gap, closeTo(free / 3, 0.01));
          } else {
            expect(content.top, room.top + gap);
          }
          expect(tester.takeException(), isNull);
        });
      }

      for (final window in const [Size(844, 390), Size(640, 360)]) {
        testWidgets('a phone held sideways (${_name(window)}): the bar scrolls '
            'with the column, 16 above it; a scroll reaches the button', (
          tester,
        ) async {
          await _open(tester, page, window);

          final content = _content(tester);
          expect(content.width, AppLayout.accountMaxWidth);
          expect(content.left, (window.width - AppLayout.accountMaxWidth) / 2);
          expect(_scrollView, findsOneWidget);
          expect(_barInScrollView, findsOneWidget);
          final bar = tester.getRect(find.byType(AppTopBar));
          expect(bar, Rect.fromLTWH(0, 0, window.width, 64));
          expect(content.top, bar.bottom + AccountPageFrame.shortGap);
          expect(tester.getTopLeft(find.byTooltip('Back')).dx, content.left);

          final button = find.byType(PrimaryButton);
          if (button.evaluate().isNotEmpty) {
            await tester.ensureVisible(button.first);
            await tester.pump(const Duration(milliseconds: 300));
            final box = tester.getRect(button.first);
            expect(box.top, greaterThanOrEqualTo(0));
            expect(box.bottom, lessThanOrEqualTo(window.height));
          }
          expect(tester.takeException(), isNull);
        });
      }
    });
  }

  testWidgets('Log in at 1024 x 768 with the keyboard open: the layout of a '
      'high window stays (the bar at the top, the column of 400 in the '
      'middle), and the room under the bar gets lower', (tester) async {
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await _open(tester, _pages.first, const Size(1024, 768));

    final bar = tester.getRect(find.byType(AppTopBar));
    expect(bar, const Rect.fromLTWH(0, 0, 1024, 64));
    expect(_barInScrollView, findsNothing);
    expect(
      tester.getRect(_scrollView),
      const Rect.fromLTRB(0, 64, 1024, 768 - 300),
    );
    final content = _content(tester);
    expect(content.width, AppLayout.accountMaxWidth);
    expect(content.left, (1024 - AppLayout.accountMaxWidth) / 2);
    expect(content.top, 64 + AccountPageFrame.bottomGap);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Log in on a phone held sideways: a scroll brings the button up, '
      'and the bar goes away with the page', (tester) async {
    await _open(tester, _pages.first, const Size(844, 390));

    await tester.drag(_scrollView, const Offset(0, -300));
    await tester.pumpAndSettle();

    expect(tester.getRect(find.byType(AppTopBar)).bottom, lessThan(0));
    final button = tester.getRect(find.byType(PrimaryButton));
    expect(button.top, greaterThanOrEqualTo(0));
    expect(button.bottom, lessThanOrEqualTo(390));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Verify email on a narrow phone with big text: the waiting line '
      'goes on two lines, and nothing runs out of the screen', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, _pages[4], const Size(320, 568));

    final line = tester.getRect(find.text('Waiting for you to open the link…'));
    expect(line.right, lessThanOrEqualTo(320 - 20));
    expect(line.height, greaterThan(22 * 1.3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Log in at 1440 x 900: a banner keeps the column in the middle, '
      'at the same width', (tester) async {
    await pumpApp(
      tester,
      location: '${AppRoutes.login}?problem=wrong-password',
      window: const Size(1440, 900),
    );

    final content = _content(tester);
    expect(content.width, AppLayout.accountMaxWidth);
    expect(content.left, (1440 - AppLayout.accountMaxWidth) / 2);
    expect(tester.takeException(), isNull);
  });
}
