import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/core/api/client_info.dart';
import 'package:app/core/config/server_address.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/google_sign_in_service.dart';
import 'package:app/features/settings/device_card.dart';
import 'package:app/features/settings/linked_accounts_card.dart';
import 'package:app/features/settings/security_card.dart';
import 'package:app/features/welcome/welcome_page.dart';
import 'package:app/shared/widgets/app_card.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/secondary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_google_sign_in_service.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/memory_token_store.dart';
import '../../helpers/pump_app.dart';

String _fieldText(WidgetTester tester) {
  return tester.widget<TextField>(find.byType(TextField)).controller!.text;
}

Future<void> _letItRun(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _typeAndSave(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.text('Save'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  group('Log out', () {
    List<String> logoutCalls(FakeAuthBackend backend) =>
        backend.log.where((line) => line.contains('auth/logout/')).toList();

    FakeAuthBackend backendOfTheLogin() {
      return FakeAuthBackend()
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken;
    }

    Future<GoRouter> openSignedIn(
      WidgetTester tester, {
      required HttpClientAdapter adapter,
      MemoryTokenStore? store,
      FakeGoogleSignInService? google,
    }) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      return pumpApp(
        tester,
        location: AppRoutes.settings,
        signedIn: true,
        adapter: adapter,
        tokenStore: store,
        overrides: [
          if (google != null)
            googleSignInServiceProvider.overrideWithValue(google),
        ],
      );
    }

    testWidgets('sends the refresh token, clears the login and opens Welcome', (
      tester,
    ) async {
      final backend = backendOfTheLogin();
      final store = MemoryTokenStore(fakeLogin);
      final router = await openSignedIn(
        tester,
        adapter: backend.adapter,
        store: store,
      );

      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();

      expect(logoutCalls(backend), [
        'POST auth/logout/ Bearer test-access-token',
      ]);
      expect(backend.logoutBodies, ['test-refresh-token']);
      expect(store.session, isNull);
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, AppRoutes.welcome);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('after it, the Back button of the phone cannot bring the '
        'Settings of the old login back (the login is gone)', (tester) async {
      final backend = backendOfTheLogin();
      final store = MemoryTokenStore(fakeLogin);
      await openSignedIn(tester, adapter: backend.adapter, store: store);

      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(WelcomePage)));
      router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(find.byType(WelcomePage), findsOneWidget);
    });

    testWidgets('while it works: a spinner on the button, and a second tap '
        'sends nothing', (tester) async {
      final answerNow = Completer<void>();
      final backend = backendOfTheLogin();
      var logoutRequests = 0;
      await openSignedIn(
        tester,
        adapter: FakeHttpAdapter((options) async {
          if (options.path == 'auth/logout/') {
            logoutRequests++;
            await answerNow.future;
          }
          return backend.adapter.fetch(options, null, null);
        }),
      );

      await tester.tap(find.text('Log out'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final button = tester.widget<SecondaryButton>(
        find.byType(SecondaryButton).last,
      );
      expect(button.isLoading, isTrue);
      expect(button.onPressed, isNull);
      await tester.tap(find.byType(SecondaryButton).last, warnIfMissed: false);
      await tester.pump();
      expect(logoutRequests, 1, reason: 'only the first tap sent a call');

      answerNow.complete();
      await tester.pumpAndSettle();
      expect(backend.logoutBodies, hasLength(1));
      expect(find.byType(WelcomePage), findsOneWidget);
    });

    testWidgets('two quick taps (in the same frame) send only one call', (
      tester,
    ) async {
      final answerNow = Completer<void>();
      final backend = backendOfTheLogin();
      var logoutRequests = 0;
      await openSignedIn(
        tester,
        adapter: FakeHttpAdapter((options) async {
          if (options.path == 'auth/logout/') {
            logoutRequests++;
            await answerNow.future;
          }
          return backend.adapter.fetch(options, null, null);
        }),
      );

      await tester.tap(find.text('Log out'));
      await tester.tap(find.text('Log out'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(logoutRequests, 1);
      answerNow.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('no network: logged out on the phone, and a message says that '
        'the server was not told', (tester) async {
      final store = MemoryTokenStore(fakeLogin);
      await openSignedIn(
        tester,
        adapter: FakeHttpAdapter.downAfterStart(),
        store: store,
      );

      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();

      expect(store.session, isNull);
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(
        find.text(
          'Logged out on this phone only: the server could not be told.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the backend says that the refresh token was already dead: '
        'logged out, no message', (tester) async {
      final backend = backendOfTheLogin()..validRefresh = 'another-refresh';
      final store = MemoryTokenStore(fakeLogin);
      await openSignedIn(tester, adapter: backend.adapter, store: store);

      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();

      expect(store.session, isNull);
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a user who is not signed in: Welcome, and nothing is sent', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final backend = backendOfTheLogin();
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        signedIn: false,
        adapter: backend.adapter,
      );

      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();

      expect(logoutCalls(backend), isEmpty);
      expect(find.byType(WelcomePage), findsOneWidget);
    });

    testWidgets('the Google account is forgotten, and a Google that never '
        'answers does not keep the user on the page', (tester) async {
      final google = FakeGoogleSignInService()
        ..signOutWaits = Completer<void>();
      final backend = backendOfTheLogin();
      await openSignedIn(tester, adapter: backend.adapter, google: google);

      await tester.tap(find.text('Log out'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(google.signOutCalls, 1);
      expect(find.byType(WelcomePage), findsOneWidget);
    });
  });

  group('the other cards', () {
    void tallWindow(WidgetTester tester) {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }

    testWidgets('come after the Server card in the order of Figma, 16 pixels '
        'apart, and 350 wide', (tester) async {
      tallWindow(tester);
      await pumpApp(tester, location: AppRoutes.settings);

      final server = tester.getRect(find.byType(AppCard).first);
      final linked = tester.getRect(find.byType(LinkedAccountsCard));
      final security = tester.getRect(find.byType(SecurityCard));
      final device = tester.getRect(find.byType(ThisDeviceCard));
      final logOut = tester.getRect(find.byType(SecondaryButton).last);

      expect(server.left, 20);
      expect(server.width, 350);
      for (final card in [linked, security, device, logOut]) {
        expect(card.left, 20);
        expect(card.width, 350);
      }
      expect(linked.top - server.bottom, 16);
      expect(security.top - linked.bottom, 16);
      expect(device.top - security.bottom, 16);
      expect(logOut.top - device.bottom, 16);
      expect(
        tester.getRect(find.byType(Scaffold)).bottom,
        greaterThan(logOut.bottom + 32),
      );
    });

    testWidgets('have the heights of Figma (Linked accounts has only Google, '
        'so it is shorter)', (tester) async {
      tallWindow(tester);
      await pumpApp(tester, location: AppRoutes.settings);

      expect(tester.getSize(find.byType(LinkedAccountsCard)).height, 108);
      expect(tester.getSize(find.byType(SecurityCard)).height, 140);
      expect(tester.getSize(find.byType(ThisDeviceCard)).height, 214);
    });

    testWidgets('have the texts of Figma', (tester) async {
      tallWindow(tester);
      await pumpApp(tester, location: AppRoutes.settings);

      for (final text in [
        'Linked accounts',
        'Google',
        'Link',
        'Security',
        'Change password',
        'Email verified',
        'This device',
        'Platform',
        'Device',
        'App version',
        'We send these with every action so the server can keep a log.',
        'Log out',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('have no Facebook', (tester) async {
      tallWindow(tester);
      await pumpApp(tester, location: AppRoutes.settings);

      expect(find.textContaining('Facebook'), findsNothing);
    });

    testWidgets('Google shows the button Link until the page knows that it is '
        'linked', (tester) async {
      tallWindow(tester);
      await pumpApp(tester, location: AppRoutes.settings);

      expect(find.text('Linked'), findsNothing);
      expect(find.text('Link'), findsOneWidget);
    });

    testWidgets('the button Log out is the danger button of Figma: 350 x 52, '
        'with the arrow', (tester) async {
      tallWindow(tester);
      await pumpApp(tester, location: AppRoutes.settings);

      final button = tester.widget<SecondaryButton>(
        find.byType(SecondaryButton).last,
      );
      expect(button.label, 'Log out');
      expect(button.kind, SecondaryButtonKind.danger);
      expect(button.iconAsset, 'assets/icons/log_out.svg');
      expect(
        tester.getSize(find.byType(SecondaryButton).last),
        const Size(350, 52),
      );
    });

    testWidgets('This device shows what the app sends with every call', (
      tester,
    ) async {
      tallWindow(tester);
      await pumpApp(tester, location: AppRoutes.settings);

      for (final text in ['Android', 'Pixel 8', '0.1.0']) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(top('Android'), top('Platform'));
      expect(top('Pixel 8'), top('Device'));
      expect(top('0.1.0'), top('App version'));
      expect(find.text('1.0.0'), findsNothing);
    });

    testWidgets('the values are written as the backend gets them (cleaned, as '
        'in the headers)', (tester) async {
      tallWindow(tester);
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        clientInfo: const ClientInfo(
          platform: 'Web',
          deviceModel: 'Chrome  on L\u00ednux\n x86_64',
          appVersion: '2.0.0',
        ),
      );

      expect(find.text('Web'), findsOneWidget);
      expect(find.text('Chrome on Lnux x86_64'), findsOneWidget);
      expect(find.text('2.0.0'), findsOneWidget);
    });

    testWidgets(
      'Change password looks active; before the log in there is '
      'nothing to link, so Link is pale (link_google_test.dart has the link)',
      (tester) async {
        tallWindow(tester);
        await pumpApp(tester, location: AppRoutes.settings);

        expect(
          tester
              .widget<PrimaryButton>(find.widgetWithText(PrimaryButton, 'Link'))
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<SecurityCard>(find.byType(SecurityCard))
              .onChangePassword,
          isNotNull,
        );
        await tester.tap(find.text('Link'), warnIfMissed: false);
        await tester.tap(find.text('Change password'));
        await tester.pumpAndSettle();
        expect(find.byType(SecurityCard), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a short screen scrolls down to the button Log out', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await pumpApp(tester, location: AppRoutes.settings);

      await tester.scrollUntilVisible(
        find.text('Log out'),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      expect(find.text('Log out'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('shows the Server card of the design', (tester) async {
    await pumpApp(tester, location: AppRoutes.settings);

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Server'), findsOneWidget);
    expect(find.text('Server address'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Use default'), findsOneWidget);
    expect(find.text('Only change this for testing.'), findsOneWidget);
  });

  testWidgets('the field has the size of the Figma field, on a phone and on a '
      'computer', (tester) async {
    for (final platform in [TargetPlatform.android, TargetPlatform.linux]) {
      debugDefaultTargetPlatformOverride = platform;
      try {
        await pumpApp(tester, location: AppRoutes.settings);

        final box = tester.getRect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).color ==
                    AppColors.surfaceTextField,
          ),
        );
        final text = tester.getRect(find.byType(EditableText));

        expect(box.height, 48, reason: '$platform: height');
        expect(text.left - box.left, 16, reason: '$platform: left');
        expect(box.right - text.right, 14, reason: '$platform: right');
        expect(text.top - box.top, 13, reason: '$platform: top');
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    }
  });

  testWidgets('the field starts with the default address', (tester) async {
    await pumpApp(tester, location: AppRoutes.settings);

    expect(_fieldText(tester), defaultServerAddressForThisDevice());
  });

  testWidgets('the field starts with the saved address', (tester) async {
    final preferences = await fakePreferences({
      serverAddressKey: 'http://192.168.1.20:8000',
    });
    await pumpApp(
      tester,
      location: AppRoutes.settings,
      preferences: preferences,
    );

    expect(_fieldText(tester), 'http://192.168.1.20:8000');
  });

  testWidgets('Save keeps a good address on the device (cleaned)', (
    tester,
  ) async {
    final preferences = await fakePreferences();
    await pumpApp(
      tester,
      location: AppRoutes.settings,
      preferences: preferences,
    );

    await _typeAndSave(tester, '  http://192.168.1.20:8000/  ');

    expect(preferences.getString(serverAddressKey), 'http://192.168.1.20:8000');
    expect(_fieldText(tester), 'http://192.168.1.20:8000');
    expect(find.text('Saved.'), findsOneWidget);
  });

  testWidgets('Save also works with the Done key of the keyboard', (
    tester,
  ) async {
    final preferences = await fakePreferences();
    await pumpApp(
      tester,
      location: AppRoutes.settings,
      preferences: preferences,
    );

    await tester.enterText(find.byType(TextField), 'http://10.0.2.2:8000');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(preferences.getString(serverAddressKey), 'http://10.0.2.2:8000');
    expect(find.text('Saved.'), findsOneWidget);
  });

  testWidgets(
    'a text that is not an address shows an error and saves nothing',
    (tester) async {
      final preferences = await fakePreferences();
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        preferences: preferences,
      );

      await _typeAndSave(tester, 'localhost:8000');

      expect(
        find.text('The address must start with http:// or https://'),
        findsOneWidget,
      );
      expect(find.text('Saved.'), findsNothing);
      expect(preferences.containsKey(serverAddressKey), isFalse);
    },
  );

  testWidgets('typing again removes the old message', (tester) async {
    await pumpApp(tester, location: AppRoutes.settings);
    await _typeAndSave(tester, 'nonsense');
    expect(
      find.text('The address must start with http:// or https://'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), 'http://localhost:8000');
    await tester.pump();

    expect(
      find.text('The address must start with http:// or https://'),
      findsNothing,
    );
  });

  testWidgets('Use default forgets the saved address', (tester) async {
    final preferences = await fakePreferences({
      serverAddressKey: 'http://192.168.1.20:8000',
    });
    await pumpApp(
      tester,
      location: AppRoutes.settings,
      preferences: preferences,
    );

    await tester.tap(find.text('Use default'));
    await tester.pumpAndSettle();

    expect(preferences.containsKey(serverAddressKey), isFalse);
    expect(_fieldText(tester), defaultServerAddressForThisDevice());
    expect(find.text('Back to the default address.'), findsOneWidget);
  });

  testWidgets(
    'after the app is closed and opened again, the address is still there',
    (tester) async {
      final preferences = await fakePreferences();
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        preferences: preferences,
      );
      await _typeAndSave(tester, 'http://192.168.1.20:8000');

      await tester.pumpWidget(const SizedBox.shrink());
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        preferences: preferences,
      );

      expect(_fieldText(tester), 'http://192.168.1.20:8000');
    },
  );

  group('Test connection', () {
    testWidgets('is in the card, and shows no result at first', (tester) async {
      await pumpApp(tester, location: AppRoutes.settings);

      expect(find.text('Test connection'), findsOneWidget);
      expect(find.text('Connected'), findsNothing);
      expect(find.text("Can't reach the server"), findsNothing);
      expect(find.text('Testing…'), findsNothing);
    });

    testWidgets('is under the field and above the Save buttons, like Figma', (
      tester,
    ) async {
      await pumpApp(tester, location: AppRoutes.settings);

      final field = tester.getCenter(find.byType(TextField)).dy;
      final test = tester.getCenter(find.text('Test connection')).dy;
      final save = tester.getCenter(find.text('Save')).dy;
      expect(test, greaterThan(field));
      expect(save, greaterThan(test));
    });

    testWidgets('says Connected when the backend answers, even with a 401', (
      tester,
    ) async {
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        adapter: FakeHttpAdapter.answers(401),
      );

      await tester.tap(find.text('Test connection'));
      await tester.pumpAndSettle();

      expect(find.text('Connected'), findsOneWidget);
      expect(find.text("Can't reach the server"), findsNothing);
    });

    testWidgets("says Can't reach the server when nothing answers", (
      tester,
    ) async {
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        adapter: FakeHttpAdapter.down(),
      );

      await tester.tap(find.text('Test connection'));
      await tester.pumpAndSettle();

      expect(find.text("Can't reach the server"), findsOneWidget);
      expect(find.text('Connected'), findsNothing);
    });

    testWidgets('tests the address of the field, with the 3 headers', (
      tester,
    ) async {
      final adapter = FakeHttpAdapter.answers(401);
      final preferences = await fakePreferences();
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        preferences: preferences,
        adapter: adapter,
      );

      await tester.enterText(
        find.byType(TextField),
        '  http://192.168.1.20:8000/  ',
      );
      await tester.tap(find.text('Test connection'));
      await tester.pumpAndSettle();

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.toString(), 'http://192.168.1.20:8000/api/auth/me/');
      expect(request.headers['X-Client-Platform'], 'Android');
      expect(request.headers['X-Device-Model'], 'Pixel 8');
      expect(request.headers['X-App-Version'], '0.1.0');
      expect(preferences.containsKey(serverAddressKey), isFalse);
    });

    testWidgets('does not test an address that is not valid', (tester) async {
      final adapter = FakeHttpAdapter.answers(200);
      await pumpApp(tester, location: AppRoutes.settings, adapter: adapter);

      await tester.enterText(find.byType(TextField), 'localhost:8000');
      await tester.tap(find.text('Test connection'));
      await tester.pumpAndSettle();

      expect(
        find.text('The address must start with http:// or https://'),
        findsOneWidget,
      );
      expect(adapter.requests, isEmpty);
      expect(find.text('Connected'), findsNothing);
    });

    testWidgets('shows Testing… and turns the button off while it waits', (
      tester,
    ) async {
      final answer = Completer<ResponseBody>();
      final adapter = FakeHttpAdapter((options) => answer.future);
      await pumpApp(tester, location: AppRoutes.settings, adapter: adapter);

      await tester.tap(find.text('Test connection'));
      await _letItRun(tester);

      expect(find.text('Testing…'), findsOneWidget);
      await tester.tap(find.text('Test connection'));
      await _letItRun(tester);
      expect(adapter.requests.length, 1);

      answer.complete(ResponseBody.fromString('{}', 401));
      await tester.pumpAndSettle();

      expect(find.text('Testing…'), findsNothing);
      expect(find.text('Connected'), findsOneWidget);
    });

    testWidgets('typing removes the result, and an old answer is ignored', (
      tester,
    ) async {
      final answer = Completer<ResponseBody>();
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        adapter: FakeHttpAdapter((options) => answer.future),
      );

      await tester.tap(find.text('Test connection'));
      await _letItRun(tester);
      expect(find.text('Testing…'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        'http://192.168.1.20:8000',
      );
      await tester.pump();
      expect(find.text('Testing…'), findsNothing);

      answer.complete(ResponseBody.fromString('{}', 200));
      await tester.pumpAndSettle();
      expect(find.text('Connected'), findsNothing);
    });

    testWidgets('typing also removes an old Connected', (tester) async {
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        adapter: FakeHttpAdapter.answers(200),
      );
      await tester.tap(find.text('Test connection'));
      await tester.pumpAndSettle();
      expect(find.text('Connected'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        'http://192.168.1.20:8000',
      );
      await tester.pump();

      expect(find.text('Connected'), findsNothing);
    });

    testWidgets('Use default also removes the old result', (tester) async {
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        adapter: FakeHttpAdapter.answers(200),
      );
      await tester.tap(find.text('Test connection'));
      await tester.pumpAndSettle();
      expect(find.text('Connected'), findsOneWidget);

      await tester.tap(find.text('Use default'));
      await tester.pumpAndSettle();

      expect(find.text('Connected'), findsNothing);
    });
  });
}
