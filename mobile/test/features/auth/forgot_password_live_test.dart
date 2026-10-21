import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/features/auth/forgot_password_page.dart';
import 'package:app/features/auth/reset_password_page.dart';
import 'package:app/features/auth/login_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// What the Forgot password page does (mini phase 1.15): it asks the backend for
// the email with the reset code, and always says the same thing. The look is
// tested in `forgot_password_page_test.dart`.

// What the real backend answers (it is always 200 for a good address, even for
// an email that has no account: nobody can find out who has an account).
const _sent =
    '{"message": "If that email exists, a password reset link has been sent."}';
const _notAnEmail = '{"email": ["Enter a valid email address."]}';

const _sentBanner = 'If this email exists, a reset code was sent.';

Finder get _emailBox => find.byType(TextField);
Finder get _link => find.text('I already have a code');
Finder get _banner => find.byType(AppBanner);

/// A fake backend that waits until the test says "answer now".
({FakeHttpAdapter adapter, Completer<void> answerNow}) _slowBackend() {
  final answerNow = Completer<void>();
  final adapter = FakeHttpAdapter((options) async {
    await answerNow.future;
    return jsonAnswer(_sent, 200);
  });
  return (adapter: adapter, answerNow: answerNow);
}

Future<GoRouter> _openForgot(
  WidgetTester tester,
  FakeHttpAdapter adapter,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  return pumpApp(tester, location: AppRoutes.forgotPassword, adapter: adapter);
}

