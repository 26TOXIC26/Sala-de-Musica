import 'dart:async';
import 'dart:convert';

import 'package:app/app/router/app_routes.dart';
import 'package:app/data/google_sign_in_service.dart';
import 'package:app/data/social_sign_in_cancelled.dart';
import 'package:app/data/social_token_source.dart';
import 'package:app/features/settings/linked_accounts_card.dart';
import 'package:app/shared/widgets/google_rendered_button.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_google_sign_in_service.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The link of a Google account in Settings (subject V.1: *once the user has an account on your platform, the
// application must allow them to link their network account*). The backend links it with the same
// `POST auth/social/` as the log in, sent with the login, and `auth/me/` says what is linked.

/// A source of tokens whose window of Google is closed by the user.
class _ClosedWindow implements SocialTokenSource {
  @override
  Future<String?> tokenFor(String provider) async =>
      throw const SocialSignInCancelled();
}

FakeAuthBackend _backend() => FakeAuthBackend()
  ..validAccess = fakeLogin.accessToken
  ..validRefresh = fakeLogin.refreshToken;

Future<void> _open(
  WidgetTester tester,
  FakeAuthBackend backend, {
  List<Override> overrides = const [],
  bool signedIn = true,
}) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await pumpApp(
    tester,
    location: AppRoutes.settings,
    signedIn: signedIn,
    adapter: backend.adapter,
    overrides: overrides,
  );
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Finder get _link => find.widgetWithText(PrimaryButton, 'Link');

PrimaryButton _linkButton(WidgetTester tester) =>
    tester.widget<PrimaryButton>(_link);

bool _linked(WidgetTester tester) => tester
    .widget<LinkedAccountsCard>(find.byType(LinkedAccountsCard))
    .googleLinked;

String? _snack(WidgetTester tester) {
  final snack = find.byType(SnackBar);
  if (snack.evaluate().isEmpty) return null;
  return (tester.widget<SnackBar>(snack).content as Text).data;
}

