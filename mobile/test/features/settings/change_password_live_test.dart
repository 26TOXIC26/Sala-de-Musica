import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/features/settings/change_password_sheet.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/memory_token_store.dart';
import '../../helpers/pump_app.dart';

// What the Change password sheet does (mini phase 2.3): it sends the current and
// the new password, closes itself, and shows what the backend refuses. The look
// is tested in `change_password_sheet_test.dart`.

// What the real backend answers when a field is refused (checked on the real
// backend in 2.3). The answers for a good change and for a wrong current
// password come from `FakeAuthBackend`.
const _shortPassword =
    '{"new_password": ["Ensure this field has at least 8 characters."]}';
const _blankCurrent = '{"old_password": ["This field may not be blank."]}';

Finder get _sheet => find.byType(ChangePasswordSheet);

Finder _inSheet(Finder finder) => find.descendant(of: _sheet, matching: finder);

/// The 3 fields of the sheet, from the top: current, new, confirm.
Finder _box(int index) => _inSheet(find.byType(TextField)).at(index);
Finder _field(int index) => _inSheet(find.byType(AppTextField)).at(index);
Finder get _button => _inSheet(find.byType(PrimaryButton));
Finder get _banner => _inSheet(find.byType(AppBanner));

Finder _text(String text) => _inSheet(find.text(text));

/// A fake backend with the login of a test user (`fakeLogin`).
FakeAuthBackend _backendOfTheLogin() {
  return FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
}

/// The calls that went to `auth/change-password/`.
List<String> _changeCalls(FakeAuthBackend backend) => backend.log
    .where((line) => line.contains('auth/change-password/'))
    .toList();

