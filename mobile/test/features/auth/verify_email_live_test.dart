import 'dart:async';

import 'package:app/app/music_room_app.dart';
import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/pending_verification.dart';
import 'package:app/features/auth/verify_email_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart' show jsonAnswer;
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/memory_token_store.dart';
import '../../helpers/pending_verification_override.dart';
import '../../helpers/pump_app.dart';

// What the Verify email page does: it waits for the user to open the link of the email,
// and goes on by itself (the wait for the link replaced the code field on 2026-10-29,
// decision D6). It asks the backend every 3 seconds, shows the good news (*Email
// verified*) for about 2 seconds when the link was opened and then signs the user in,
// shows the problems, and lets the user ask for a new email after a wait of 30 seconds.
// The look of the page that waits is tested in `verify_email_page_test.dart`.

const _email = 'maya@studio.cc';
const _secret = 'secret-of-this-phone';

// What the real backend answers to `POST auth/verification-status/` (tried on 2026-10-29):
// not yet, the login once the link was opened, and a dead secret.
const _notYet = '{"verified": false}';
const _verified = '''
{
  "verified": true,
  "message": "Email successfully verified.",
  "tokens": {"refresh": "refresh-token-1", "access": "access-token-1"},
  "user": {"id": "a3b3", "email": "maya@studio.cc", "display_name": "Maya",
           "avatar_url": null, "is_email_verified": true}
}
''';
const _deadSecret = '{"error": "Invalid or expired wait token."}';
const _sent =
    '{"message": "If an unverified account exists with that email, '
    'a verification link has been sent."}';

const _loggedIn = AuthSession(
  accessToken: 'access-token-1',
  refreshToken: 'refresh-token-1',
);

const _statusPath = 'auth/verification-status/';
const _resendPath = 'auth/resend-verification/';

Finder get _resendLink => find.widgetWithText(TextButton, 'Resend email');
Finder get _waitingLine => find.text('Waiting for you to open the link…');
Finder get _logInButton => find.byType(PrimaryButton);

// The good news: the title is one text with two looks (*Email* and the italic *verified*).
Finder get _goodNews => find.text('Email verified', findRichText: true);
Finder get _goodNewsLine => find.text('Taking you to Sala de Musica…');
Finder get _backArrow => find.byTooltip('Back');

/// A fake backend that answers the two calls of the page. By default the link is not
/// opened yet and the email is sent. A test gives a function to change an answer.
FakeHttpAdapter _backend({
  FutureOr<ResponseBody> Function(RequestOptions options)? status,
  FutureOr<ResponseBody> Function(RequestOptions options)? resend,
}) {
  return FakeHttpAdapter((options) async {
    if (options.path == _statusPath) {
      return status?.call(options) ?? jsonAnswer(_notYet, 200);
    }
    if (options.path == _resendPath) {
      return resend?.call(options) ?? jsonAnswer(_sent, 200);
    }
    throw StateError('Unexpected call: ${options.path}');
  });
}

/// A fake backend that waits until the test says "answer now" (for the call of [path]),
/// and then gives [body].
({FakeHttpAdapter adapter, Completer<void> answerNow}) _slowBackend({
  String path = _statusPath,
  String body = _notYet,
}) {
  final answerNow = Completer<void>();
  final adapter = FakeHttpAdapter((options) async {
    if (options.path == path) await answerNow.future;
    return jsonAnswer(options.path == path ? body : _sent, 200);
  });
  return (adapter: adapter, answerNow: answerNow);
}

/// Opens the Verify page in a window of 390 x 844, as Register does: with the secret of
/// this phone ([waitToken]; `null` gives a page that cannot go on by itself). `settle:
/// false` and no waiting, because the page counts down and asks again and again.
Future<GoRouter> _openVerify(
  WidgetTester tester,
  FakeHttpAdapter adapter, {
  String? email = _email,
  String? waitToken = _secret,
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
    overrides: [
      pendingVerification(
        email == null
            ? null
            : PendingVerification(email: email, waitToken: waitToken),
      ),
    ],
    settle: false,
    settleTime: Duration.zero,
  );
}