void main() {
  setUpAll(loadAppFonts);

  group('what is linked comes from the backend', () {
    testWidgets('nothing linked: the button Link, active', (tester) async {
      final backend = _backend();
      await _open(tester, backend);

      // (The check of the saved login at the start asks `auth/me/` too.)
      expect(backend.meCalls, greaterThanOrEqualTo(1));
      expect(_linked(tester), isFalse);
      expect(_linkButton(tester).onPressed, isNotNull);
      // (The page has other pills: the one of the connection.)
      expect(find.text('Linked'), findsNothing);
    });

    testWidgets(
      'a linked Google: the pill Linked, and the email of the Google account (not the one of the user)',
      (tester) async {
        final backend = _backend()
          ..linkedAccounts = [
            {'provider': 'google', 'email': 'maya.music@gmail.com'},
          ];
        await _open(tester, backend);

        expect(_linked(tester), isTrue);
        expect(find.text('Linked'), findsOneWidget);
        expect(find.text('maya.music@gmail.com'), findsOneWidget);
        expect(_link, findsNothing);
      },
    );

    testWidgets(
      'a Google linked before the backend kept its email: Linked, with no email',
      (tester) async {
        final backend = _backend()
          ..linkedAccounts = [
            {'provider': 'google', 'email': null},
          ];
        await _open(tester, backend);

        expect(find.text('Linked'), findsOneWidget);
        final card = tester.widget<LinkedAccountsCard>(
          find.byType(LinkedAccountsCard),
        );
        expect(card.email, isNull);
      },
    );

    testWidgets(
      'while the backend has not said, Link is pale (no Link that turns into Linked)',
      (tester) async {
        final backend = _backend();
        final gate = Completer<void>();
        var mes = 0;
        final slow = FakeHttpAdapter((options) async {
          // The first `auth/me/` is the check of the saved login at the start; the second one is the
          // card.
          if (options.path == 'auth/me/' && ++mes == 2) await gate.future;
          return backend.adapter.fetch(options, null, null);
        });
        tester.view.physicalSize = const Size(390, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await pumpApp(
          tester,
          location: AppRoutes.settings,
          signedIn: true,
          adapter: slow,
          settle: false,
        );
        await _settle(tester);
        expect(mes, 2);

        expect(_linkButton(tester).onPressed, isNull);

        gate.complete();
        await _settle(tester);
        expect(_linkButton(tester).onPressed, isNotNull);
      },
    );

    testWidgets(
      'before the log in: nothing to link, Link is pale, and the backend is not asked',
      (tester) async {
        final backend = _backend();
        await _open(tester, backend, signedIn: false);

        expect(_linkButton(tester).onPressed, isNull);
        expect(backend.meCalls, 0);
        expect(backend.log.where((line) => line.contains('auth/me/')), isEmpty);
      },
    );
  });

  group('the link', () {
    testWidgets(
      'with no Google client ID (the dev token): the Google account of the email of the user is linked',
      (tester) async {
        final backend = _backend();
        await _open(tester, backend);

        await tester.tap(_link);
        await _settle(tester);

        expect(backend.linkBodies, [
          {'provider': 'google', 'token': 'dev-google-token:maya@studio.cc'},
        ]);
        // Sent with the login: a link, not a log in.
        expect(
          backend.log.where((line) => line.startsWith('POST auth/social/')),
          ['POST auth/social/ Bearer ${fakeLogin.accessToken}'],
        );
        expect(_linked(tester), isTrue);
        expect(find.text('Linked'), findsOneWidget);
        expect(find.text('maya@studio.cc'), findsOneWidget);
        expect(_snack(tester), 'Google account linked.');
      },
    );

    testWidgets(
      'on a phone with Google: the window of Google gives the token that is linked',
      (tester) async {
        final backend = _backend();
        final google = FakeGoogleSignInService(token: 'google-id-token-42');
        await _open(
          tester,
          backend,
          overrides: [googleSignInServiceProvider.overrideWithValue(google)],
        );

        await tester.tap(_link);
        await _settle(tester);

        expect(google.signInCalls, 1);
        expect(backend.linkBodies.single['token'], 'google-id-token-42');
        expect(_linked(tester), isTrue);
        expect(find.text('google.user@gmail.com'), findsOneWidget);
      },
    );

    testWidgets(
      'on the web: the button that Google draws is in the card, and its token is linked',
      (tester) async {
        final backend = _backend();
        final google = FakeGoogleSignInService(needsRenderedButton: true);
        await _open(
          tester,
          backend,
          overrides: [googleSignInServiceProvider.overrideWithValue(google)],
        );

        expect(find.byKey(renderedGoogleButtonKey), findsOneWidget);
        expect(_link, findsNothing);
        expect(google.hasListener, isTrue);

        google.giveToken('google-id-token-web');
        await _settle(tester);

        expect(google.signInCalls, 0);
        expect(backend.linkBodies.single['token'], 'google-id-token-web');
        expect(_linked(tester), isTrue);
        // Linked: the button of Google is gone, and so is its listener.
        expect(find.byKey(renderedGoogleButtonKey), findsNothing);
        expect(google.hasListener, isFalse);
      },
    );

    testWidgets(
      'a Google account that is linked to another account of Music Room: the user is told, nothing changes',
      (tester) async {
        final backend = _backend()
          ..linkAnswer = (options) async => jsonAnswer(
            jsonEncode({
              'error':
                  'This social account is already linked to another profile.',
            }),
            400,
          );
        await _open(tester, backend);

        await tester.tap(_link);
        await _settle(tester);

        expect(
          _snack(tester),
          'This Google account is already linked to another Music Room account.',
        );
        expect(_linked(tester), isFalse);
        expect(_linkButton(tester).onPressed, isNotNull);
      },
    );

    testWidgets('a token that Google or the backend refuses: try again', (
      tester,
    ) async {
      final backend = _backend()
        ..linkAnswer = (options) async =>
            jsonAnswer('{"error": "Failed to verify google token."}', 400);
      await _open(tester, backend);

      await tester.tap(_link);
      await _settle(tester);

      expect(_snack(tester), 'Could not link Google. Try again.');
      expect(_linked(tester), isFalse);
    });

    testWidgets('no network: the sentence of the network', (tester) async {
      final backend = _backend()
        ..linkAnswer = (options) async => throw DioException.connectionError(
          requestOptions: options,
          reason: 'down',
        );
      await _open(tester, backend);

      await tester.tap(_link);
      await _settle(tester);

      expect(_snack(tester), isNotNull);
      expect(_snack(tester), isNot('Google account linked.'));
      expect(_linked(tester), isFalse);
    });

    testWidgets(
      'the user closes the window of Google: nothing is sent, nothing is said',
      (tester) async {
        final backend = _backend();
        await _open(
          tester,
          backend,
          overrides: [
            socialTokenSourceProvider.overrideWithValue(_ClosedWindow()),
          ],
        );

        await tester.tap(_link);
        await _settle(tester);

        expect(backend.linkBodies, isEmpty);
        expect(_snack(tester), isNull);
        expect(_linkButton(tester).onPressed, isNotNull);
      },
    );

    testWidgets(
      'while it links: a spinner, and a second tap sends nothing more',
      (tester) async {
        final gate = Completer<void>();
        final backend = _backend();
        backend.linkAnswer = (options) async {
          await gate.future;
          backend.linkedAccounts = [
            {'provider': 'google', 'email': 'maya@studio.cc'},
          ];
          return jsonAnswer(
            jsonEncode({
              'message': 'Google account linked successfully.',
              'user': {
                'email': 'maya@studio.cc',
                'linked_providers': ['google'],
                'linked_accounts': [
                  {'provider': 'google', 'email': 'maya@studio.cc'},
                ],
              },
            }),
            200,
          );
        };
        await _open(tester, backend);

        await tester.tap(_link);
        await _settle(tester);
        expect(_linkButton(tester).isLoading, isTrue);
        expect(_linkButton(tester).onPressed, isNull);
        await tester.tap(_link, warnIfMissed: false);
        await _settle(tester);

        gate.complete();
        await _settle(tester);

        expect(backend.linkBodies, hasLength(1));
        expect(_linked(tester), isTrue);
      },
    );
  });
}