/// Opens Settings as a user who is signed in (in the window of Figma, 390 x 844)
/// and taps the row *Change password*.
Future<GoRouter> _openSheet(
  WidgetTester tester,
  HttpClientAdapter adapter, {
  MemoryTokenStore? store,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final router = await pumpApp(
    tester,
    location: AppRoutes.settings,
    signedIn: true,
    adapter: adapter,
    tokenStore: store,
  );
  await tester.tap(find.text('Change password'));
  await tester.pumpAndSettle();
  return router;
}

/// Types the 3 values. The right current password of the fake backend is
/// `OldSecret123`.
Future<void> _fill(
  WidgetTester tester, {
  String current = 'OldSecret123',
  String password = 'NewSecret456',
  String? confirm,
}) async {
  await tester.enterText(_box(0), current);
  await tester.enterText(_box(1), password);
  await tester.enterText(_box(2), confirm ?? password);
  await tester.pump();
}

/// Taps the big button and waits until everything is quiet.
Future<void> _update(WidgetTester tester) async {
  await tester.tap(_button);
  await tester.pumpAndSettle();
}

/// A fake backend whose `auth/change-password/` waits until the test says
/// "answer now". Everything else (the check of the login when the app starts)
/// is answered at once.
({FakeHttpAdapter adapter, Completer<void> answerNow, List<String> sent})
_slowBackend(FakeAuthBackend backend, {bool fails = false}) {
  final answerNow = Completer<void>();
  final sent = <String>[];
  final adapter = FakeHttpAdapter((options) async {
    if (options.path == 'auth/change-password/') {
      sent.add(options.path);
      await answerNow.future;
      // The server goes off while we wait.
      if (fails) {
        throw DioException.connectionError(
          requestOptions: options,
          reason: 'The server is off (a fake, for the test).',
        );
      }
    }
    return backend.adapter.fetch(options, null, null);
  });
  return (adapter: adapter, answerNow: answerNow, sent: sent);
}

void main() {
  // The texts need the real width of the fonts (see `loadAppFonts`).
  setUpAll(loadAppFonts);

  group('a good change', () {
    testWidgets('sends the 2 passwords with the login, closes the sheet, and '
        'the page says Password updated.', (tester) async {
      final backend = _backendOfTheLogin();
      final store = MemoryTokenStore(fakeLogin);
      final router = await _openSheet(tester, backend.adapter, store: store);
      await _fill(tester);

      await _update(tester);

      expect(_changeCalls(backend), [
        'POST auth/change-password/ Bearer test-access-token',
      ]);
      expect(backend.changePasswordBodies, [
        {'old_password': 'OldSecret123', 'new_password': 'NewSecret456'},
      ]);
      expect(backend.password, 'NewSecret456');
      expect(_sheet, findsNothing);
      expect(find.text('Password updated.'), findsOneWidget);
      // The user stays where they were, and stays logged in: the change ended
      // every login of the user (gap G19), and this phone keeps the new login of
      // the answer (no refresh, no log out).
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.settings,
      );
      expect(
        store.session,
        AuthSession(
          accessToken: backend.validAccess,
          refreshToken: backend.validRefresh,
        ),
      );
      expect(store.session, isNot(fakeLogin));
      expect(backend.refreshCalls, 0);
      expect(backend.logoutBodies, isEmpty);
    });

    testWidgets('the passwords go as they were typed (spaces too), and the new '
        'one is the one of its own field', (tester) async {
      final backend = _backendOfTheLogin();
      await _openSheet(tester, backend.adapter);
      // The second field has other spaces: the spaces at the ends do not count
      // for the comparison, but the backend must get what is in the new field.
      await _fill(
        tester,
        current: ' OldSecret123 ',
        password: ' NewSecret456 ',
        confirm: 'NewSecret456  ',
      );

      await _update(tester);

      expect(backend.changePasswordBodies.single, {
        'old_password': ' OldSecret123 ',
        'new_password': ' NewSecret456 ',
      });
    });

    testWidgets('the snack bar is only for a good change', (tester) async {
      final backend = _backendOfTheLogin();
      await _openSheet(tester, backend.adapter);
      await _fill(tester, current: 'wrong-one');

      await _update(tester);

      expect(find.text('Password updated.'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('what the backend refuses', () {
    testWidgets('a wrong current password: the message is under the first '
        'field, and the sheet stays with what the user typed', (tester) async {
      final backend = _backendOfTheLogin();
      final store = MemoryTokenStore(fakeLogin);
      await _openSheet(tester, backend.adapter, store: store);
      await _fill(tester, current: 'not-my-password');

      await _update(tester);

      expect(_sheet, findsOneWidget);
      // The message is a part of the first field (it is 24 higher).
      expect(
        find.descendant(
          of: _field(0),
          matching: find.text('Incorrect current password.'),
        ),
        findsOneWidget,
      );
      expect(tester.getRect(_field(0)).height, 72 + 24);
      expect(_banner, findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      // Nothing was lost: the 3 texts and the login are still there.
      expect(
        tester.widget<TextField>(_box(0)).controller!.text,
        'not-my-password',
      );
      expect(
        tester.widget<TextField>(_box(1)).controller!.text,
        'NewSecret456',
      );
      expect(
        tester.widget<TextField>(_box(2)).controller!.text,
        'NewSecret456',
      );
      expect(store.session, fakeLogin);
      expect(backend.password, 'OldSecret123', reason: 'nothing was changed');
      // The button works again.
      expect(tester.widget<PrimaryButton>(_button).isLoading, isFalse);
      expect(tester.widget<PrimaryButton>(_button).onPressed, isNotNull);
      expect(tester.widget<TextField>(_box(0)).enabled, isTrue);
    });

    testWidgets('the message goes away when the user writes in a field, and a '
        'second try with the right password works', (tester) async {
      final backend = _backendOfTheLogin();
      await _openSheet(tester, backend.adapter);
      await _fill(tester, current: 'not-my-password');
      await _update(tester);
      expect(_text('Incorrect current password.'), findsOneWidget);

      await tester.enterText(_box(0), 'OldSecret123');
      await tester.pump();
      expect(_text('Incorrect current password.'), findsNothing);

      await _update(tester);

      expect(_sheet, findsNothing);
      expect(find.text('Password updated.'), findsOneWidget);
      expect(backend.changePasswordBodies, hasLength(2));
      expect(backend.password, 'NewSecret456');
    });

    testWidgets('the message goes away when the user writes in another '
        'field too (it was about the old values)', (tester) async {
      final backend = _backendOfTheLogin();
      await _openSheet(tester, backend.adapter);
      await _fill(tester, current: 'not-my-password');
      await _update(tester);
      expect(_text('Incorrect current password.'), findsOneWidget);

      await tester.enterText(_box(2), 'NewSecret4567');
      await tester.pump();

      expect(_text('Incorrect current password.'), findsNothing);
    });

    testWidgets('a new password that the backend refuses: the message is under '
        'the new password', (tester) async {
      await _openSheet(tester, FakeHttpAdapter.answers(400, _shortPassword));
      await _fill(tester);

      await _update(tester);

      expect(_sheet, findsOneWidget);
      expect(
        find.descendant(
          of: _field(1),
          matching: find.text('Ensure this field has at least 8 characters.'),
        ),
        findsOneWidget,
      );
      expect(_banner, findsNothing);
      // The message takes the place of the helper.
      expect(_text('At least 8 characters'), findsNothing);
      expect(find.text('Incorrect current password.'), findsNothing);
    });

    testWidgets('a current password that the backend refuses as a field: the '
        'message is under the current password', (tester) async {
      await _openSheet(tester, FakeHttpAdapter.answers(400, _blankCurrent));
      await _fill(tester);

      await _update(tester);

      expect(
        find.descendant(
          of: _field(0),
          matching: find.text('This field may not be blank.'),
        ),
        findsOneWidget,
      );
      expect(_banner, findsNothing);
    });
  });

  group('a problem that is not about a field', () {
    testWidgets('the server is off: a banner between the fields and the '
        'button, and the sheet stays', (tester) async {
      await _openSheet(tester, FakeHttpAdapter.downAfterStart());
      await _fill(tester);

      await _update(tester);

      expect(_sheet, findsOneWidget);
      expect(
        find.descendant(
          of: _banner,
          matching: find.text(
            "Can't reach the server. Check your connection and the server "
            'address.',
          ),
        ),
        findsOneWidget,
      );
      // Figma has no banner in this sheet: ours is under the last field (28 as
      // the gap to the button before) and 20 above the button.
      final banner = tester.getRect(_banner);
      expect(
        banner.top,
        greaterThanOrEqualTo(tester.getRect(_field(2)).bottom),
      );
      expect(tester.getRect(_button).top - banner.bottom, 20);
      expect(tester.widget<AppBanner>(_banner).kind, AppBannerKind.error);
      // The texts are still there, and the button works again.
      expect(
        tester.widget<TextField>(_box(1)).controller!.text,
        'NewSecret456',
      );
      expect(tester.widget<PrimaryButton>(_button).isLoading, isFalse);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a crash of the server: the banner of the app, not the text of '
        'the server', (tester) async {
      await _openSheet(
        tester,
        FakeHttpAdapter.answers(
          500,
          '<html><body>Server Error (500)</body></html>',
          'text/html',
        ),
      );
      await _fill(tester);

      await _update(tester);

      expect(
        find.descendant(
          of: _banner,
          matching: find.text(
            'The server has a problem. Try again in a moment.',
          ),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Server Error'), findsNothing);
    });

    testWidgets('a login that is dead: the banner says to log in again', (
      tester,
    ) async {
      final backend = _backendOfTheLogin();
      final store = MemoryTokenStore(fakeLogin);
      await _openSheet(tester, backend.adapter, store: store);
      // The backend does not know the tokens any more (and the refresh token is
      // refused too), so the login cannot be renewed.
      backend
        ..validAccess = 'other-access'
        ..validRefresh = 'other-refresh';
      await _fill(tester);

      await _update(tester);

      expect(
        find.descendant(
          of: _banner,
          matching: find.text('Please log in again.'),
        ),
        findsOneWidget,
      );
      expect(_sheet, findsOneWidget);
      expect(store.session, isNull, reason: 'the dead login was cleared');
    });

    testWidgets('the banner goes away when the user writes in a field', (
      tester,
    ) async {
      await _openSheet(tester, FakeHttpAdapter.downAfterStart());
      await _fill(tester);
      await _update(tester);
      expect(_banner, findsOneWidget);

      await tester.enterText(_box(0), 'OldSecret1234');
      await tester.pump();

      expect(_banner, findsNothing);
    });
  });

  group('while it waits for the backend', () {
    testWidgets('the button shows a spinner, the fields are pale, and a second '
        'tap sends nothing; the answer closes the sheet', (tester) async {
      final backend = _backendOfTheLogin();
      final slow = _slowBackend(backend);
      await _openSheet(tester, slow.adapter);
      await _fill(tester);

      await tester.tap(_button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.widget<PrimaryButton>(_button).isLoading, isTrue);
      for (var i = 0; i < 3; i++) {
        expect(tester.widget<TextField>(_box(i)).enabled, isFalse);
      }
      await tester.tap(_button, warnIfMissed: false);
      await tester.pump();
      expect(slow.sent, hasLength(1), reason: 'only the first tap sent a call');

      slow.answerNow.complete();
      await tester.pumpAndSettle();

      expect(backend.changePasswordBodies, hasLength(1));
      expect(_sheet, findsNothing);
      expect(find.text('Password updated.'), findsOneWidget);
    });

    testWidgets('two quick taps (in the same frame) send only one call', (
      tester,
    ) async {
      final backend = _backendOfTheLogin();
      final slow = _slowBackend(backend);
      await _openSheet(tester, slow.adapter);
      await _fill(tester);

      await tester.tap(_button);
      await tester.tap(_button, warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(slow.sent, hasLength(1));
      slow.answerNow.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('the arrow, the dimmed page and the back button of the phone '
        'do not close the sheet', (tester) async {
      final backend = _backendOfTheLogin();
      final slow = _slowBackend(backend);
      await _openSheet(tester, slow.adapter);
      await _fill(tester);
      await tester.tap(_button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      await tester.tap(find.byTooltip('Close'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(_sheet, findsOneWidget, reason: 'the arrow');

      await tester.tapAt(const Offset(195, 60));
      await tester.pump(const Duration(milliseconds: 400));
      expect(_sheet, findsOneWidget, reason: 'the dimmed page');

      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 400));
      expect(_sheet, findsOneWidget, reason: 'the back button');

      slow.answerNow.complete();
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
    });

    testWidgets('the profile button does nothing', (tester) async {
      final backend = _backendOfTheLogin();
      final slow = _slowBackend(backend);
      final router = await _openSheet(tester, slow.adapter);
      await _fill(tester);
      await tester.tap(_button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      await tester.tap(
        find.descendant(of: _sheet, matching: find.byTooltip('Profile')),
      );
      await tester.pump(const Duration(milliseconds: 400));

      expect(_sheet, findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.settings,
      );

      slow.answerNow.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('a sheet that is swiped down while it waits: the answer comes '
        'later and nothing breaks (and no message)', (tester) async {
      final backend = _backendOfTheLogin();
      final slow = _slowBackend(backend);
      final store = MemoryTokenStore(fakeLogin);
      await _openSheet(tester, slow.adapter, store: store);
      await _fill(tester);
      await tester.tap(_button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      await tester.drag(
        find.descendant(of: _sheet, matching: find.byType(AppTopBar)),
        const Offset(0, 500),
      );
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);

      slow.answerNow.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(SnackBar), findsNothing);
      // The new login of the answer is saved anyway: without it, this phone
      // would be logged out at its next refresh (gap G19).
      expect(
        store.session,
        AuthSession(
          accessToken: backend.validAccess,
          refreshToken: backend.validRefresh,
        ),
      );
    });
  });

  group('a sheet that is gone when the answer is a problem', () {
    testWidgets('swiped down while it waits, and the server is off when it '
        'answers: nothing breaks, no message', (tester) async {
      final backend = _backendOfTheLogin();
      final slow = _slowBackend(backend, fails: true);
      await _openSheet(tester, slow.adapter);
      await _fill(tester);
      await tester.tap(_button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      await tester.drag(
        find.descendant(of: _sheet, matching: find.byType(AppTopBar)),
        const Offset(0, 500),
      );
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);

      slow.answerNow.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('the keyboard and the other ways out', () {
    testWidgets('Enter in the last field sends the passwords when the 3 values '
        'are fine', (tester) async {
      final backend = _backendOfTheLogin();
      await _openSheet(tester, backend.adapter);
      await _fill(tester);

      await tester.tap(_box(2));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(backend.changePasswordBodies, hasLength(1));
      expect(_sheet, findsNothing);
    });

    testWidgets('Enter sends nothing while a value is not fine', (
      tester,
    ) async {
      final backend = _backendOfTheLogin();
      await _openSheet(tester, backend.adapter);
      await _fill(tester, confirm: 'something else');

      await tester.tap(_box(2));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(backend.changePasswordBodies, isEmpty);
      expect(_sheet, findsOneWidget);
    });

    testWidgets('the arrow closes the sheet and sends nothing', (tester) async {
      final backend = _backendOfTheLogin();
      await _openSheet(tester, backend.adapter);
      await _fill(tester);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(_sheet, findsNothing);
      expect(backend.changePasswordBodies, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('the profile button closes the sheet and opens the Profile '
        'tab', (tester) async {
      final backend = _backendOfTheLogin();
      final router = await _openSheet(tester, backend.adapter);

      await tester.tap(
        find.descendant(of: _sheet, matching: find.byTooltip('Profile')),
      );
      await tester.pumpAndSettle();

      expect(_sheet, findsNothing);
      expect(router.routeInformationProvider.value.uri.path, AppRoutes.profile);
      expect(backend.changePasswordBodies, isEmpty);
    });
  });
}
