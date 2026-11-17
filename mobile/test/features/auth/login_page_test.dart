import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/auth/forgot_password_page.dart';
import 'package:app/features/auth/login_page.dart';
import 'package:app/features/auth/register_page.dart';
import 'package:app/features/welcome/welcome_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/labeled_divider.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/social_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Log in page (mini phase 1.11, the look). The numbers come from the 3
// frames of Figma: "Log in" `17:48605`, "wrong password" `17:48649` and "email
// not verified" `17:48697`. All 3 are 390 x 844, and the content starts under
// the top bar (64 pixels) and 44 pixels of space.

Finder get _title => find.text('Welcome back', findRichText: true);
Finder get _copy => find.text('New here? Create account', findRichText: true);
Finder get _forgot => find.text('Forgot password?');

/// Opens the Log in page in a window of 390 x 844. [problem] is the debug
/// address that shows a banner (`wrong-password` or `not-verified`).
Future<GoRouter> _openLogin(WidgetTester tester, {String? problem}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  return pumpApp(
    tester,
    location: problem == null
        ? AppRoutes.login
        : '${AppRoutes.login}?problem=$problem',
  );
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

/// Where every part of the page must be, for a banner of [bannerHeight] (0 for
/// no banner). The numbers of Figma, plus 64 for the top bar.
void _expectLayout(WidgetTester tester, {required double bannerHeight}) {
  // The banner takes its height and 24 pixels of space, when there is one.
  final shift = bannerHeight == 0 ? 0.0 : bannerHeight + 24;

  _expectBox('title', tester.getRect(_title), left: 20, top: 108, height: 36);
  if (bannerHeight != 0) {
    _expectBox(
      'banner',
      tester.getRect(find.byType(AppBanner)),
      left: 20,
      top: 168,
      width: 350,
      height: bannerHeight,
    );
  }
  final fields = find.byType(AppTextField);
  expect(fields, findsNWidgets(2));
  _expectBox(
    'email field',
    tester.getRect(fields.at(0)),
    left: 20,
    top: 168 + shift,
    width: 350,
    height: 72,
  );
  _expectBox(
    'password field',
    tester.getRect(fields.at(1)),
    left: 20,
    top: 256 + shift,
    width: 350,
    height: 72,
  );
  _expectBox(
    '"Forgot password?"',
    tester.getRect(_forgot),
    left: 20,
    top: 344 + shift,
    height: 18,
  );
  _expectBox(
    'big button',
    tester.getRect(find.byType(PrimaryButton)),
    left: 20,
    top: 386 + shift,
    width: 350,
    height: 52,
  );
  _expectBox(
    'divider',
    tester.getRect(find.byType(LabeledDivider)),
    left: 20,
    top: 462 + shift,
    width: 350,
    height: 15,
  );
  // Figma has two buttons of 169 pixels; ours is alone, so it has the whole
  // width.
  final social = find.byType(SocialButton);
  expect(social, findsOneWidget);
  _expectBox(
    'Google',
    tester.getRect(social),
    left: 20,
    top: 497 + shift,
    width: 350,
    height: 48,
  );
  _expectBox(
    '"New here?"',
    tester.getRect(_copy),
    left: 20,
    top: 569 + shift,
    width: 350,
    height: 18,
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('LoginProblem.fromAddressName', () {
    test('reads the two names of the debug address', () {
      expect(
        LoginProblem.fromAddressName('wrong-password'),
        LoginProblem.wrongPassword,
      );
      expect(
        LoginProblem.fromAddressName('not-verified'),
        LoginProblem.notVerified,
      );
    });

    test('anything else gives no problem', () {
      for (final name in [
        null,
        '',
        'wrongPassword',
        'nothing',
        'WRONG-PASSWORD',
      ]) {
        expect(LoginProblem.fromAddressName(name), isNull, reason: '$name');
      }
    });
  });

  group('the page of Figma "Log in" (no banner)', () {
    testWidgets('shows all the texts', (tester) async {
      await _openLogin(tester);

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('SALA DE MUSICA'), findsOneWidget);
      // "Log in" is the title of the top bar and the text of the big button.
      expect(find.text('Log in'), findsNWidgets(2));
      expect(_title, findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('you@example.com'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Enter your password'), findsOneWidget);
      expect(_forgot, findsOneWidget);
      expect(find.text('OR CONNECT WITH'), findsOneWidget);
      expect(find.text('Google'), findsOneWidget);
      // The design also has a Facebook button; we dropped it (decision D2).
      expect(find.text('Facebook'), findsNothing);
      expect(_copy, findsOneWidget);
      // A person who is not signed in has no profile.
      expect(find.byTooltip('Profile'), findsNothing);
      expect(find.byType(AppBanner), findsNothing);
    });

    testWidgets('every box is where Figma puts it (390 x 844)', (tester) async {
      await _openLogin(tester);

      _expectLayout(tester, bannerHeight: 0);
    });

    testWidgets('the 2 fields have no error line', (tester) async {
      await _openLogin(tester);

      for (final box in tester.widgetList<DecoratedBox>(
        find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.surfaceTextField,
        ),
      )) {
        expect((box.decoration as BoxDecoration).border, isNull);
      }
    });

    testWidgets('the title has the word "back" in italic and cyan', (
      tester,
    ) async {
      await _openLogin(tester);

      final text = tester.widget<Text>(
        find.ancestor(of: _title, matching: find.byType(Text)).first,
      );
      final pieces = (text.textSpan! as TextSpan).children!.cast<TextSpan>();
      expect(pieces.map((s) => s.text), ['Welcome ', 'back']);
      expect(pieces.last.style!.fontStyle, FontStyle.italic);
      expect(pieces.last.style!.fontFamily, AppText.titleFont);
      expect(pieces.last.style!.color, AppColors.actionPrimary);
    });

    testWidgets('the fields have the right keyboards', (tester) async {
      await _openLogin(tester);

      final boxes = find.byType(TextField);
      final email = tester.widget<TextField>(boxes.at(0));
      final password = tester.widget<TextField>(boxes.at(1));

      expect(email.keyboardType, TextInputType.emailAddress);
      expect(email.autocorrect, isFalse);
      expect(email.textInputAction, TextInputAction.next);
      expect(password.obscureText, isTrue); // hidden, and an eye shows it
      expect(find.bySemanticsLabel('Show password'), findsOneWidget);
      expect(password.textInputAction, TextInputAction.done);
    });

    testWidgets('the link "Forgot password?" is cyan, Medium, on the left', (
      tester,
    ) async {
      await _openLogin(tester);

      final button = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Forgot password?'),
      );
      expect(button.style!.foregroundColor!.resolve({}), AppColors.accentCyan);
      final text = button.style!.textStyle!.resolve({})!;
      expect(text.fontSize, 12);
      expect(text.fontWeight, FontWeight.w500);
      // On the left of the page, like in Figma (not in the middle).
      expect(tester.getRect(_forgot).left, 20);
    });

    testWidgets('on a short screen the page scrolls to the end', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await pumpApp(tester, location: AppRoutes.login);

      await tester.ensureVisible(_copy);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(tester.getRect(_copy).bottom, lessThanOrEqualTo(600));
    });
  });

  group('the page of Figma "wrong password"', () {
    testWidgets('has the error banner under the title', (tester) async {
      await _openLogin(tester, problem: 'wrong-password');

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.error);
      expect(banner.message, 'Wrong email or password.');
      expect(banner.linkLabel, isNull);
    });

    testWidgets('every box is where Figma puts it (390 x 844)', (tester) async {
      await _openLogin(tester, problem: 'wrong-password');

      _expectLayout(tester, bannerHeight: 42);
    });

    testWidgets('both fields have the error line, and no message', (
      tester,
    ) async {
      await _openLogin(tester, problem: 'wrong-password');

      final lines = tester
          .widgetList<DecoratedBox>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is DecoratedBox &&
                  widget.decoration is BoxDecoration &&
                  (widget.decoration as BoxDecoration).color ==
                      AppColors.surfaceTextField,
            ),
          )
          .map((box) => (box.decoration as BoxDecoration).border! as Border)
          .toList();

      expect(lines, hasLength(2));
      for (final line in lines) {
        expect(line.top.color, AppColors.textError);
        expect(line.top.width, 1.5);
      }
      // Only the banner says what is wrong: the text under the fields is not
      // there (each field is 72 high, see the layout test).
      expect(find.text('Wrong email or password.'), findsOneWidget);
    });
  });

  group('the page of Figma "email not verified"', () {
    testWidgets('has the warning banner with the link "Verify now"', (
      tester,
    ) async {
      await _openLogin(tester, problem: 'not-verified');

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.warning);
      expect(
        banner.message,
        'Your email is not verified yet. Check your inbox.',
      );
      expect(banner.linkLabel, 'Verify now');
    });

    testWidgets('every box is where Figma puts it (390 x 844)', (tester) async {
      await _openLogin(tester, problem: 'not-verified');

      _expectLayout(tester, bannerHeight: 66);
    });

    testWidgets('the fields are normal (no error line)', (tester) async {
      await _openLogin(tester, problem: 'not-verified');

      for (final box in tester.widgetList<DecoratedBox>(
        find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.surfaceTextField,
        ),
      )) {
        expect((box.decoration as BoxDecoration).border, isNull);
      }
    });
  });

  group('the debug address', () {
    testWidgets('an unknown problem shows no banner', (tester) async {
      await _openLogin(tester, problem: 'nothing');

      expect(find.byType(AppBanner), findsNothing);
      _expectLayout(tester, bannerHeight: 0);
    });
  });

  group('the links', () {
    testWidgets('"Create account" opens Register', (tester) async {
      final router = await _openLogin(tester);

      await tester.tapOnText(find.textRange.ofSubstring('Create account'));
      await tester.pumpAndSettle();

      expect(find.byType(RegisterPage), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.register,
      );
    });

    testWidgets('the back arrow goes to the Welcome page', (tester) async {
      final router = await _openLogin(tester);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(WelcomePage), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, AppRoutes.welcome);
    });

    testWidgets('The Google button looks active (see '
        '`social_login_pages_test`)', (tester) async {
      await _openLogin(tester, problem: 'not-verified');

      // (The big button waits for the values: see `login_live_test.dart`.)
      for (final button in tester.widgetList<SocialButton>(
        find.byType(SocialButton),
      )) {
        expect(button.onPressed, isNotNull, reason: button.provider.title);
        expect(button.isLoading, isFalse);
      }
    });

    testWidgets('the link "Forgot password?" opens the Forgot password page', (
      tester,
    ) async {
      final router = await _openLogin(tester);

      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();

      expect(find.byType(ForgotPasswordPage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.forgotPassword,
      );
    });
  });
}
