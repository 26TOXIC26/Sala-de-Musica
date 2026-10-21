import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/social_token_source.dart';
import 'package:app/features/home/home_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/social_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/memory_token_store.dart';
import '../../helpers/pump_app.dart';

// The Google and Facebook buttons (mini phase 1.18), on the 3 pages that have
// them: Welcome, Register and Log in. Each page keeps its own way to show a
// problem: Register and Log in have a banner, Welcome has none in its design, so
// it uses a snack bar.

const _answer = '''
{
  "tokens": {"refresh": "refresh-social", "access": "access-social"},
  "user": {"id": "a3b3", "email": "alice@42.fr", "display_name": "Alice",
           "avatar_url": null, "is_email_verified": true}
}
''';

const _session = AuthSession(
  accessToken: 'access-social',
  refreshToken: 'refresh-social',
);

/// A page that has the 2 buttons, and how it shows a problem.
class _Page {
  const _Page(this.name, this.location, {required this.showsInBanner});

  final String name;
  final String location;

  /// `true`: an error banner under the title. `false`: a snack bar.
  final bool showsInBanner;
}

const _pages = [
  _Page('Welcome', AppRoutes.welcome, showsInBanner: false),
  _Page('Register', AppRoutes.register, showsInBanner: true),
  _Page('Log in', AppRoutes.login, showsInBanner: true),
];

/// Opens [page] in a window that is tall enough for the 2 buttons.
Future<GoRouter> _open(
  WidgetTester tester,
  _Page page,
  FakeHttpAdapter adapter, {
  MemoryTokenStore? store,
  SocialTokenSource? source,
}) async {
  tester.view.physicalSize = const Size(390, 1100);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  return pumpApp(
    tester,
    location: page.location,
    adapter: adapter,
    tokenStore: store,
    overrides: [
      if (source != null) socialTokenSourceProvider.overrideWithValue(source),
    ],
  );
}

/// A fake backend that waits until the test says "answer now".
({FakeHttpAdapter adapter, Completer<void> answerNow}) _slowBackend() {
  final answerNow = Completer<void>();
  final adapter = FakeHttpAdapter((options) async {
    await answerNow.future;
    return jsonAnswer(_answer, 200);
  });
  return (adapter: adapter, answerNow: answerNow);
}

