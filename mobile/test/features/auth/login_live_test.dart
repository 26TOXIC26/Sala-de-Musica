import 'dart:async';

import 'package:app/app/music_room_app.dart';
import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/pending_verification.dart';
import 'package:app/features/auth/login_page.dart';
import 'package:app/features/auth/verify_email_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_http_adapter.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/memory_token_store.dart';
import '../../helpers/pump_app.dart';

// What the Log in page does (mini phase 1.12): it sends the email and the
// password, signs the user in, and shows the problems. The look is tested in
// `login_page_test.dart`.

// What the real backend answers.
const _loggedIn = '''
{
  "tokens": {"refresh": "refresh-token-1", "access": "access-token-1"},
  "user": {"id": "a3b3", "email": "alice@42.fr", "display_name": "Alice",
           "avatar_url": null, "is_email_verified": true}
}
''';
const _wrong = '{"error": "Invalid email or password."}';
const _notVerified =
    '{"error": "Email is not verified. Please check your inbox (Mailhog).", '
    '"needs_verification": true}';
// The same answer since gap G27 (2026-10-29): after the right password it also gives the
// secret to wait for the link of the email.
const _notVerifiedWithSecret =
    '{"error": "Email is not verified. Please check your inbox (Mailhog).", '
    '"needs_verification": true, "wait_token": "secret-of-this-phone"}';

const _session = AuthSession(
  accessToken: 'access-token-1',
  refreshToken: 'refresh-token-1',
);

Finder get _emailBox => find.byType(TextField).at(0);
Finder get _passwordBox => find.byType(TextField).at(1);

