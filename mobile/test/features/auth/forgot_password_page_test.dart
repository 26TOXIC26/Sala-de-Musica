import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/auth/forgot_password_page.dart';
import 'package:app/features/auth/login_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_http_adapter.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Forgot password page (mini phase 1.15, the look). The numbers come from
// the 2 frames of Figma: "Forgot password" `17:48774` and "Forgot password
// (sent)" `17:48795`. Both are 390 x 844, and the content starts under the top
// bar (64 pixels) and 60 pixels of space, with 28 pixels between the groups.
// What the page does is tested in `forgot_password_live_test.dart`.

Finder get _title => find.text('Forgot your password?', findRichText: true);
Finder get _copy =>
    find.text('Enter your email and we will send you a reset code.');
Finder get _link => find.text('I already have a code');

/// Opens the page in a window of 390 x 844.
Future<GoRouter> _openForgot(
  WidgetTester tester, {
  FakeHttpAdapter? adapter,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  return pumpApp(
    tester,
    location: AppRoutes.forgotPassword,
    adapter: adapter ?? FakeHttpAdapter.answers(200, '{"message": "ok"}'),
  );
}

/// Writes the email of the Figma frame and sends it: the page is now in the
/// "sent" look.
Future<void> _send(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField), 'maya@studio.cc');
  await tester.pump();
  await tester.tap(find.byType(PrimaryButton));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

/// Checks the box of a widget. A number that is `null` is not checked.
void _expectBox(
  String name,
  Rect box, {
  double? left,
  double? top,
  double? width,
  double? height,
}) {
  if (left != null) {
    expect(box.left, closeTo(left, 0.01), reason: '$name: left');
  }
  if (top != null) {
    expect(box.top, closeTo(top, 0.01), reason: '$name: top');
  }
  if (width != null) {
    expect(box.width, closeTo(width, 0.01), reason: '$name: width');
  }
  if (height != null) {
    expect(box.height, closeTo(height, 0.01), reason: '$name: height');
  }
}

void main() {
  setUpAll(loadAppFonts);

  group('the form (Figma 17:48774)', () {
    testWidgets('the top bar says Forgot password, with a back arrow', (
      tester,
    ) async {
      await _openForgot(tester);

      expect(find.text('Forgot password'), findsOneWidget);
      expect(find.text('SALA DE MUSICA'), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);
    });

    testWidgets('every part is where Figma puts it', (tester) async {
      await _openForgot(tester);

      _expectBox(
        'title',
        tester.getRect(_title),
        left: 20,
        top: 124,
        height: 36,
      );
      _expectBox('copy', tester.getRect(_copy), left: 20, top: 170, height: 22);
      _expectBox(
        'email field',
        tester.getRect(find.byType(AppTextField)),
        left: 20,
        top: 220,
        width: 350,
        height: 72,
      );
      _expectBox(
        'big button',
        tester.getRect(find.byType(PrimaryButton)),
        left: 20,
        top: 320,
        width: 350,
        height: 52,
      );
    });

    testWidgets('there is no banner and no link before the first send', (
      tester,
    ) async {
      await _openForgot(tester);

      expect(find.byType(AppBanner), findsNothing);
      expect(_link, findsNothing);
    });

    testWidgets('the title has the word "password?" in italic and cyan', (
      tester,
    ) async {
      await _openForgot(tester);

      final text = tester.widget<RichText>(
        find.descendant(
          of: find.byType(ForgotPasswordPage),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is RichText &&
                widget.text.toPlainText() == 'Forgot your password?',
          ),
        ),
      );
      final spans = <TextSpan>[];
      text.text.visitChildren((span) {
        if (span is TextSpan && span.text != null) spans.add(span);
        return true;
      });
      expect(spans.map((span) => span.text), ['Forgot your ', 'password?']);
      // The first part uses the style of the whole text (Title/28), the last
      // word is in italic and cyan.
      final accent = spans.last.style!;
      expect(accent.fontStyle, FontStyle.italic);
      expect(accent.color, AppColors.actionPrimary);
      expect(accent.fontFamily, AppText.titleFont);
    });

    testWidgets('the copy is soft (Body/14/Regular)', (tester) async {
      await _openForgot(tester);

      final style = tester.widget<Text>(_copy).style!;
      expect(style.fontSize, 14);
      expect(style.fontWeight, FontWeight.w400);
      expect(style.color, AppColors.textSoft);
    });

    testWidgets('the field is "Email" with the hint of the design', (
      tester,
    ) async {
      await _openForgot(tester);

      final field = tester.widget<AppTextField>(find.byType(AppTextField));
      expect(field.label, 'Email');
      expect(field.hintText, 'you@example.com');
      expect(field.keyboardType, TextInputType.emailAddress);
      expect(field.isPassword, isFalse);
    });

    testWidgets('the big button says "Send reset code", and is pale until the '
        'email looks like an email', (tester) async {
      await _openForgot(tester);

      expect(find.text('Send reset code'), findsOneWidget);
      // Figma draws only the active button. A button that works with an empty
      // field would be a lie, so it is pale until the email is fine.
      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
        isNull,
      );

      await tester.enterText(find.byType(TextField), 'maya');
      await tester.pump();
      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
        isNull,
      );

      await tester.enterText(find.byType(TextField), 'maya@studio.cc');
      await tester.pump();
      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
        isNotNull,
      );
    });
  });

  group('after the send (Figma 17:48795)', () {
    testWidgets('every part is where Figma puts it', (tester) async {
      await _openForgot(tester);
      await _send(tester);

      _expectBox(
        'title',
        tester.getRect(_title),
        left: 20,
        top: 124,
        height: 36,
      );
      _expectBox('copy', tester.getRect(_copy), left: 20, top: 170, height: 22);
      _expectBox(
        'banner',
        tester.getRect(find.byType(AppBanner)),
        left: 20,
        top: 220,
        width: 350,
        height: 42,
      );
      _expectBox(
        'email field',
        tester.getRect(find.byType(AppTextField)),
        left: 20,
        top: 290,
        width: 350,
        height: 72,
      );
      _expectBox(
        'big button',
        tester.getRect(find.byType(PrimaryButton)),
        left: 20,
        top: 390,
        width: 350,
        height: 52,
      );
      final link = tester.getRect(_link);
      expect(link.top, closeTo(470, 0.01), reason: 'link: top');
      expect(link.height, closeTo(18, 0.01), reason: 'link: height');
      expect(link.center.dx, closeTo(195, 0.01), reason: 'link: in the middle');
    });

    testWidgets(
      'the banner is the green one, with the sentence of the design',
      (tester) async {
        await _openForgot(tester);
        await _send(tester);

        final banner = tester.widget<AppBanner>(find.byType(AppBanner));
        expect(banner.kind, AppBannerKind.success);
        expect(banner.message, 'If this email exists, a reset code was sent.');
      },
    );

    testWidgets('the field keeps the email, and the link is cyan and Medium', (
      tester,
    ) async {
      await _openForgot(tester);
      await _send(tester);

      expect(find.text('maya@studio.cc'), findsOneWidget);
      final link = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'I already have a code'),
      );
      final text = link.style!.textStyle!.resolve({})!;
      expect(link.style!.foregroundColor!.resolve({}), AppColors.actionPrimary);
      expect(text.fontWeight, FontWeight.w500);
      expect(text.fontSize, 12);
    });
  });

  testWidgets('the back arrow goes to the Log in page', (tester) async {
    final router = await _openForgot(tester);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
  });
}