/// Lets [seconds] pass, one second at a time, so every timer fires and the answers of the
/// fake backend come in between.
Future<void> _wait(WidgetTester tester, int seconds) async {
  for (var i = 0; i < seconds; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
}

/// A few frames, to let an answer finish (not for ever: a spinner never stops).
Future<void> _settleABit(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

bool _linkIsActive(WidgetTester tester) {
  return tester.widget<TextButton>(_resendLink).onPressed != null;
}

String _address(GoRouter router) {
  return router.routeInformationProvider.value.uri.toString();
}

ProviderContainer _container(WidgetTester tester) {
  return ProviderScope.containerOf(
    tester.element(find.byType(MusicRoomApp)),
    listen: false,
  );
}

/// The questions about the link, and the requests for a new email.
Iterable<RequestOptions> _asks(FakeHttpAdapter adapter) =>
    adapter.requests.where((request) => request.path == _statusPath);
Iterable<RequestOptions> _resends(FakeHttpAdapter adapter) =>
    adapter.requests.where((request) => request.path == _resendPath);

void main() {
  setUpAll(loadAppFonts);

  group('waiting for the link', () {
    testWidgets('asks the backend every 3 seconds, with the secret', (
      tester,
    ) async {
      final adapter = _backend();
      await _openVerify(tester, adapter);

      // Not at once: nobody can open the link in less than a moment.
      await _wait(tester, 2);
      expect(_asks(adapter), isEmpty);

      await _wait(tester, 1);
      final ask = _asks(adapter).single;
      expect(ask.method, 'POST');
      expect(ask.path, 'auth/verification-status/');
      expect(ask.data, {'wait_token': _secret});

      await _wait(tester, 3);
      expect(_asks(adapter), hasLength(2));
      await _wait(tester, 6);
      expect(_asks(adapter), hasLength(4));
    });

    testWidgets('while the link is not opened the page stays and says so', (
      tester,
    ) async {
      final store = MemoryTokenStore();
      final router = await _openVerify(tester, _backend(), store: store);

      await _wait(tester, 12);

      expect(find.byType(VerifyEmailPage), findsOneWidget);
      expect(_waitingLine, findsOneWidget);
      expect(find.byType(AppBanner), findsNothing);
      expect(store.session, isNull);
      // The secret is in memory only: it is not in the address.
      expect(_address(router), '/verify-email?email=maya%40studio.cc');
    });

    testWidgets(
      'when the link is opened: the page shows the good news, then the '
      'login is saved and the app opens Home',
      (tester) async {
        var linkOpened = false;
        final adapter = _backend(
          status: (_) => jsonAnswer(linkOpened ? _verified : _notYet, 200),
        );
        final store = MemoryTokenStore();
        final router = await _openVerify(tester, adapter, store: store);
        await _wait(tester, 6);
        expect(find.byType(VerifyEmailPage), findsOneWidget);
        expect(_goodNews, findsNothing);
        expect(store.session, isNull);

        // The user opens the link of the email in a browser.
        linkOpened = true;
        await _wait(tester, 3);
        await _settleABit(tester);

        // The page shows the good news, and stays on its address. The user is not signed
        // in yet: the sign in would send them away from the page at once.
        expect(_goodNews, findsOneWidget);
        expect(_goodNewsLine, findsOneWidget);
        expect(_address(router), startsWith('/verify-email'));
        expect(store.session, isNull);
        // The secret is used up: the page forgot it.
        expect(_container(tester).read(pendingVerificationProvider), isNull);

        // A moment later the user is signed in, and the login is saved on the phone.
        await tester.pump(verifiedPause);
        await _settleABit(tester);
        expect(store.session, _loggedIn);
        // And the app opens Home.
        expect(_address(router), AppRoutes.home);
        expect(find.byType(VerifyEmailPage), findsNothing);
        // Home opens and asks for the profile (since 6.1): let it finish.
        await tester.pumpAndSettle();
      },
    );

    testWidgets('an answer "verified" without the login is a problem, not a '
        'sign in', (tester) async {
      final adapter = _backend(
        status: (_) => jsonAnswer('{"verified": true}', 200),
      );
      final store = MemoryTokenStore();
      final router = await _openVerify(tester, adapter, store: store);

      await _wait(tester, 3);

      expect(store.session, isNull);
      expect(_address(router), startsWith('/verify-email'));
      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.error);
      expect(banner.message, 'Something went wrong. Try again.');
      // It asks again: the backend may be right the next time.
      await _wait(tester, 3);
      expect(_asks(adapter), hasLength(2));
    });

    testWidgets('leaving the page stops the questions', (tester) async {
      final adapter = _backend();
      final router = await _openVerify(tester, adapter);
      await _wait(tester, 6);
      expect(_asks(adapter), hasLength(2));

      router.go(AppRoutes.register);
      await tester.pump();
      await _wait(tester, 30);

      // A question that came after the page was closed would try to draw a page
      // that is gone, and Flutter would report it.
      expect(_asks(adapter), hasLength(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('an answer that comes after the user left does nothing', (
      tester,
    ) async {
      // The link is opened, but the user went back to Register before the answer.
      final backend = _slowBackend(body: _verified);
      final store = MemoryTokenStore();
      final router = await _openVerify(tester, backend.adapter, store: store);
      await _wait(tester, 3);
      expect(_asks(backend.adapter), hasLength(1));

      router.go(AppRoutes.register);
      await tester.pump();
      backend.answerNow.complete();
      await _settleABit(tester);

      // The email is verified, and the user can log in as usual: nothing is saved
      // and nothing breaks.
      expect(store.session, isNull);
      expect(_address(router), AppRoutes.register);
      expect(tester.takeException(), isNull);
    });

    testWidgets('two questions never run together', (tester) async {
      final backend = _slowBackend();
      await _openVerify(tester, backend.adapter);
      await _wait(tester, 3);
      expect(_asks(backend.adapter), hasLength(1)); // on its way

      // The app comes back to the front while the question is on its way.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await _wait(tester, 10);
      expect(_asks(backend.adapter), hasLength(1));

      // The answer comes: the next question is planned 3 seconds later.
      backend.answerNow.complete();
      await _settleABit(tester);
      await _wait(tester, 3);
      expect(_asks(backend.adapter), hasLength(2));
    });
  });

  group('the good news', () {
    // Opens the page, and lets the link be opened: it stops when the good news is on the
    // screen, so the pause before Home is not over yet.
    Future<({FakeHttpAdapter adapter, MemoryTokenStore store, GoRouter router})>
    openGoodNews(WidgetTester tester) async {
      final adapter = _backend(status: (_) => jsonAnswer(_verified, 200));
      final store = MemoryTokenStore();
      final router = await _openVerify(tester, adapter, store: store);
      // The page that waits has its back arrow.
      expect(_backArrow, findsOneWidget);
      await _wait(tester, 3);
      await _settleABit(tester);
      expect(_goodNews, findsOneWidget);
      return (adapter: adapter, store: store, router: router);
    }

    testWidgets('shows the title and the line, and nothing of the page that '
        'waits', (tester) async {
      await openGoodNews(tester);

      expect(_goodNewsLine, findsOneWidget);
      expect(find.text('Verify email'), findsOneWidget); // the top bar stays
      // Nothing of the page that waits stays: not the title with the mail, not the
      // spinner, not the links, not a banner, not the Log in button, not the arrow
      // (the user is on the way in).
      expect(find.text('Check your inbox.', findRichText: true), findsNothing);
      expect(_waitingLine, findsNothing);
      expect(_resendLink, findsNothing);
      expect(find.text('Use a different email'), findsNothing);
      expect(_logInButton, findsNothing);
      expect(find.byType(AppBanner), findsNothing);
      expect(_backArrow, findsNothing);
    });

    testWidgets('the badge stays in its place and shows a check mark in cyan', (
      tester,
    ) async {
      await openGoodNews(tester);

      final check = find.byWidgetPredicate((widget) {
        final loader = widget is SvgPicture ? widget.bytesLoader : null;
        return loader is SvgAssetLoader &&
            loader.assetName == 'assets/icons/check_badge.svg' &&
            widget is SvgPicture &&
            widget.colorFilter ==
                const ColorFilter.mode(
                  AppColors.actionPrimary,
                  BlendMode.srcIn,
                );
      });
      expect(check, findsOneWidget);
      // The mail is gone.
      expect(
        find.byWidgetPredicate((widget) {
          final loader = widget is SvgPicture ? widget.bytesLoader : null;
          return loader is SvgAssetLoader &&
              loader.assetName == 'assets/icons/mail.svg';
        }),
        findsNothing,
      );

      // The same place as the mail: 40 pixels, in the middle of the circle of 96 that
      // is 60 pixels under the top bar.
      final box = tester.getRect(check);
      expect(box.size, const Size(40, 40));
      expect(box.center.dx, closeTo(195, 0.01));
      expect(box.center.dy, closeTo(124 + 48, 0.01));
    });

    testWidgets('the word "verified" has the italic style and the cyan color', (
      tester,
    ) async {
      await openGoodNews(tester);

      final title = tester.widget<Text>(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              widget.textSpan?.toPlainText() == 'Email verified',
        ),
      );
      final spans = (title.textSpan! as TextSpan).children!.cast<TextSpan>();
      expect(spans.map((span) => span.text), ['Email ', 'verified']);
      expect(spans[1].style!.fontStyle, FontStyle.italic);
      expect(spans[1].style!.color, AppColors.actionPrimary);
    });

    testWidgets('a screen reader says the title when it comes', (tester) async {
      await openGoodNews(tester);

      final liveRegion = find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.liveRegion == true,
      );
      expect(find.descendant(of: liveRegion, matching: _goodNews), findsOne);
    });

    testWidgets('Home opens after about two seconds, not before', (
      tester,
    ) async {
      final good = await openGoodNews(tester);

      // The user can read the good news for a moment...
      await tester.pump(const Duration(milliseconds: 1500));
      expect(_goodNews, findsOneWidget);
      expect(good.store.session, isNull);

      // ...and then the app opens Home.
      await tester.pump(const Duration(milliseconds: 600));
      await _settleABit(tester);
      expect(good.store.session, _loggedIn);
      expect(_address(good.router), AppRoutes.home);
      await tester.pumpAndSettle();
    });

    testWidgets('the questions stop: coming back to the front asks nothing', (
      tester,
    ) async {
      final good = await openGoodNews(tester);
      expect(_asks(good.adapter), hasLength(1));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 500));
      expect(_asks(good.adapter), hasLength(1));

      await tester.pump(verifiedPause);
      await _settleABit(tester);
      expect(_asks(good.adapter), hasLength(1));
      await tester.pumpAndSettle();
    });

    testWidgets('the back button of the phone does nothing until Home opens', (
      tester,
    ) async {
      // Counts how many times the phone is told to close the app.
      var closed = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.pop') closed++;
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      final adapter = _backend(status: (_) => jsonAnswer(_verified, 200));
      await _openVerify(tester, adapter);

      // While the page waits, the button leaves the page as it does on any first page.
      await tester.binding.handlePopRoute();
      expect(closed, 1);

      // The link is opened: the good news is on the screen, and the button does nothing.
      await _wait(tester, 3);
      await _settleABit(tester);
      expect(_goodNews, findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(closed, 1);
      expect(_goodNews, findsOneWidget);

      await tester.pump(verifiedPause);
      await _settleABit(tester);
      await tester.pumpAndSettle();
    });

    testWidgets('the user leaves during the good news: nothing is saved and '
        'nothing breaks', (tester) async {
      final good = await openGoodNews(tester);

      // The old page is removed when its leaving animation is over (a few frames, like
      // on a real phone), and its timer goes with it. Then the pause passes.
      good.router.go(AppRoutes.register);
      await tester.pumpAndSettle();
      await tester.pump(verifiedPause);
      await _settleABit(tester);

      // The email is verified, and the user can log in as usual.
      expect(good.store.session, isNull);
      expect(_address(good.router), AppRoutes.register);
      expect(tester.takeException(), isNull);
    });
  });

  group('the app goes to the background and comes back', () {
    testWidgets('it does not ask while it is away, and asks at once when it '
        'comes back', (tester) async {
      final adapter = _backend();
      await _openVerify(tester, adapter);
      await _wait(tester, 3);
      expect(_asks(adapter), hasLength(1));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await _wait(tester, 30);
      expect(_asks(adapter), hasLength(1));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settleABit(tester);
      expect(
        _asks(adapter),
        hasLength(2),
      ); // at once, without waiting 3 seconds

      // And then it goes on, every 3 seconds.
      await _wait(tester, 3);
      expect(_asks(adapter), hasLength(3));
    });

    testWidgets('a link that was opened while the user was away: the page goes '
        'on the moment they come back', (tester) async {
      var linkOpened = false;
      final adapter = _backend(
        status: (_) => jsonAnswer(linkOpened ? _verified : _notYet, 200),
      );
      final store = MemoryTokenStore();
      final router = await _openVerify(tester, adapter, store: store);
      await _wait(tester, 3);

      // The user opens their email app, taps the link in a browser, and comes back.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      linkOpened = true;
      await _wait(tester, 20);
      expect(store.session, isNull);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settleABit(tester);
      await _settleABit(tester);

      // The good news at once, and Home a moment later.
      expect(_goodNews, findsOneWidget);
      expect(store.session, isNull);
      await tester.pump(verifiedPause);
      await _settleABit(tester);
      expect(store.session, _loggedIn);
      expect(_address(router), AppRoutes.home);
      await tester.pumpAndSettle();
    });

    testWidgets('a question that ends while the app is away does not plan the '
        'next one', (tester) async {
      final backend = _slowBackend();
      final adapter = backend.adapter;
      await _openVerify(tester, adapter);
      await _wait(tester, 3);
      expect(_asks(adapter), hasLength(1));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      backend.answerNow.complete();
      await _settleABit(tester);
      await _wait(tester, 30);

      expect(_asks(adapter), hasLength(1));
    });

    testWidgets('a short pause of the app (inactive) changes nothing', (
      tester,
    ) async {
      final adapter = _backend();
      await _openVerify(tester, adapter);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await _wait(tester, 6);

      expect(_asks(adapter), hasLength(2));
    });

    testWidgets('coming back to a page without the secret asks nothing', (
      tester,
    ) async {
      final adapter = _backend();
      await _openVerify(tester, adapter, waitToken: null);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _wait(tester, 10);

      expect(_asks(adapter), isEmpty);
    });
  });

  group('asking less often', () {
    testWidgets('every 3 seconds for about 2 minutes, then every 10 seconds', (
      tester,
    ) async {
      final adapter = _backend();
      await _openVerify(tester, adapter);

      await _wait(tester, 120);
      expect(_asks(adapter), hasLength(fastAsks));

      // The next question is 10 seconds after the last one, not 3.
      await _wait(tester, 9);
      expect(_asks(adapter), hasLength(fastAsks));
      await _wait(tester, 1);
      expect(_asks(adapter), hasLength(fastAsks + 1));
      await _wait(tester, 10);
      expect(_asks(adapter), hasLength(fastAsks + 2));
    });
  });

  group('a problem while the page waits', () {
    testWidgets('no network: a banner, and it goes when the next question '
        'works', (tester) async {
      var serverIsOff = true;
      final adapter = FakeHttpAdapter((options) async {
        if (serverIsOff) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'The server is off (a fake, for the test).',
          );
        }
        return jsonAnswer(_notYet, 200);
      });
      await _openVerify(tester, adapter);

      await _wait(tester, 3);

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.error);
      expect(
        banner.message,
        "Can't reach the server. Check your connection and the server "
        'address.',
      );
      // The page still waits, and still asks.
      expect(_waitingLine, findsOneWidget);
      serverIsOff = false;
      await _wait(tester, 3);
      expect(find.byType(AppBanner), findsNothing);
      expect(_asks(adapter), hasLength(2));
    });

    testWidgets('a crash of the server: a banner with the sentence of the app, '
        'never the text of it', (tester) async {
      final adapter = FakeHttpAdapter((options) async {
        return ResponseBody.fromString(
          '<h1>Server Error (500)</h1>',
          500,
          headers: {
            Headers.contentTypeHeader: ['text/html'],
          },
        );
      });
      await _openVerify(tester, adapter);

      await _wait(tester, 3);

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.error);
      expect(
        banner.message,
        'The server has a problem. Try again in a moment.',
      );
      expect(find.textContaining('Server Error'), findsNothing);
    });

    testWidgets('too many tries (429): no banner, and it asks again', (
      tester,
    ) async {
      final adapter = _backend(
        status: (_) => jsonAnswer(
          '{"detail": "Request was throttled. Expected available in 30 '
          'seconds."}',
          429,
        ),
      );
      await _openVerify(tester, adapter);

      await _wait(tester, 6);

      // The user can do nothing about it, and the next question may work.
      expect(find.byType(AppBanner), findsNothing);
      expect(_waitingLine, findsOneWidget);
      expect(_asks(adapter), hasLength(2));
    });

    testWidgets('a dead secret (400): the page says it cannot go on by itself, '
        'shows Log in, and stops asking', (tester) async {
      final adapter = _backend(status: (_) => jsonAnswer(_deadSecret, 400));
      final router = await _openVerify(tester, adapter);

      await _wait(tester, 3);

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.info);
      expect(
        banner.message,
        'This page cannot go on by itself any more. Open the link in the '
        'email, then log in.',
      );
      expect(_waitingLine, findsNothing);
      expect(
        find.text(
          'We sent a verification link to $_email. Open the link in the '
          'email, then log in.',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(_container(tester).read(pendingVerificationProvider), isNull);
      // No more questions: the secret is dead.
      await _wait(tester, 30);
      expect(_asks(adapter), hasLength(1));

      // The user opens the link, comes back, and logs in as usual.
      await tester.tap(_logInButton);
      await tester.pumpAndSettle();
      expect(_address(router), AppRoutes.login);
    });

    testWidgets('the good news of a new email stays while the link is not '
        'opened', (tester) async {
      await _openVerify(tester, _backend());
      await _wait(tester, 30);
      await tester.tap(_resendLink);
      await _settleABit(tester);
      expect(find.text('A new email is on its way.'), findsOneWidget);

      // A question that finds nothing new does not take the news away.
      await _wait(tester, 3);

      expect(find.text('A new email is on its way.'), findsOneWidget);
    });
  });

  group('a page without the secret', () {
    testWidgets('asks nothing, and the Log in button opens Log in', (
      tester,
    ) async {
      final adapter = _backend();
      final router = await _openVerify(tester, adapter, waitToken: null);

      await _wait(tester, 20);

      expect(_asks(adapter), isEmpty);
      expect(_waitingLine, findsNothing);
      await tester.tap(_logInButton);
      await tester.pumpAndSettle();
      expect(_address(router), AppRoutes.login);
    });

    testWidgets('a page that was loaded again (nothing waits in memory) asks '
        'nothing', (tester) async {
      final adapter = _backend();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        location: AppRoutes.verifyEmailFor(_email),
        adapter: adapter,
        settle: false,
        settleTime: Duration.zero,
      );

      await _wait(tester, 20);

      expect(_asks(adapter), isEmpty);
      expect(_logInButton, findsOneWidget);
    });
  });

  group('Resend email', () {
    testWidgets('is pale at first, and the text counts down', (tester) async {
      await _openVerify(tester, _backend(), waitToken: null);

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

      await _wait(tester, 30);

      expect(_linkIsActive(tester), isTrue);
      expect(find.textContaining('You can resend in'), findsNothing);
      // The place of the text stays, so the page does not jump.
      expect(tester.getRect(find.text('Use a different email')), before);
    });

    testWidgets('a tap asks for a new email, says so, and starts the wait '
        'again', (tester) async {
      final adapter = _backend();
      await _openVerify(
        tester,
        adapter,
        email: 'Maya@Studio.CC',
        waitToken: null,
      );
      await tester.pump(const Duration(seconds: 30));

      await tester.tap(_resendLink);
      await _settleABit(tester);

      // What was sent: the email, in lower case.
      final request = _resends(adapter).single;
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

    testWidgets('the page keeps waiting with the same secret: the new link '
        'works for this phone too', (tester) async {
      final adapter = _backend();
      await _openVerify(tester, adapter);
      await _wait(tester, 30);
      await tester.tap(_resendLink);
      await _settleABit(tester);
      final before = _asks(adapter).length;

      await _wait(tester, 6);

      final later = _asks(adapter).skip(before).toList();
      expect(later, hasLength(2));
      expect(later.map((request) => request.data), [
        {'wait_token': _secret},
        {'wait_token': _secret},
      ]);
    });

    testWidgets('while the new email is on its way, the link is pale', (
      tester,
    ) async {
      final backend = _slowBackend(path: _resendPath);
      await _openVerify(tester, backend.adapter, waitToken: null);
      await tester.pump(const Duration(seconds: 30));

      await tester.tap(_resendLink);
      await tester.pump();
      expect(_linkIsActive(tester), isFalse);

      backend.answerNow.complete();
      await _settleABit(tester);
      expect(_resends(backend.adapter), hasLength(1));
    });

    testWidgets('no network: a banner, and the user can try again at once', (
      tester,
    ) async {
      final adapter = FakeHttpAdapter.down();
      await _openVerify(tester, adapter, waitToken: null);
      await tester.pump(const Duration(seconds: 30));

      await tester.tap(_resendLink);
      await _settleABit(tester);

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
        resend: (_) => jsonAnswer(
          '{"detail": "Request was throttled. Expected available in 60 seconds."}',
          429,
        ),
      );
      await _openVerify(tester, adapter, waitToken: null);
      await tester.pump(const Duration(seconds: 30));

      await tester.tap(_resendLink);
      await _settleABit(tester);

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

  group('the links of the page', () {
    testWidgets('*Use a different email* and the back arrow open Register', (
      tester,
    ) async {
      final router = await _openVerify(tester, _backend());

      await tester.tap(find.text('Use a different email'));
      await tester.pumpAndSettle();
      expect(_address(router), AppRoutes.register);
    });
  });
}