/// Taps a button and lets the request go out (not for ever: a spinner never
/// stops).
Future<void> _tap(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

SocialButton _button(WidgetTester tester, SocialProvider provider) {
  return tester
      .widgetList<SocialButton>(find.byType(SocialButton))
      .firstWhere((button) => button.provider == provider);
}

/// The message of the problem, wherever the page shows it.
Finder _message(_Page page, String text) {
  return page.showsInBanner
      ? find.descendant(of: find.byType(AppBanner), matching: find.text(text))
      : find.descendant(of: find.byType(SnackBar), matching: find.text(text));
}

void main() {
  setUpAll(loadAppFonts);

  for (final page in _pages) {
    group(page.name, () {
      testWidgets('Google sends the dev token, signs in and opens Home', (
        tester,
      ) async {
        final adapter = FakeHttpAdapter.answers(200, _answer);
        final store = MemoryTokenStore();
        final router = await _open(tester, page, adapter, store: store);

        await _tap(tester, 'Google');
        await tester.pumpAndSettle();

        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(request.path, 'auth/social/');
        expect(request.data, {
          'provider': 'google',
          'token': 'dev-google-token:alice@42.fr',
        });
        expect(store.session, _session);
        expect(find.byType(HomePage), findsOneWidget);
        expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
      });

      testWidgets('Facebook sends the dev token of Facebook', (tester) async {
        final adapter = FakeHttpAdapter.answers(200, _answer);
        final store = MemoryTokenStore();
        await _open(tester, page, adapter, store: store);

        await _tap(tester, 'Facebook');
        await tester.pumpAndSettle();

        expect(adapter.requests.single.data, {
          'provider': 'facebook',
          'token': 'dev-facebook-token:alice@42.fr',
        });
        expect(store.session, _session);
        expect(find.byType(HomePage), findsOneWidget);
      });

      testWidgets('two quick taps (in the same frame) send only one request', (
        tester,
      ) async {
        final backend = _slowBackend();
        await _open(tester, page, backend.adapter);

        // No `pump` between the 2 taps: the page has not drawn the pale buttons
        // yet, so the page itself must ignore the second tap.
        await tester.tap(find.text('Google'));
        await tester.tap(find.text('Google'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(backend.adapter.requests, hasLength(1));
        backend.answerNow.complete();
        await tester.pumpAndSettle();
      });

      testWidgets('while it works: a spinner on that button, and nothing else '
          'can be tapped', (tester) async {
        final backend = _slowBackend();
        await _open(tester, page, backend.adapter);

        await _tap(tester, 'Google');

        expect(_button(tester, SocialProvider.google).isLoading, isTrue);
        expect(_button(tester, SocialProvider.facebook).isLoading, isFalse);
        // Both buttons ignore taps (they are given no action).
        expect(_button(tester, SocialProvider.google).onPressed, isNull);
        expect(_button(tester, SocialProvider.facebook).onPressed, isNull);
        // A tap on the other one sends nothing.
        await tester.tap(find.text('Facebook'), warnIfMissed: false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(backend.adapter.requests, hasLength(1));

        backend.answerNow.complete();
        await tester.pumpAndSettle();
        expect(find.byType(HomePage), findsOneWidget);
      });

      testWidgets('a token that the backend refuses: a sentence, and the page '
          'stays', (tester) async {
        final router = await _open(
          tester,
          page,
          FakeHttpAdapter.answers(
            400,
            '{"error": "Failed to verify google token."}',
          ),
        );

        await _tap(tester, 'Google');
        await tester.pumpAndSettle();

        expect(
          _message(page, 'Could not sign in with Google. Try again.'),
          findsOneWidget,
        );
        expect(router.routeInformationProvider.value.uri.path, page.location);
        // The user can try again.
        expect(_button(tester, SocialProvider.google).isLoading, isFalse);
        expect(_button(tester, SocialProvider.google).onPressed, isNotNull);
        expect(_button(tester, SocialProvider.facebook).onPressed, isNotNull);
      });

      testWidgets('no network: the sentence of the app', (tester) async {
        await _open(tester, page, FakeHttpAdapter.down());

        await _tap(tester, 'Facebook');
        await tester.pumpAndSettle();

        expect(
          _message(
            page,
            "Can't reach the server. Check your connection and the server address.",
          ),
          findsOneWidget,
        );
      });

      testWidgets('a version that cannot sign in says so, and sends nothing', (
        tester,
      ) async {
        final adapter = FakeHttpAdapter.answers(200, _answer);
        await _open(tester, page, adapter, source: const NoSocialTokenSource());

        await _tap(tester, 'Google');
        await tester.pumpAndSettle();

        expect(
          _message(
            page,
            'Google sign-in is not available in this version yet.',
          ),
          findsOneWidget,
        );
        expect(adapter.requests, isEmpty);
      });

      testWidgets('leaving the page before the answer: the user is not signed '
          'in behind their back', (tester) async {
        final backend = _slowBackend();
        final store = MemoryTokenStore();
        final router = await _open(tester, page, backend.adapter, store: store);
        await _tap(tester, 'Google');

        // Another page.
        router.go(
          page.location == AppRoutes.login
              ? AppRoutes.register
              : AppRoutes.login,
        );
        await tester.pump();
        backend.answerNow.complete();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(tester.takeException(), isNull);
        expect(store.session, isNull);
        expect(find.byType(HomePage), findsNothing);
      });
    });
  }

  group('Register and Log in', () {
    for (final page in _pages.where((page) => page.showsInBanner)) {
      testWidgets('${page.name}: the form is pale while a sign-in works', (
        tester,
      ) async {
        final backend = _slowBackend();
        await _open(tester, page, backend.adapter);
        // A form with good values: its big button would be active.
        final boxes = find.byType(TextField);
        if (page.location == AppRoutes.register) {
          await tester.enterText(boxes.at(0), 'Maya');
          await tester.enterText(boxes.at(1), 'maya@studio.cc');
          await tester.enterText(boxes.at(2), 'Secret1234');
        } else {
          await tester.enterText(boxes.at(0), 'maya@studio.cc');
          await tester.enterText(boxes.at(1), 'Secret1234');
        }
        await tester.pump();
        expect(
          tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
          isNotNull,
        );

        await _tap(tester, 'Google');

        for (final field in tester.widgetList<AppTextField>(
          find.byType(AppTextField),
        )) {
          expect(field.enabled, isFalse, reason: field.label);
        }
        // The big button is not the one that works: no spinner on it, and no
        // action.
        final big = tester.widget<PrimaryButton>(find.byType(PrimaryButton));
        expect(big.isLoading, isFalse);
        expect(big.onPressed, isNull);

        backend.answerNow.complete();
        await tester.pumpAndSettle();
      });

      testWidgets('${page.name}: the banner goes away at the next try', (
        tester,
      ) async {
        var up = false;
        final adapter = FakeHttpAdapter((options) async {
          if (!up) return jsonAnswer('{"error": "Failed to verify."}', 400);
          return jsonAnswer(_answer, 200);
        });
        await _open(tester, page, adapter);

        await _tap(tester, 'Google');
        await tester.pumpAndSettle();
        expect(find.byType(AppBanner), findsOneWidget);

        up = true;
        await _tap(tester, 'Google');
        await tester.pumpAndSettle();

        expect(find.byType(AppBanner), findsNothing);
        expect(find.byType(HomePage), findsOneWidget);
      });
    }
  });
}
