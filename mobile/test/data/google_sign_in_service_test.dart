import 'dart:async';

import 'package:app/data/google_sign_in_service.dart';
import 'package:app/data/social_sign_in_cancelled.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

class _FakePlatform extends GoogleSignInPlatform {
  _FakePlatform({required this.phone});

  final bool phone;

  final initCalls = <InitParameters>[];
  int signOutCalls = 0;
  final authenticateCalls = <AuthenticateParameters>[];
  final events = StreamController<AuthenticationEvent>.broadcast();

  String? idToken = 'id-token-1';

  Object? error;

  @override
  Future<void> init(InitParameters params) async => initCalls.add(params);

  @override
  bool supportsAuthenticate() => phone;

  @override
  Future<AuthenticationResults> authenticate(
    AuthenticateParameters params,
  ) async {
    authenticateCalls.add(params);
    final problem = error;
    if (problem != null) throw problem;
    return AuthenticationResults(
      user: const GoogleSignInUserData(email: 'maya@gmail.com', id: '1'),
      authenticationTokens: AuthenticationTokenData(idToken: idToken),
    );
  }

  @override
  Stream<AuthenticationEvent>? get authenticationEvents => events.stream;

  @override
  Future<AuthenticationResults?>? attemptLightweightAuthentication(
    AttemptLightweightAuthenticationParameters params,
  ) => null;

  @override
  bool authorizationRequiresUserInteraction() => false;

  @override
  Future<ClientAuthorizationTokenData?> clientAuthorizationTokensForScopes(
    ClientAuthorizationTokensForScopesParameters params,
  ) async => null;

  @override
  Future<ServerAuthorizationTokenData?> serverAuthorizationTokensForScopes(
    ServerAuthorizationTokensForScopesParameters params,
  ) async => null;

  @override
  Future<void> signOut(SignOutParams params) async => signOutCalls++;

  @override
  Future<void> disconnect(DisconnectParams params) async {}
}

AuthenticationEventSignIn _signedIn(String? idToken) {
  return AuthenticationEventSignIn(
    user: const GoogleSignInUserData(email: 'maya@gmail.com', id: '1'),
    authenticationTokens: AuthenticationTokenData(idToken: idToken),
  );
}

({PluginGoogleSignInService service, _FakePlatform platform}) _start({
  bool phone = true,
}) {
  final platform = _FakePlatform(phone: phone);
  GoogleSignInPlatform.instance = platform;
  return (
    service: PluginGoogleSignInService(clientId: 'web-client.example'),
    platform: platform,
  );
}

void main() {
  test(
    'without --dart-define there is no client ID: the real sign-in is off',
    () {
      expect(googleClientId, isEmpty);
    },
  );

  group('needsRenderedButton', () {
    test('a phone has its own button', () {
      expect(_start(phone: true).service.needsRenderedButton, isFalse);
    });

    test('the web needs the button that Google draws', () {
      expect(_start(phone: false).service.needsRenderedButton, isTrue);
    });
  });

  group('ready', () {
    test(
      'starts the plugin once, with the web client as the server client',
      () async {
        final app = _start();

        await app.service.ready;
        await app.service.ready;
        await app.service.signIn();

        expect(app.platform.initCalls, hasLength(1));
        expect(
          app.platform.initCalls.single.serverClientId,
          'web-client.example',
        );
        expect(app.platform.initCalls.single.clientId, isNull);
      },
    );
  });

  group('signIn (a phone)', () {
    test('gives the ID token of the account that the user chose', () async {
      final app = _start();

      expect(await app.service.signIn(), 'id-token-1');
      expect(app.platform.authenticateCalls.single.scopeHint, ['email']);
    });

    test('a user who closes the window is a cancel, not a problem', () async {
      final app = _start();
      app.platform.error = const GoogleSignInException(
        code: GoogleSignInExceptionCode.canceled,
      );

      expect(app.service.signIn(), throwsA(isA<SocialSignInCancelled>()));
    });

    test('another problem of Google is thrown as it is', () async {
      final app = _start();
      app.platform.error = const GoogleSignInException(
        code: GoogleSignInExceptionCode.clientConfigurationError,
      );

      await expectLater(
        app.service.signIn(),
        throwsA(
          isA<GoogleSignInException>().having(
            (e) => e.code,
            'code',
            GoogleSignInExceptionCode.clientConfigurationError,
          ),
        ),
      );
    });

    test('an answer without an ID token is a problem', () async {
      final app = _start();
      app.platform.idToken = null;

      expect(app.service.signIn(), throwsStateError);
    });

    test('the web cannot start from our button, and asks nobody', () async {
      final app = _start(phone: false);

      await expectLater(app.service.signIn(), throwsUnsupportedError);
      expect(app.platform.authenticateCalls, isEmpty);
    });
  });

  group('signOut', () {
    test('makes the plugin forget the account (and starts it if it was not '
        'started)', () async {
      final app = _start();

      await app.service.signOut();

      expect(app.platform.initCalls, hasLength(1));
      expect(app.platform.signOutCalls, 1);
    });
  });

  group('tokens (the web)', () {
    test(
      'gives the ID token of every sign-in of the button of Google',
      () async {
        final app = _start(phone: false);
        final tokens = <String>[];
        final listening = app.service.tokens.listen(tokens.add);
        addTearDown(listening.cancel);
        await app.service.ready;

        app.platform.events.add(_signedIn('id-token-a'));
        await pumpEventQueue();
        app.platform.events.add(_signedIn('id-token-b'));
        await pumpEventQueue();

        expect(tokens, ['id-token-a', 'id-token-b']);
      },
    );

    test(
      'is the same stream every time, for any number of listeners',
      () async {
        final app = _start(phone: false);
        final first = <String>[];
        final second = <String>[];
        final a = app.service.tokens.listen(first.add);
        final b = app.service.tokens.listen(second.add);
        addTearDown(a.cancel);
        addTearDown(b.cancel);
        await app.service.ready;

        expect(identical(app.service.tokens, app.service.tokens), isTrue);
        app.platform.events.add(_signedIn('id-token-a'));
        await pumpEventQueue();

        expect(first, ['id-token-a']);
        expect(second, ['id-token-a']);
      },
    );

    test('a sign-out, a problem and an empty token give nothing, and the '
        'stream goes on', () async {
      final app = _start(phone: false);
      final tokens = <String>[];
      final listening = app.service.tokens.listen(tokens.add);
      addTearDown(listening.cancel);
      await app.service.ready;

      app.platform.events.add(AuthenticationEventSignOut());
      app.platform.events.add(
        const AuthenticationEventException(
          GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
        ),
      );
      app.platform.events.add(_signedIn(null));
      app.platform.events.add(_signedIn('id-token-after'));
      await pumpEventQueue();

      expect(tokens, ['id-token-after']);
    });
  });
}