/// Taps the big button and lets a few frames pass (not for ever: a spinner never
/// stops).
Future<void> _tapSend(WidgetTester tester) async {
  await tester.tap(find.byType(PrimaryButton));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

PrimaryButton _bigButton(WidgetTester tester) {
  return tester.widget<PrimaryButton>(find.byType(PrimaryButton));
}

void main() {
  setUpAll(loadAppFonts);

  group('a good send', () {
    testWidgets('sends the email without spaces and in lower case to '
        'POST auth/forgot-password/', (tester) async {
      final adapter = FakeHttpAdapter.answers(200, _sent);
      await _openForgot(tester, adapter);

      // The spaces and the capital letters are on purpose.
      await tester.enterText(_emailBox, '  Alice@42.FR ');
      await tester.pump();
      await _tapSend(tester);

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, 'auth/forgot-password/');
      expect(request.data, {'email': 'alice@42.fr'});
    });

    testWidgets('shows the green banner and the link, and keeps the email', (
      tester,
    ) async {
      await _openForgot(tester, FakeHttpAdapter.answers(200, _sent));
      await tester.enterText(_emailBox, 'alice@42.fr');
      await tester.pump();

      await _tapSend(tester);
      await tester.pumpAndSettle();

      final banner = tester.widget<AppBanner>(_banner);
      expect(banner.kind, AppBannerKind.success);
      expect(banner.message, _sentBanner);
      expect(_link, findsOneWidget);
      expect(find.text('alice@42.fr'), findsOneWidget);
      // The user can send again.
      expect(_bigButton(tester).onPressed, isNotNull);
    });

    testWidgets('says the same for any answer 200: the page does not read it', (
      tester,
    ) async {
      // The backend says the same for an email that has no account. Even if
      // the body were something else, the page must not tell the difference.
      await _openForgot(tester, FakeHttpAdapter.answers(200, '{}'));
      await tester.enterText(_emailBox, 'nobody@nowhere.cc');
      await tester.pump();

      await _tapSend(tester);
      await tester.pumpAndSettle();

      expect(tester.widget<AppBanner>(_banner).message, _sentBanner);
    });

    testWidgets('the done key sends it, but only when the email is fine', (
      tester,
    ) async {
      final adapter = FakeHttpAdapter.answers(200, _sent);
      await _openForgot(tester, adapter);

      await tester.enterText(_emailBox, 'abc');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      // A request takes a few frames to reach the fake network: wait for them,
      // or a request that was sent could not be seen yet.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(adapter.requests, isEmpty);

      await tester.enterText(_emailBox, 'alice@42.fr');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(adapter.requests, hasLength(1));
    });

    testWidgets('a second send asks the backend again', (tester) async {
      final adapter = FakeHttpAdapter.answers(200, _sent);
      await _openForgot(tester, adapter);
      await tester.enterText(_emailBox, 'alice@42.fr');
      await tester.pump();

      await _tapSend(tester);
      await tester.pumpAndSettle();
      await _tapSend(tester);
      await tester.pumpAndSettle();

      expect(adapter.requests, hasLength(2));
      expect(_banner, findsOneWidget);
    });

    testWidgets('a change in the field ends the banner, and keeps the link', (
      tester,
    ) async {
      await _openForgot(tester, FakeHttpAdapter.answers(200, _sent));
      await tester.enterText(_emailBox, 'alice@42.fr');
      await tester.pump();
      await _tapSend(tester);
      await tester.pumpAndSettle();
      expect(_banner, findsOneWidget);

      // The banner talks about the old email.
      await tester.enterText(_emailBox, 'bob@42.fr');
      await tester.pump();

      expect(_banner, findsNothing);
      expect(_link, findsOneWidget);
    });
  });

  group('the link "I already have a code"', () {
    testWidgets('opens the Reset password page', (tester) async {
      final router = await _openForgot(
        tester,
        FakeHttpAdapter.answers(200, _sent),
      );
      await tester.enterText(_emailBox, 'alice@42.fr');
      await tester.pump();
      await _tapSend(tester);
      await tester.pumpAndSettle();

      await tester.tap(_link);
      await tester.pumpAndSettle();

      expect(find.byType(ResetPasswordPage), findsOneWidget);
      expect(find.byType(ForgotPasswordPage), findsNothing);
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.resetPassword,
      );
    });
  });

  group('the checks on the phone', () {
    testWidgets('an email that does not look like an email is not sent', (
      tester,
    ) async {
      final adapter = FakeHttpAdapter.answers(200, _sent);
      await _openForgot(tester, adapter);

      await tester.enterText(_emailBox, 'maya@studio');
      await tester.pump();

      expect(_bigButton(tester).onPressed, isNull);
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();
      expect(adapter.requests, isEmpty);
    });

    testWidgets('the message shows when the user leaves the field, not '
        'before', (tester) async {
      await _openForgot(tester, FakeHttpAdapter.answers(200, _sent));

      await tester.enterText(_emailBox, 'abc');
      await tester.pump();
      expect(find.text('This is not a valid email address.'), findsNothing);

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('This is not a valid email address.'), findsOneWidget);
    });
  });

  group('while the backend works', () {
    testWidgets('a spinner on the button, a pale field, and one request only', (
      tester,
    ) async {
      final backend = _slowBackend();
      await _openForgot(tester, backend.adapter);
      await tester.enterText(_emailBox, 'alice@42.fr');
      await tester.pump();

      await _tapSend(tester);

      expect(_bigButton(tester).isLoading, isTrue);
      expect(
        tester.widget<AppTextField>(find.byType(AppTextField)).enabled,
        isFalse,
      );
      // A second tap, and the keyboard, send nothing more. (The button ignores
      // taps by itself while it works, so we also call what the keyboard calls.)
      await tester.tap(find.byType(PrimaryButton), warnIfMissed: false);
      _bigButton(tester).onPressed!();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(backend.adapter.requests, hasLength(1));

      backend.answerNow.complete();
      await tester.pumpAndSettle();
      expect(_bigButton(tester).isLoading, isFalse);
      expect(tester.widget<AppBanner>(_banner).message, _sentBanner);
    });

    testWidgets('leaving the page before the answer does not break anything', (
      tester,
    ) async {
      final backend = _slowBackend();
      final router = await _openForgot(tester, backend.adapter);
      await tester.enterText(_emailBox, 'alice@42.fr');
      await tester.pump();
      await _tapSend(tester);

      router.go(AppRoutes.login);
      await tester.pump();
      backend.answerNow.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);
      expect(find.byType(LoginPage), findsOneWidget);
    });
  });

  group('the backend says no', () {
    testWidgets('an address that it does not accept (400): its message shows '
        'under the field, and there is no banner', (tester) async {
      // The phone is a bit more open than the backend: `maya@studio..cc` looks
      // fine here (see `field_rules_test.dart`).
      await _openForgot(tester, FakeHttpAdapter.answers(400, _notAnEmail));
      await tester.enterText(_emailBox, 'maya@studio..cc');
      await tester.pump();

      await _tapSend(tester);
      await tester.pumpAndSettle();

      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(_banner, findsNothing);
      expect(_link, findsNothing);

      // The message goes away when the user writes again.
      await tester.enterText(_emailBox, 'maya@studio.cc');
      await tester.pump();
      expect(find.text('Enter a valid email address.'), findsNothing);
    });

    testWidgets('no network: an error banner, no link', (tester) async {
      await _openForgot(tester, FakeHttpAdapter.down());
      await tester.enterText(_emailBox, 'alice@42.fr');
      await tester.pump();

      await _tapSend(tester);
      await tester.pumpAndSettle();

      final banner = tester.widget<AppBanner>(_banner);
      expect(banner.kind, AppBannerKind.error);
      expect(banner.message, startsWith("Can't reach the server"));
      expect(_link, findsNothing);
      // The user can try again.
      expect(_bigButton(tester).onPressed, isNotNull);
      expect(_bigButton(tester).isLoading, isFalse);
    });

    testWidgets('too many tries (429): an error banner with the sentence of '
        'the app, no link', (tester) async {
      await _openForgot(
        tester,
        FakeHttpAdapter.answers(
          429,
          '{"detail": "Request was throttled. Expected available in 60 seconds."}',
        ),
      );
      await tester.enterText(_emailBox, 'alice@42.fr');
      await tester.pump();

      await _tapSend(tester);
      await tester.pumpAndSettle();

      final banner = tester.widget<AppBanner>(_banner);
      expect(banner.kind, AppBannerKind.error);
      expect(banner.message, 'Too many tries. Wait a minute.');
      expect(_link, findsNothing);
      // The user can try again.
      expect(_bigButton(tester).onPressed, isNotNull);
      expect(_bigButton(tester).isLoading, isFalse);
    });

    testWidgets('a crash of the backend (500): an error banner with the '
        'sentence of the app', (tester) async {
      await _openForgot(
        tester,
        FakeHttpAdapter.answers(
          500,
          '<h1>Server Error (500)</h1>',
          'text/html',
        ),
      );
      await tester.enterText(_emailBox, 'alice@42.fr');
      await tester.pump();

      await _tapSend(tester);
      await tester.pumpAndSettle();

      final banner = tester.widget<AppBanner>(_banner);
      expect(banner.kind, AppBannerKind.error);
      expect(
        banner.message,
        'The server has a problem. Try again in a moment.',
      );
      expect(banner.message, isNot(contains('Server Error')));
    });

    testWidgets('a good send after a problem removes the error banner', (
      tester,
    ) async {
      var up = false;
      final adapter = FakeHttpAdapter((options) async {
        if (!up) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'The server is off (a fake, for the test).',
          );
        }
        return jsonAnswer(_sent, 200);
      });
      await _openForgot(tester, adapter);
      await tester.enterText(_emailBox, 'alice@42.fr');
      await tester.pump();
      await _tapSend(tester);
      await tester.pumpAndSettle();
      expect(tester.widget<AppBanner>(_banner).kind, AppBannerKind.error);

      up = true;
      await _tapSend(tester);
      await tester.pumpAndSettle();

      expect(_banner, findsOneWidget);
      expect(tester.widget<AppBanner>(_banner).kind, AppBannerKind.success);
    });
  });
}
