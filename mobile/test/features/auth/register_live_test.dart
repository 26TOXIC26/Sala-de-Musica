import 'dart:async';

import 'package:app/app/music_room_app.dart';
import 'package:app/app/router/app_routes.dart';
import 'package:app/data/pending_verification.dart';
import 'package:app/features/auth/register_page.dart';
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
import '../../helpers/pump_app.dart';

// The Register page talks to the backend (mini phase 1.7): the loading look,
// the way to the Verify page, and the problems. The checks on the phone are in
// `register_checks_test.dart`.

// What the real backend answers.
const _created = '''
{
  "message": "Registration successful. A verification email has been sent.",
  "user": {"id": "a3b3", "email": "maya@studio.cc", "display_name": "Maya",
           "avatar_url": null, "is_email_verified": false}
}
''';

// The same answer since gap G27 (2026-10-29): it also gives the secret of this phone.
const _createdWithSecret = '''
{
  "message": "Registration successful. A verification email has been sent.",
  "user": {"id": "a3b3", "email": "maya@studio.cc", "display_name": "Maya",
           "avatar_url": null, "is_email_verified": false},
  "wait_token": "secret-of-this-phone"
}
''';

// The 3 boxes, in the order of the page.
Finder get _name => find.byType(TextField).at(0);
Finder get _email => find.byType(TextField).at(1);
Finder get _password => find.byType(TextField).at(2);

/// The address that the app shows now, for example `/verify-email?email=...`.
String _address(GoRouter router) {
  return router.routeInformationProvider.value.uri.toString();
}

/// Opens the Register page in a window of [size] (390 x 844 is the Figma
/// frame), with a fake network.
Future<GoRouter> _openRegister(
  WidgetTester tester,
  FakeHttpAdapter adapter, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  return pumpApp(tester, location: AppRoutes.register, adapter: adapter);
}

/// Types 3 good values. The spaces are on purpose: they must be cut off.
Future<void> _fillAllFine(WidgetTester tester) async {
  await tester.enterText(_name, '  Maya  ');
  await tester.enterText(_email, ' maya@studio.cc ');
  await tester.enterText(_password, 'secret1234');
  await tester.pumpAndSettle();
}

