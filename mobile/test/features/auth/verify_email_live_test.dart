import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/features/auth/register_page.dart';
import 'package:app/features/auth/verify_email_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_http_adapter.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/memory_token_store.dart';
import '../../helpers/pump_app.dart';

// What the Verify email page does (mini phase 1.10): it sends the code, signs
// the user in, shows the problems, and lets the user ask for a new email after
// a wait of 30 seconds. The look is tested in `verify_email_page_test.dart`.

const _email = 'maya@studio.cc';

// What the real backend answers to a good code.
const _verified = '''
{
  "message": "Email successfully verified.",
  "tokens": {"refresh": "refresh-token-1", "access": "access-token-1"},
  "user": {"id": "a3b3", "email": "maya@studio.cc", "display_name": "Maya",
           "avatar_url": null, "is_email_verified": true}
}
''';
const _sent =
    '{"message": "If an unverified account exists with that email, '
    'a verification link has been sent."}';

const _loggedIn = AuthSession(
  accessToken: 'access-token-1',
  refreshToken: 'refresh-token-1',
);

Finder get _codeBox => find.byType(TextField);
Finder get _resendLink => find.widgetWithText(TextButton, 'Resend email');

ResponseBody _json(String body, int status) {
  return ResponseBody.fromString(
    body,
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

/// A fake backend that answers the two calls of the page. By default the code
/// is good and the email is sent.
FakeHttpAdapter _backend({
  Future<ResponseBody> Function(RequestOptions options)? verify,
  Future<ResponseBody> Function(RequestOptions options)? resend,
}) {
  return FakeHttpAdapter((options) {
    if (options.path == 'auth/verify-email/') {
      return verify?.call(options) ?? Future.value(_json(_verified, 200));
    }
    if (options.path == 'auth/resend-verification/') {
      return resend?.call(options) ?? Future.value(_json(_sent, 200));
    }
    throw StateError('Unexpected call: ${options.path}');
  });
}

/// A fake backend that waits until the test says "answer now" (for the call
/// of [path]), and then gives [body].
({FakeHttpAdapter adapter, Completer<void> answerNow}) _slowBackend({
  String path = 'auth/verify-email/',
  String body = _verified,
}) {
  final answerNow = Completer<void>();
  final adapter = FakeHttpAdapter((options) async {
    if (options.path == path) await answerNow.future;
    return _json(options.path == path ? body : _sent, 200);
  });
  return (adapter: adapter, answerNow: answerNow);
}

/// Opens the Verify page in a window of 390 x 844. `settle: false` and no
/// waiting, because the page counts down: `pumpAndSettle` would wait for the end
/// of the 30 seconds.
Future<GoRouter> _openVerify(
  WidgetTester tester,
  FakeHttpAdapter adapter, {
  String? email = _email,
  MemoryTokenStore? store,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  return pumpApp(
    tester,
    location: email == null
        ? AppRoutes.verifyEmail
        : AppRoutes.verifyEmailFor(email),
    adapter: adapter,
    tokenStore: store,
    settle: false,
    settleTime: Duration.zero,
  );
}

/// Types a code in the field.
Future<void> _typeCode(WidgetTester tester, String code) async {
  await tester.enterText(_codeBox, code);
  await tester.pump();
}

/// Taps the big button and lets a few frames pass (not for ever: a spinner never
/// stops).
Future<void> _tapVerify(WidgetTester tester) async {
  await tester.tap(find.byType(PrimaryButton));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

PrimaryButton _bigButton(WidgetTester tester) {
  return tester.widget<PrimaryButton>(find.byType(PrimaryButton));
}

bool _linkIsActive(WidgetTester tester) {
  return tester.widget<TextButton>(_resendLink).onPressed != null;
}

String _address(GoRouter router) {
  return router.routeInformationProvider.value.uri.toString();
}

/// The calls that send the code. (Since 6.1 the Home page that opens after a good code asks
/// for the profile too, so the other calls are left out.)
Iterable<RequestOptions> _verifies(FakeHttpAdapter adapter) =>
    adapter.requests.where((request) => request.path == 'auth/verify-email/');

void main() {
  setUpAll(loadAppFonts);

  group('the big button', () {
    testWidgets('is pale until there is a code', (tester) async {
      await _openVerify(tester, _backend());
      expect(_bigButton(tester).onPressed, isNull);

      await _typeCode(tester, '   '); // only spaces: no code
      expect(_bigButton(tester).onPressed, isNull);

      await _typeCode(tester, 'Xk3-9fT_abc');
      expect(_bigButton(tester).onPressed, isNotNull);

      await _typeCode(tester, '');
      expect(_bigButton(tester).onPressed, isNull);
    });

    testWidgets('a tap on the pale button sends nothing', (tester) async {
      final adapter = _backend();
      await _openVerify(tester, adapter);

      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();

      expect(_verifies(adapter), isEmpty);
    });
  });

  group('a good code', () {
    testWidgets('is sent, saves the login and opens Home', (tester) async {
      final adapter = _backend();
      final store = MemoryTokenStore();
      final router = await _openVerify(tester, adapter, store: store);
      await _typeCode(tester, '  Xk3-9fT_abc  ');

      await _tapVerify(tester);
      await tester.pump(const Duration(milliseconds: 50));

      // What was sent: the code, without the spaces.
      final request = _verifies(adapter).single;
      expect(request.method, 'POST');
      expect(request.path, 'auth/verify-email/');
      expect(request.data, {'token': 'Xk3-9fT_abc'});
      // The user is signed in, and the login is saved on the phone.
      expect(store.session, _loggedIn);
      // And the app opens Home.
      expect(_address(router), AppRoutes.home);
      expect(find.byType(VerifyEmailPage), findsNothing);
      // Home opens and asks for the profile (since 6.1): let it finish.
      await tester.pumpAndSettle();
    });

    testWidgets('the key *done* sends it too', (tester) async {
      final adapter = _backend();
      final store = MemoryTokenStore();
      final router = await _openVerify(tester, adapter, store: store);
      await _typeCode(tester, 'Xk3-9fT_abc');

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(_verifies(adapter), hasLength(1));
      expect(store.session, _loggedIn);
      expect(_address(router), AppRoutes.home);
      // Home opens and asks for the profile (since 6.1): let it finish.
      await tester.pumpAndSettle();
    });

    testWidgets('the key *done* sends nothing when there is no code', (
      tester,
    ) async {
      final adapter = _backend();
      await _openVerify(tester, adapter);

      await tester.tap(_codeBox);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(_verifies(adapter), isEmpty);
    });

    testWidgets('an answer without the tokens is a problem, not a sign in', (
      tester,
    ) async {
      final adapter = _backend(
        verify: (_) async => _json('{"message": "ok"}', 200),
      );
      final store = MemoryTokenStore();
      await _openVerify(tester, adapter, store: store);
      await _typeCode(tester, 'Xk3-9fT_abc');

      await _tapVerify(tester);

      expect(store.session, isNull);
      expect(find.byType(VerifyEmailPage), findsOneWidget);
      expect(find.byType(AppBanner), findsOneWidget);
    });
  });

  group('while the backend works', () {
    testWidgets('the button shows a spinner, the field is pale, and a second '
        'tap sends nothing', (tester) async {
      final backend = _slowBackend();
      await _openVerify(tester, backend.adapter);
      await _typeCode(tester, 'Xk3-9fT_abc');

      await _tapVerify(tester);

      expect(
        find.descendant(
          of: find.byType(PrimaryButton),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(_codeBox).enabled, isFalse);

      await tester.tap(find.byType(PrimaryButton));
      await tester.pump(const Duration(milliseconds: 50));
      expect(_verifies(backend.adapter), hasLength(1));

      backend.answerNow.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(_verifies(backend.adapter), hasLength(1));
      // Home opens and asks for the profile (since 6.1): let it finish.
      await tester.pumpAndSettle();
    });

    testWidgets('two taps before the page is drawn again send the code once', (
      tester,
    ) async {
      final backend = _slowBackend();
      await _openVerify(tester, backend.adapter);
      await _typeCode(tester, 'Xk3-9fT_abc');

      await tester.tap(find.byType(PrimaryButton));
      await tester.tap(find.byType(PrimaryButton)); // no frame in between
      await tester.pump(const Duration(milliseconds: 50));

      expect(_verifies(backend.adapter), hasLength(1));

      backend.answerNow.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      // Home opens and asks for the profile (since 6.1): let it finish.
      await tester.pumpAndSettle();
    });

    testWidgets('leaving the page before the answer does not break anything', (
      tester,
    ) async {
      final backend = _slowBackend();
      final store = MemoryTokenStore();
      final router = await _openVerify(tester, backend.adapter, store: store);
      await _typeCode(tester, 'Xk3-9fT_abc');
      await _tapVerify(tester);

      // The user goes to Register, and then the answer comes.
      router.go(AppRoutes.register);
      await tester.pump();
      backend.answerNow.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);
      // The page is gone: it did not move the app to Home.
      expect(find.byType(RegisterPage), findsOneWidget);
      expect(_address(router), AppRoutes.register);
    });
  });

  group('a wrong code', () {
    testWidgets('the message of the backend shows under the field', (
      tester,
    ) async {
      final adapter = _backend(
        verify: (_) async =>
            _json('{"error": "Invalid verification token."}', 400),
      );
      final store = MemoryTokenStore();
      final router = await _openVerify(tester, adapter, store: store);
      await _typeCode(tester, 'not-a-code');

      await _tapVerify(tester);

      // We stay on the page, and nothing is saved.
      expect(find.byType(VerifyEmailPage), findsOneWidget);
      expect(_address(router), startsWith(AppRoutes.verifyEmail));
      expect(store.session, isNull);
      expect(find.text('Invalid verification token.'), findsOneWidget);
      // It is under the field, not in a banner.
      final message = tester.getRect(find.text('Invalid verification token.'));
      expect(message.top, greaterThan(tester.getRect(_codeBox).bottom));
      expect(find.byType(AppBanner), findsNothing);
      // The user can try again at once.
      expect(tester.widget<TextField>(_codeBox).enabled, isTrue);
      expect(_bigButton(tester).onPressed, isNotNull);
      expect(
        find.descendant(
          of: find.byType(PrimaryButton),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsNothing,
      );
    });

    testWidgets('an old code says so', (tester) async {
      final adapter = _backend(
        verify: (_) async =>
            _json('{"error": "Verification token has expired."}', 400),
      );
      await _openVerify(tester, adapter);
      await _typeCode(tester, 'old-code');

      await _tapVerify(tester);

      expect(find.text('Verification token has expired.'), findsOneWidget);
    });

    testWidgets('writing in the field removes the message', (tester) async {
      final adapter = _backend(
        verify: (_) async =>
            _json('{"error": "Invalid verification token."}', 400),
      );
      await _openVerify(tester, adapter);
      await _typeCode(tester, 'not-a-code');
      await _tapVerify(tester);
      expect(find.text('Invalid verification token.'), findsOneWidget);

      await _typeCode(tester, 'not-a-code-2');

      expect(find.text('Invalid verification token.'), findsNothing);
    });

    testWidgets('the next try forgets the old message at once', (tester) async {
      var attempt = 0;
      final answerNow = Completer<void>();
      final adapter = _backend(
        verify: (_) async {
          attempt++;
          if (attempt == 1) {
            return _json('{"error": "Invalid verification token."}', 400);
          }
          await answerNow.future;
          return _json(_verified, 200);
        },
      );
      await _openVerify(tester, adapter);
      await _typeCode(tester, 'not-a-code');
      await _tapVerify(tester);
      expect(find.text('Invalid verification token.'), findsOneWidget);

      // The same code again: the message goes when the new try starts.
      await _tapVerify(tester);
      expect(find.text('Invalid verification token.'), findsNothing);

      answerNow.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      // Home opens and asks for the profile (since 6.1): let it finish.
      await tester.pumpAndSettle();
    });
  });

  group('a problem that is not about the code', () {
    testWidgets('no network: a banner with the sentence of the app', (
      tester,
    ) async {
      await _openVerify(tester, FakeHttpAdapter.down());
      await _typeCode(tester, 'Xk3-9fT_abc');

      await _tapVerify(tester);

      expect(
        find.text(
          "Can't reach the server. Check your connection and the server "
          'address.',
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<AppBanner>(find.byType(AppBanner)).kind,
        AppBannerKind.error,
      );
      // The user can try again.
      expect(_bigButton(tester).onPressed, isNotNull);
    });

    testWidgets('a crash of the server: a banner, never the text of it', (
      tester,
    ) async {
      final adapter = _backend(
        verify: (_) async => ResponseBody.fromString(
          '<html>gaierror</html>',
          500,
          headers: {
            Headers.contentTypeHeader: ['text/html'],
          },
        ),
      );
      await _openVerify(tester, adapter);
      await _typeCode(tester, 'Xk3-9fT_abc');

      await _tapVerify(tester);

      expect(
        find.text('The server has a problem. Try again in a moment.'),
        findsOneWidget,
      );
      expect(find.textContaining('gaierror'), findsNothing);
    });

    testWidgets('the banner goes when the user writes again', (tester) async {
      await _openVerify(tester, FakeHttpAdapter.down());
      await _typeCode(tester, 'Xk3-9fT_abc');
      await _tapVerify(tester);
      expect(find.byType(AppBanner), findsOneWidget);

      await _typeCode(tester, 'Xk3-9fT_abcd');

      expect(find.byType(AppBanner), findsNothing);
    });
  });

  group('Resend email', () {
    testWidgets('is pale at first, and the text counts down', (tester) async {
      await _openVerify(tester, _backend());

      expect(_linkIsActive(tester), isFalse);
      expect(find.text('You can resend in 0:30.'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('You can resend in 0:29.'), findsOneWidget);

      await tester.pump(const Duration(seconds: 9));
      expect(find.text('You can resend in 0:20.'), findsOneWidget);
      expect(_linkIsActive(tester), isFalse);
    });

    testWidgets('after 30 seconds the link works and the text goes, and '
        'nothing moves', (tester) async {
      await _openVerify(tester, _backend());
      final before = tester.getRect(find.text('Use a different email'));

      await tester.pump(const Duration(seconds: 30));

      expect(_linkIsActive(tester), isTrue);
      expect(find.textContaining('You can resend in'), findsNothing);
      // The place of the text stays, so the page does not jump.
      expect(tester.getRect(find.text('Use a different email')), before);
    });

    testWidgets('a tap asks for a new email, says so, and starts the wait '
        'again', (tester) async {
      final adapter = _backend();
      await _openVerify(tester, adapter, email: 'Maya@Studio.CC');
      await tester.pump(const Duration(seconds: 30));

      await tester.tap(_resendLink);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // What was sent: the email, in lower case.
      final request = adapter.requests.single;
      expect(request.path, 'auth/resend-verification/');
      expect(request.data, {'email': 'maya@studio.cc'});
      // The good news, in a green banner.
      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.success);
      expect(find.text('A new email is on its way.'), findsOneWidget);
      // And the wait starts again.
      expect(find.text('You can resend in 0:30.'), findsOneWidget);
      expect(_linkIsActive(tester), isFalse);
    });

    testWidgets('the good news goes when the user writes the code', (
      tester,
    ) async {
      await _openVerify(tester, _backend());
      await tester.pump(const Duration(seconds: 30));
      await tester.tap(_resendLink);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(AppBanner), findsOneWidget);

      await _typeCode(tester, 'Xk3-9fT_abc');

      expect(find.byType(AppBanner), findsNothing);
    });

    testWidgets('while the new email is on its way, the link is pale', (
      tester,
    ) async {
      final backend = _slowBackend(path: 'auth/resend-verification/');
      await _openVerify(tester, backend.adapter);
      await tester.pump(const Duration(seconds: 30));

      await tester.tap(_resendLink);
      await tester.pump();
      expect(_linkIsActive(tester), isFalse);

      backend.answerNow.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(backend.adapter.requests, hasLength(1));
    });

    testWidgets('no network: a banner, and the user can try again at once', (
      tester,
    ) async {
      final adapter = FakeHttpAdapter.down();
      await _openVerify(tester, adapter);
      await tester.pump(const Duration(seconds: 30));

      await tester.tap(_resendLink);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        tester.widget<AppBanner>(find.byType(AppBanner)).kind,
        AppBannerKind.error,
      );
      // No new wait: the email was not sent.
      expect(_linkIsActive(tester), isTrue);
      expect(find.textContaining('You can resend in'), findsNothing);
    });

    testWidgets('too many tries (429): a banner with the sentence of the app, '
        'and no new wait', (tester) async {
      final adapter = _backend(
        resend: (_) async => _json(
          '{"detail": "Request was throttled. Expected available in 60 seconds."}',
          429,
        ),
      );
      await _openVerify(tester, adapter);
      await tester.pump(const Duration(seconds: 30));

      await tester.tap(_resendLink);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.error);
      expect(banner.message, 'Too many tries. Wait a minute.');
      // The email was not sent: no countdown starts, and the link works again.
      expect(find.textContaining('You can resend in'), findsNothing);
      expect(_linkIsActive(tester), isTrue);
    });

    testWidgets('without an email in the address it cannot be used', (
      tester,
    ) async {
      final adapter = _backend();
      await _openVerify(tester, adapter, email: null);

      // No countdown to show, and the link stays pale, even after 30 seconds.
      expect(find.textContaining('You can resend in'), findsNothing);
      await tester.pump(const Duration(seconds: 31));
      expect(_linkIsActive(tester), isFalse);

      await tester.tap(_resendLink, warnIfMissed: false);
      await tester.pump();
      expect(adapter.requests, isEmpty);
    });

    testWidgets('leaving the page stops the countdown', (tester) async {
      final router = await _openVerify(tester, _backend());
      await tester.pump(const Duration(seconds: 3));

      router.go(AppRoutes.register);
      await tester.pump();
      await tester.pump(const Duration(seconds: 40));

      // A countdown that went on after the page was closed would try to draw a
      // page that is gone, and Flutter would report it.
      expect(tester.takeException(), isNull);
    });
  });
}