ResponseBody _json(String body, int status) {
  return ResponseBody.fromString(
    body,
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

/// A fake backend that answers the login with [body] and [status].
FakeHttpAdapter _backend([String body = _loggedIn, int status = 200]) {
  return FakeHttpAdapter.answers(status, body);
}

/// A fake backend that waits until the test says "answer now".
({FakeHttpAdapter adapter, Completer<void> answerNow}) _slowBackend() {
  final answerNow = Completer<void>();
  final adapter = FakeHttpAdapter((options) async {
    await answerNow.future;
    return _json(_loggedIn, 200);
  });
  return (adapter: adapter, answerNow: answerNow);
}

/// Opens the Log in page in a window of [size] (390 x 844 is the Figma frame).
Future<GoRouter> _openLogin(
  WidgetTester tester,
  FakeHttpAdapter adapter, {
  MemoryTokenStore? store,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  return pumpApp(
    tester,
    location: AppRoutes.login,
    adapter: adapter,
    tokenStore: store,
  );
}

/// Types good values. The spaces and the capital letters are on purpose.
Future<void> _fill(WidgetTester tester) async {
  await tester.enterText(_emailBox, ' Alice@42.FR ');
  await tester.enterText(_passwordBox, 'Password123!');
  await tester.pumpAndSettle();
}

/// Taps the big button and lets a few frames pass (not for ever: a spinner never
/// stops).
Future<void> _tapLogIn(WidgetTester tester) async {
  await tester.tap(find.byType(PrimaryButton));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

PrimaryButton _bigButton(WidgetTester tester) {
  return tester.widget<PrimaryButton>(find.byType(PrimaryButton));
}

String _address(GoRouter router) {
  return router.routeInformationProvider.value.uri.toString();
}

/// Do the 2 fields have the error line?
bool _bothFieldsHaveTheErrorLine(WidgetTester tester) {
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
      .map((box) => (box.decoration as BoxDecoration).border)
      .toList();
  return lines.length == 2 &&
      lines.every(
        (line) => line != null && line.top.color == AppColors.textError,
      );
}

/// The calls of the login. (Since 6.1 the Home page that opens after it asks for the
/// profile too, so the other calls are left out.)
Iterable<RequestOptions> _logins(FakeHttpAdapter adapter) =>
    adapter.requests.where((request) => request.path == 'auth/login/');

void main() {
  setUpAll(loadAppFonts);

  group('the big button', () {
    testWidgets('is pale until the email looks right and a password is '
        'written', (tester) async {
      await _openLogin(tester, _backend());
      expect(_bigButton(tester).onPressed, isNull);

      await tester.enterText(_emailBox, 'alice@42.fr');
      await tester.pump();
      expect(_bigButton(tester).onPressed, isNull); // no password yet

      await tester.enterText(_passwordBox, '     '); // only spaces
      await tester.pump();
      expect(_bigButton(tester).onPressed, isNull);

      await tester.enterText(_passwordBox, 'x');
      await tester.pump();
      expect(_bigButton(tester).onPressed, isNotNull);

      await tester.enterText(_emailBox, 'alice@42'); // no dot
      await tester.pump();
      expect(_bigButton(tester).onPressed, isNull);
    });

    testWidgets('a tap on the pale button sends nothing', (tester) async {
      final adapter = _backend();
      await _openLogin(tester, adapter);

      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();

      expect(adapter.requests, isEmpty);
    });
  });

  group('the messages under the fields', () {
    testWidgets('show after the user leaves the field, not before', (
      tester,
    ) async {
      await _openLogin(tester, _backend());

      await tester.enterText(_emailBox, 'abc');
      await tester.pump();
      expect(find.text('This is not a valid email address.'), findsNothing);

      // The *next* key takes the cursor out of the email.
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      expect(find.text('This is not a valid email address.'), findsOneWidget);

      // And the password, left empty.
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Write your password.'), findsOneWidget);
    });
  });

  group('a good login', () {
    testWidgets('sends the email in lower case, saves the login and opens '
        'Home', (tester) async {
      final adapter = _backend();
      final store = MemoryTokenStore();
      final router = await _openLogin(tester, adapter, store: store);
      await _fill(tester);

      await _tapLogIn(tester);
      await tester.pump(const Duration(milliseconds: 50));

      final request = _logins(adapter).single;
      expect(request.method, 'POST');
      expect(request.path, 'auth/login/');
      expect(request.data, {
        'email': 'alice@42.fr',
        'password': 'Password123!',
      });
      // The login is saved on the phone, and the app opens Home.
      expect(store.session, _session);
      expect(_address(router), AppRoutes.home);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('the key *done* sends it too, but only when the values are '
        'fine', (tester) async {
      final adapter = _backend();
      await _openLogin(tester, adapter);
      await tester.enterText(_emailBox, 'alice@42.fr');
      await tester.pump();

      // No password yet: nothing is sent.
      await tester.tap(_passwordBox);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(adapter.requests, isEmpty);

      await tester.enterText(_passwordBox, 'Password123!');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(_logins(adapter), hasLength(1));
      // Home opens and asks for the profile (since 6.1): let it finish.
      await tester.pumpAndSettle();
    });
  });

  group('while the backend works', () {
    testWidgets('a spinner on the button, pale fields, and one request only', (
      tester,
    ) async {
      final backend = _slowBackend();
      await _openLogin(tester, backend.adapter);
      await _fill(tester);

      // Two taps with no frame between them (a fast double tap).
      await tester.tap(find.byType(PrimaryButton));
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.descendant(
          of: find.byType(PrimaryButton),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(_emailBox).enabled, isFalse);
      expect(tester.widget<TextField>(_passwordBox).enabled, isFalse);
      expect(_logins(backend.adapter), hasLength(1));

      backend.answerNow.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(_logins(backend.adapter), hasLength(1));
      // Home opens and asks for the profile (since 6.1): let it finish.
      await tester.pumpAndSettle();
    });

    testWidgets('leaving the page before the answer does not break anything', (
      tester,
    ) async {
      final backend = _slowBackend();
      final store = MemoryTokenStore();
      final router = await _openLogin(tester, backend.adapter, store: store);
      await _fill(tester);
      await _tapLogIn(tester);

      router.go(AppRoutes.register);
      await tester.pump();
      backend.answerNow.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);
      // The user went away: they are not signed in behind their back.
      expect(store.session, isNull);
      expect(_address(router), AppRoutes.register);
    });
  });

  group('a wrong email or password (401)', () {
    testWidgets('the error banner, and the error line on both fields', (
      tester,
    ) async {
      final store = MemoryTokenStore();
      final router = await _openLogin(
        tester,
        _backend(_wrong, 401),
        store: store,
      );
      await _fill(tester);

      await _tapLogIn(tester);
      await tester.pumpAndSettle();

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.error);
      // Our sentence (the one of Figma), not the one of the server.
      expect(banner.message, 'Wrong email or password.');
      expect(_bothFieldsHaveTheErrorLine(tester), isTrue);
      // Nothing saved, and we stay here, ready for another try.
      expect(store.session, isNull);
      expect(_address(router), AppRoutes.login);
      expect(_bigButton(tester).onPressed, isNotNull);
      expect(tester.widget<TextField>(_emailBox).enabled, isTrue);
    });

    testWidgets('writing again removes the banner and the lines', (
      tester,
    ) async {
      await _openLogin(tester, _backend(_wrong, 401));
      await _fill(tester);
      await _tapLogIn(tester);
      await tester.pumpAndSettle();
      expect(find.byType(AppBanner), findsOneWidget);

      await tester.enterText(_passwordBox, 'Password123');
      await tester.pump();

      expect(find.byType(AppBanner), findsNothing);
      expect(_bothFieldsHaveTheErrorLine(tester), isFalse);
    });

    testWidgets('the next try forgets the old banner at once', (tester) async {
      final answerNow = Completer<void>();
      var attempt = 0;
      final adapter = FakeHttpAdapter((options) async {
        attempt++;
        if (attempt == 1) return _json(_wrong, 401);
        await answerNow.future;
        return _json(_loggedIn, 200);
      });
      await _openLogin(tester, adapter);
      await _fill(tester);
      await _tapLogIn(tester);
      await tester.pumpAndSettle();
      expect(find.byType(AppBanner), findsOneWidget);

      await _tapLogIn(tester); // the same values again
      expect(find.byType(AppBanner), findsNothing);

      answerNow.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      // Home opens and asks for the profile (since 6.1): let it finish.
      await tester.pumpAndSettle();
    });
  });

  group('an email that is not verified (403)', () {
    testWidgets('the warning banner with the link, and normal fields', (
      tester,
    ) async {
      await _openLogin(tester, _backend(_notVerified, 403));
      await _fill(tester);

      await _tapLogIn(tester);
      await tester.pumpAndSettle();

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.warning);
      // Our sentence, not the one of the server (it talks about Mailhog).
      expect(
        banner.message,
        'Your email is not verified yet. Check your inbox.',
      );
      expect(banner.linkLabel, 'Verify now');
      expect(_bothFieldsHaveTheErrorLine(tester), isFalse);
    });

    testWidgets('"Verify now" opens Verify with the email', (tester) async {
      final store = MemoryTokenStore();
      final router = await _openLogin(
        tester,
        _backend(_notVerified, 403),
        store: store,
      );
      await _fill(tester);
      await _tapLogIn(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Verify now'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // The email is written in the address, in lower case and without spaces.
      expect(_address(router), '/verify-email?email=alice%4042.fr');
      expect(find.byType(VerifyEmailPage), findsOneWidget);
      expect(store.session, isNull); // not signed in yet
      // An older backend gave no secret: the page cannot go on by itself.
      expect(find.text('Waiting for you to open the link…'), findsNothing);
    });

    testWidgets('"Verify now" gives the secret of the answer to the Verify '
        'page, which waits for the link', (tester) async {
      final router = await _openLogin(
        tester,
        _backend(_notVerifiedWithSecret, 403),
      );
      await _fill(tester);
      await _tapLogIn(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Verify now'));
      await tester.pump();
      // The page waits and its spinner never stops: no `pumpAndSettle`.
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(VerifyEmailPage), findsOneWidget);
      expect(find.text('Waiting for you to open the link…'), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MusicRoomApp)),
        listen: false,
      );
      expect(
        container.read(pendingVerificationProvider),
        const PendingVerification(
          email: 'alice@42.fr',
          waitToken: 'secret-of-this-phone',
        ),
      );
      // The secret is not in the address.
      expect(_address(router), '/verify-email?email=alice%4042.fr');
    });
  });

  group('a problem that is not about the login', () {
    testWidgets('no network: an error banner with the sentence of the app, and '
        'the fields are normal', (tester) async {
      await _openLogin(tester, FakeHttpAdapter.down());
      await _fill(tester);

      await _tapLogIn(tester);
      await tester.pumpAndSettle();

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.error);
      expect(
        banner.message,
        "Can't reach the server. Check your connection and the server address.",
      );
      expect(_bothFieldsHaveTheErrorLine(tester), isFalse);
    });

    testWidgets('a crash of the server: a banner, never the text of it', (
      tester,
    ) async {
      final adapter = FakeHttpAdapter.answers(
        500,
        '<html>gaierror</html>',
        'text/html',
      );
      await _openLogin(tester, adapter);
      await _fill(tester);

      await _tapLogIn(tester);
      await tester.pumpAndSettle();

      expect(
        find.text('The server has a problem. Try again in a moment.'),
        findsOneWidget,
      );
      expect(find.textContaining('gaierror'), findsNothing);
    });

    testWidgets('too many tries (429): a banner with the sentence of the app, '
        'and the user can try again', (tester) async {
      final adapter = FakeHttpAdapter.answers(
        429,
        '{"detail": "Request was throttled. Expected available in 60 seconds."}',
      );
      await _openLogin(tester, adapter);
      await _fill(tester);

      await _tapLogIn(tester);
      await tester.pumpAndSettle();

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.error);
      expect(banner.message, 'Too many tries. Wait a minute.');
      expect(find.textContaining('throttled'), findsNothing);
      expect(_bothFieldsHaveTheErrorLine(tester), isFalse);
      expect(_bigButton(tester).onPressed, isNotNull);
      expect(_bigButton(tester).isLoading, isFalse);
    });

    testWidgets('an answer without the tokens is a problem, not a login', (
      tester,
    ) async {
      final store = MemoryTokenStore();
      await _openLogin(tester, _backend('{"user": {}}'), store: store);
      await _fill(tester);

      await _tapLogIn(tester);
      await tester.pumpAndSettle();

      expect(store.session, isNull);
      expect(find.byType(AppBanner), findsOneWidget);
      expect(find.byType(LoginPage), findsOneWidget);
    });
  });

  group('on a short screen', () {
    testWidgets('the page goes back to the top to show the banner', (
      tester,
    ) async {
      await _openLogin(
        tester,
        _backend(_wrong, 401),
        size: const Size(360, 600),
      );
      await _fill(tester);
      await tester.ensureVisible(find.byType(PrimaryButton));
      await tester.pumpAndSettle();
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scroll.position.pixels, greaterThan(0));

      await _tapLogIn(tester);
      await tester.pumpAndSettle();

      expect(scroll.position.pixels, 0);
      final banner = tester.getRect(find.byType(AppBanner));
      expect(banner.top, greaterThanOrEqualTo(64));
      expect(banner.bottom, lessThanOrEqualTo(600));
    });
  });
}