/// Taps the big button and lets the frames pass, but not forever: a spinner
/// never stops, so `pumpAndSettle` would wait for ever.
Future<void> _tapCreate(WidgetTester tester) async {
  await tester.tap(find.byType(PrimaryButton));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

/// A fake network that waits until the test says "answer now".
({FakeHttpAdapter adapter, Completer<void> answerNow}) _slowBackend({
  int status = 201,
  String body = _created,
}) {
  final answerNow = Completer<void>();
  final adapter = FakeHttpAdapter((options) async {
    await answerNow.future;
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  });
  return (adapter: adapter, answerNow: answerNow);
}

/// A fake network for a first try that goes wrong and a second try that waits
/// until the test says "answer now", and then works (201).
///
/// [firstTry] is what the first request gets: an answer, or an error.
({FakeHttpAdapter adapter, Completer<void> answerNow}) _failThenCreate(
  Future<ResponseBody> Function(RequestOptions options) firstTry,
) {
  final answerNow = Completer<void>();
  var attempt = 0;
  final adapter = FakeHttpAdapter((options) async {
    attempt++;
    if (attempt == 1) return firstTry(options);
    await answerNow.future;
    return ResponseBody.fromString(
      _created,
      201,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  });
  return (adapter: adapter, answerNow: answerNow);
}

PrimaryButton _bigButton(WidgetTester tester) {
  return tester.widget<PrimaryButton>(find.byType(PrimaryButton));
}

void main() {
  setUpAll(loadAppFonts);

  group('sending the form', () {
    testWidgets('sends the 3 values to the backend: no spaces around the name '
        'and the email, and the email in lower case', (tester) async {
      final adapter = FakeHttpAdapter.answers(201, _created);
      await _openRegister(tester, adapter);
      await _fillAllFine(tester);
      await tester.enterText(_email, ' Maya@Studio.CC ');
      await tester.pumpAndSettle();

      await _tapCreate(tester);
      await tester.pumpAndSettle();

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, 'auth/register/');
      expect(request.data, {
        'email': 'maya@studio.cc',
        'password': 'secret1234',
        'display_name': 'Maya',
      });
    });

    testWidgets('nothing is sent while a value is wrong', (tester) async {
      final adapter = FakeHttpAdapter.answers(201, _created);
      await _openRegister(tester, adapter);
      await tester.enterText(_name, 'Maya');
      await tester.enterText(_email, 'maya@studio.cc');
      await tester.enterText(_password, '1234567'); // 7 characters
      await tester.pumpAndSettle();

      // The pale button does not react.
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();

      expect(adapter.requests, isEmpty);
    });

    testWidgets(
      'the key *done* of the password sends the form, when the values '
      'are fine',
      (tester) async {
        final adapter = FakeHttpAdapter.answers(201, _created);
        await _openRegister(tester, adapter);
        await _fillAllFine(tester);

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(adapter.requests, hasLength(1));
      },
    );

    testWidgets('the key *done* sends nothing when a value is wrong', (
      tester,
    ) async {
      final adapter = FakeHttpAdapter.answers(201, _created);
      await _openRegister(tester, adapter);
      await tester.enterText(_name, 'Maya');
      await tester.enterText(_password, 'secret1234');
      await tester.pumpAndSettle();

      // The email is empty.
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(adapter.requests, isEmpty);
    });
  });

  group('while the backend works', () {
    testWidgets('the button shows a spinner, and the fields are pale', (
      tester,
    ) async {
      final backend = _slowBackend();
      await _openRegister(tester, backend.adapter);
      await _fillAllFine(tester);

      await _tapCreate(tester);

      // The spinner is inside the big button.
      expect(
        find.descendant(
          of: find.byType(PrimaryButton),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      // The 3 boxes cannot be used.
      for (final box in [_name, _email, _password]) {
        expect(tester.widget<TextField>(box).enabled, isFalse);
      }

      // Let the backend answer, so the test can end.
      backend.answerNow.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('a second tap does not send the form again', (tester) async {
      final backend = _slowBackend();
      await _openRegister(tester, backend.adapter);
      await _fillAllFine(tester);

      await _tapCreate(tester);
      // The spinner is on the button now, and it ignores the tap.
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump(const Duration(milliseconds: 50));

      expect(backend.adapter.requests, hasLength(1));

      backend.answerNow.complete();
      await tester.pumpAndSettle();
      expect(backend.adapter.requests, hasLength(1));
    });

    testWidgets('two taps before the page is drawn again send the form once', (
      tester,
    ) async {
      // A fast double tap can bring the second tap before Flutter draws the
      // next frame. The button is not on "loading" yet, but the page already
      // knows that it is waiting.
      final backend = _slowBackend();
      await _openRegister(tester, backend.adapter);
      await _fillAllFine(tester);

      await tester.tap(find.byType(PrimaryButton));
      await tester.tap(find.byType(PrimaryButton)); // no frame in between
      await tester.pump(const Duration(milliseconds: 50));

      expect(backend.adapter.requests, hasLength(1));

      backend.answerNow.complete();
      await tester.pumpAndSettle();
      expect(backend.adapter.requests, hasLength(1));
    });

    testWidgets('leaving the page before the answer does not break anything', (
      tester,
    ) async {
      final backend = _slowBackend();
      await _openRegister(tester, backend.adapter);
      await _fillAllFine(tester);
      await _tapCreate(tester);

      // The user goes away (the system "back"). Then the answer comes.
      await tester.tap(find.byTooltip('Back'));
      await tester.pump(const Duration(milliseconds: 50));
      backend.answerNow.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(RegisterPage), findsNothing);
    });
  });

  group('when it works (201)', () {
    testWidgets('opens the Verify page with the email that the backend saved', (
      tester,
    ) async {
      final adapter = FakeHttpAdapter.answers(
        201,
        _created.replaceAll('maya@studio.cc', 'Maya@studio.cc'),
      );
      final router = await _openRegister(tester, adapter);
      await _fillAllFine(tester);

      await _tapCreate(tester);
      await tester.pumpAndSettle();

      expect(find.byType(VerifyEmailPage), findsOneWidget);
      expect(find.byType(RegisterPage), findsNothing);
      // The email of the backend, written in the address (`@` is `%40`).
      expect(_address(router), '/verify-email?email=Maya%40studio.cc');
      expect(
        find.textContaining('Maya@studio.cc', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets(
      'gives the secret of this phone to the Verify page, which waits '
      'for the link',
      (tester) async {
        final adapter = FakeHttpAdapter.answers(201, _createdWithSecret);
        final router = await _openRegister(tester, adapter);
        await _fillAllFine(tester);

        await _tapCreate(tester);
        // The page waits and its spinner never stops: no `pumpAndSettle`.
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(VerifyEmailPage), findsOneWidget);
        expect(find.text('Waiting for you to open the link…'), findsOneWidget);
        // The secret is in memory for the Verify page, and not in the address.
        final container = ProviderScope.containerOf(
          tester.element(find.byType(MusicRoomApp)),
          listen: false,
        );
        expect(
          container.read(pendingVerificationProvider),
          const PendingVerification(
            email: 'maya@studio.cc',
            waitToken: 'secret-of-this-phone',
          ),
        );
        expect(_address(router), '/verify-email?email=maya%40studio.cc');
      },
    );

    testWidgets('an older backend gives no secret: the Verify page cannot go '
        'on by itself, and says to log in', (tester) async {
      final adapter = FakeHttpAdapter.answers(201, _created);
      await _openRegister(tester, adapter);
      await _fillAllFine(tester);

      await _tapCreate(tester);
      await tester.pumpAndSettle();

      expect(find.byType(VerifyEmailPage), findsOneWidget);
      expect(find.text('Waiting for you to open the link…'), findsNothing);
      expect(find.widgetWithText(PrimaryButton, 'Log in'), findsOneWidget);
    });
  });

  group('when the backend says no', () {
    testWidgets('the same email again: the message shows under the email', (
      tester,
    ) async {
      final adapter = FakeHttpAdapter.answers(
        400,
        '{"email": ["user with this email already exists."]}',
      );
      final router = await _openRegister(tester, adapter);
      await _fillAllFine(tester);

      await _tapCreate(tester);
      await tester.pumpAndSettle();

      // We stay on the page. The message starts with a capital letter.
      expect(find.byType(RegisterPage), findsOneWidget);
      expect(_address(router), AppRoutes.register);
      expect(find.text('User with this email already exists.'), findsOneWidget);
      // Under the email box (the 2nd), and nowhere else.
      final message = tester.getRect(
        find.text('User with this email already exists.'),
      );
      expect(message.top, greaterThan(tester.getRect(_email).bottom));
      expect(message.bottom, lessThan(tester.getRect(_password).top));
      expect(find.byType(AppBanner), findsNothing);
      // The page works again.
      expect(tester.widget<TextField>(_email).enabled, isTrue);
      expect(_bigButton(tester).onPressed, isNotNull);
      expect(
        find.descendant(
          of: find.byType(PrimaryButton),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsNothing,
      );
    });

    testWidgets('each field gets its own message', (tester) async {
      final adapter = FakeHttpAdapter.answers(400, '''
        {"display_name": ["Ensure this field has no more than 150 characters."],
         "email": ["Enter a valid email address."],
         "password": ["This password is too common."]}
      ''');
      await _openRegister(tester, adapter);
      await _fillAllFine(tester);

      await _tapCreate(tester);
      await tester.pumpAndSettle();

      expect(
        find.text('Ensure this field has no more than 150 characters.'),
        findsOneWidget,
      );
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(find.text('This password is too common.'), findsOneWidget);
      // The password message takes the place of "At least 8 characters".
      expect(find.text('At least 8 characters'), findsNothing);
    });

    testWidgets('a problem of no field shows in a banner under the title', (
      tester,
    ) async {
      final adapter = FakeHttpAdapter.answers(
        400,
        '{"non_field_errors": ["Something is not right."]}',
      );
      await _openRegister(tester, adapter);
      await _fillAllFine(tester);

      await _tapCreate(tester);
      await tester.pumpAndSettle();

      expect(find.byType(AppBanner), findsOneWidget);
      expect(
        tester.widget<AppBanner>(find.byType(AppBanner)).kind,
        AppBannerKind.error,
      );
      expect(find.text('Something is not right.'), findsOneWidget);
      // Figma (Log in): the banner is under the title, 24 pixels from it and
      // from the first field.
      final banner = tester.getRect(find.byType(AppBanner));
      final title = tester.getRect(
        find.text('Join the room', findRichText: true),
      );
      final copy = tester.getRect(
        find.text(
          'Create an account to vote on tracks and build playlists with '
          'friends.',
        ),
      );
      expect(banner.top, closeTo(copy.bottom + 24, 0.01));
      expect(banner.top, greaterThan(title.bottom));
      expect(
        tester.getRect(find.text('Display name')).top,
        greaterThan(banner.bottom),
      );
    });

    testWidgets('no network: a banner with the sentence of the app', (
      tester,
    ) async {
      await _openRegister(tester, FakeHttpAdapter.down());
      await _fillAllFine(tester);

      await _tapCreate(tester);
      await tester.pumpAndSettle();

      expect(
        find.text(
          "Can't reach the server. Check your connection and the server "
          'address.',
        ),
        findsOneWidget,
      );
      // No message under a field: the problem is not about a value.
      expect(find.text('At least 8 characters'), findsOneWidget);
      expect(_bigButton(tester).onPressed, isNotNull);
    });

    testWidgets('too many tries (429): a banner with the sentence of the app, '
        'and no message under a field', (tester) async {
      final adapter = FakeHttpAdapter.answers(
        429,
        '{"detail": "Request was throttled. Expected available in 60 seconds."}',
      );
      await _openRegister(tester, adapter);
      await _fillAllFine(tester);

      await _tapCreate(tester);
      await tester.pumpAndSettle();

      expect(find.text('Too many tries. Wait a minute.'), findsOneWidget);
      expect(find.textContaining('throttled'), findsNothing);
      expect(find.text('At least 8 characters'), findsOneWidget);
      // The user can try again.
      expect(_bigButton(tester).onPressed, isNotNull);
      expect(_bigButton(tester).isLoading, isFalse);
    });

    testWidgets(
      'a crash of the server: a banner, never the text of the server',
      (tester) async {
        final adapter = FakeHttpAdapter.answers(
          500,
          '<html>gaierror</html>',
          'text/html',
        );
        await _openRegister(tester, adapter);
        await _fillAllFine(tester);

        await _tapCreate(tester);
        await tester.pumpAndSettle();

        expect(
          find.text('The server has a problem. Try again in a moment.'),
          findsOneWidget,
        );
        expect(find.textContaining('gaierror'), findsNothing);
      },
    );
  });

  group('after a problem', () {
    testWidgets('changing the text removes the message of the backend', (
      tester,
    ) async {
      final adapter = FakeHttpAdapter.answers(
        400,
        '{"email": ["user with this email already exists."]}',
      );
      await _openRegister(tester, adapter);
      await _fillAllFine(tester);
      await _tapCreate(tester);
      await tester.pumpAndSettle();
      expect(find.text('User with this email already exists.'), findsOneWidget);

      await tester.enterText(_email, 'maya.two@studio.cc');
      await tester.pumpAndSettle();

      expect(find.text('User with this email already exists.'), findsNothing);
    });

    testWidgets('the next try forgets the old banner at once, and can work', (
      tester,
    ) async {
      // 1st try: nobody answers. 2nd try: it waits, and then it works.
      final backend = _failThenCreate(
        (options) async => throw DioException.connectionError(
          requestOptions: options,
          reason: 'The server is off (a fake, for the test).',
        ),
      );
      final router = await _openRegister(tester, backend.adapter);
      await _fillAllFine(tester);

      await _tapCreate(tester);
      await tester.pumpAndSettle();
      expect(find.byType(AppBanner), findsOneWidget);

      // Same values, second try. While we wait, the old banner is gone (and
      // not only when the answer comes).
      await _tapCreate(tester);
      expect(find.byType(AppBanner), findsNothing);

      backend.answerNow.complete();
      await tester.pumpAndSettle();
      expect(backend.adapter.requests, hasLength(2));
      expect(_address(router), '/verify-email?email=maya%40studio.cc');
    });

    testWidgets('the next try forgets the old message under a field at once', (
      tester,
    ) async {
      final backend = _failThenCreate(
        (options) async => ResponseBody.fromString(
          '{"email": ["user with this email already exists."]}',
          400,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      );
      await _openRegister(tester, backend.adapter);
      await _fillAllFine(tester);

      await _tapCreate(tester);
      await tester.pumpAndSettle();
      expect(find.text('User with this email already exists.'), findsOneWidget);

      // The same values again: the message goes when the new try starts.
      await _tapCreate(tester);
      expect(find.text('User with this email already exists.'), findsNothing);

      backend.answerNow.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('on a short screen the page goes back to the top, to show the '
        'problem', (tester) async {
      await _openRegister(
        tester,
        FakeHttpAdapter.down(),
        size: const Size(360, 640),
      );
      await _fillAllFine(tester);
      // The user is at the bottom of the page when they press the big button.
      await tester.ensureVisible(find.byType(PrimaryButton));
      await tester.pumpAndSettle();
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scroll.position.pixels, greaterThan(0));

      await _tapCreate(tester);
      await tester.pumpAndSettle();

      expect(scroll.position.pixels, 0);
      // The banner is on the screen, under the top bar (64 pixels).
      expect(find.byType(AppBanner), findsOneWidget);
      final banner = tester.getRect(find.byType(AppBanner));
      expect(banner.top, greaterThanOrEqualTo(64));
      expect(banner.bottom, lessThanOrEqualTo(640));
    });
  });
}
