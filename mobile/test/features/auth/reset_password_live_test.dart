import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/features/auth/forgot_password_page.dart';
import 'package:app/features/auth/password_updated_page.dart';
import 'package:app/features/auth/reset_password_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_clipboard.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// What the Reset password page does (mini phase 1.16): it sends the code and the
// new password, opens *Password updated*, and shows what the backend refuses.
// The look is tested in `reset_password_page_test.dart`.

// What the real backend answers (checked on the real backend in 1.16).
const _changed = '{"message": "Password has been successfully reset."}';
const _invalidCode = '{"error": "Invalid reset token."}';
const _expiredCode = '{"error": "Password reset token expired."}';
const _shortPassword =
    '{"new_password": ["Ensure this field has at least 8 characters."]}';
const _blankCode = '{"token": ["This field may not be blank."]}';

Finder get _codeBox => find.byType(TextField).at(0);
Finder get _passwordBox => find.byType(TextField).at(1);
Finder get _confirmBox => find.byType(TextField).at(2);
Finder get _banner => find.byType(AppBanner);

/// A fake backend that waits until the test says "answer now".
({FakeHttpAdapter adapter, Completer<void> answerNow}) _slowBackend() {
  final answerNow = Completer<void>();
  final adapter = FakeHttpAdapter((options) async {
    await answerNow.future;
    return jsonAnswer(_changed, 200);
  });
  return (adapter: adapter, answerNow: answerNow);
}

Future<GoRouter> _openReset(
  WidgetTester tester,
  FakeHttpAdapter adapter,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  return pumpApp(tester, location: AppRoutes.resetPassword, adapter: adapter);
}

/// Types good values. The spaces around the code are on purpose (a paste can
/// bring them).
Future<void> _fill(
  WidgetTester tester, {
  String code = ' Xk3-9fT_abc ',
  String password = 'NewSecret99',
  String? confirm,
}) async {
  await tester.enterText(_codeBox, code);
  await tester.enterText(_passwordBox, password);
  await tester.enterText(_confirmBox, confirm ?? password);
  await tester.pumpAndSettle();
}

/// Taps the big button and lets a few frames pass (not for ever: a spinner never
/// stops).
Future<void> _tapReset(WidgetTester tester) async {
  await tester.tap(find.byType(PrimaryButton));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

PrimaryButton _bigButton(WidgetTester tester) {
  return tester.widget<PrimaryButton>(find.byType(PrimaryButton));
}

AppTextField _field(WidgetTester tester, int index) {
  return tester.widget<AppTextField>(find.byType(AppTextField).at(index));
}

String _address(GoRouter router) {
  return router.routeInformationProvider.value.uri.toString();
}

void main() {
  setUpAll(loadAppFonts);

  group('the big button waits for good values', () {
    testWidgets('it is active only when the 3 values are fine', (tester) async {
      await _openReset(tester, FakeHttpAdapter.answers(200, _changed));
      expect(_bigButton(tester).onPressed, isNull);

      // Only a code.
      await tester.enterText(_codeBox, 'Xk3-9fT_abc');
      await tester.pump();
      expect(_bigButton(tester).onPressed, isNull);

      // A password that is too short (7 characters).
      await tester.enterText(_passwordBox, '1234567');
      await tester.enterText(_confirmBox, '1234567');
      await tester.pump();
      expect(_bigButton(tester).onPressed, isNull);

      // A good password, and the second one is empty.
      await tester.enterText(_passwordBox, 'NewSecret99');
      await tester.enterText(_confirmBox, '');
      await tester.pump();
      expect(_bigButton(tester).onPressed, isNull);

      // A good password, and the second one is different.
      await tester.enterText(_confirmBox, 'NewSecret98');
      await tester.pump();
      expect(_bigButton(tester).onPressed, isNull);

      // The same.
      await tester.enterText(_confirmBox, 'NewSecret99');
      await tester.pump();
      expect(_bigButton(tester).onPressed, isNotNull);
    });

    testWidgets('a code of only spaces is no code', (tester) async {
      await _openReset(tester, FakeHttpAdapter.answers(200, _changed));

      await _fill(tester, code: '     ');

      expect(_bigButton(tester).onPressed, isNull);
    });

    testWidgets('spaces at the end do not make a short password long (the '
        'backend removes them)', (tester) async {
      await _openReset(tester, FakeHttpAdapter.answers(200, _changed));

      await _fill(tester, password: '1234567 ');

      expect(_bigButton(tester).onPressed, isNull);
    });
  });

  group('the messages on the phone', () {
    testWidgets('they show when the user leaves a field, not before', (
      tester,
    ) async {
      await _openReset(tester, FakeHttpAdapter.answers(200, _changed));

      await tester.enterText(_passwordBox, 'abc');
      await tester.pump();
      expect(find.text('Use at least 8 characters.'), findsNothing);

      // The *next* key takes the cursor out of the password.
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      expect(find.text('Use at least 8 characters.'), findsOneWidget);
    });

    testWidgets('an empty code asks for the code of the email', (tester) async {
      await _openReset(tester, FakeHttpAdapter.answers(200, _changed));

      await tester.tap(_codeBox);
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();

      expect(find.text('Write the code from the email.'), findsOneWidget);
    });

    testWidgets('two different passwords: the message is under the second one, '
        'and goes when they become the same', (tester) async {
      await _openReset(tester, FakeHttpAdapter.answers(200, _changed));
      await tester.enterText(_passwordBox, 'NewSecret99');
      await tester.enterText(_confirmBox, 'NewSecret98');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('The passwords do not match.'), findsOneWidget);
      expect(_field(tester, 2).errorText, 'The passwords do not match.');

      // The user changes the FIRST password to be the same.
      await tester.enterText(_passwordBox, 'NewSecret98');
      await tester.pumpAndSettle();
      expect(find.text('The passwords do not match.'), findsNothing);
    });
  });

  group('a good reset', () {
    testWidgets('sends the code (without spaces) and the new password to '
        'POST auth/reset-password/', (tester) async {
      final adapter = FakeHttpAdapter.answers(200, _changed);
      await _openReset(tester, adapter);
      await _fill(tester);

      await _tapReset(tester);

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, 'auth/reset-password/');
      expect(request.data, {
        'token': 'Xk3-9fT_abc',
        'new_password': 'NewSecret99',
      });
    });

    testWidgets('the password is sent as it was typed', (tester) async {
      final adapter = FakeHttpAdapter.answers(200, _changed);
      await _openReset(tester, adapter);
      await _fill(tester, password: ' New Secret 99 ');

      await _tapReset(tester);

      expect(
        (adapter.requests.single.data as Map)['new_password'],
        ' New Secret 99 ',
      );
    });

    testWidgets('opens the Password updated page', (tester) async {
      final router = await _openReset(
        tester,
        FakeHttpAdapter.answers(200, _changed),
      );
      await _fill(tester);

      await _tapReset(tester);
      await tester.pumpAndSettle();

      expect(find.byType(PasswordUpdatedPage), findsOneWidget);
      expect(find.byType(ResetPasswordPage), findsNothing);
      expect(_address(router), AppRoutes.passwordUpdated);
    });

    testWidgets('the done key sends it, but only when the 3 values are fine', (
      tester,
    ) async {
      final adapter = FakeHttpAdapter.answers(200, _changed);
      await _openReset(tester, adapter);

      await _fill(tester, confirm: 'Different99');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(adapter.requests, isEmpty);

      await tester.enterText(_confirmBox, 'NewSecret99');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(adapter.requests, hasLength(1));
    });
  });

  group('the Paste action', () {
    String codeText(WidgetTester tester) {
      return tester.widget<TextField>(_codeBox).controller!.text;
    }

    testWidgets('puts the text of the clipboard in the code field', (
      tester,
    ) async {
      await _openReset(tester, FakeHttpAdapter.answers(200, _changed));
      putOnClipboard(tester, '  Xk3-9fT_abc  \n');

      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();

      // The spaces around are cut: a code never has them.
      expect(codeText(tester), 'Xk3-9fT_abc');
    });

    testWidgets('an empty clipboard changes nothing', (tester) async {
      await _openReset(tester, FakeHttpAdapter.answers(200, _changed));
      await tester.enterText(_codeBox, 'abc');
      putOnClipboard(tester, null);

      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();

      expect(codeText(tester), 'abc');
    });

    testWidgets('a clipboard that cannot be read changes nothing', (
      tester,
    ) async {
      await _openReset(tester, FakeHttpAdapter.answers(200, _changed));
      await tester.enterText(_codeBox, 'abc');
      breakClipboard(tester);

      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();

      expect(codeText(tester), 'abc');
      expect(tester.takeException(), isNull);
    });

    testWidgets('a pasted code, and good passwords, make the button active', (
      tester,
    ) async {
      await _openReset(tester, FakeHttpAdapter.answers(200, _changed));
      putOnClipboard(tester, 'Xk3-9fT_abc');
      await tester.enterText(_passwordBox, 'NewSecret99');
      await tester.enterText(_confirmBox, 'NewSecret99');
      await tester.pump();
      expect(_bigButton(tester).onPressed, isNull);

      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();

      expect(_bigButton(tester).onPressed, isNotNull);
    });
  });

  group('while the backend works', () {
    testWidgets('a spinner on the button, pale fields, and one request only', (
      tester,
    ) async {
      final backend = _slowBackend();
      await _openReset(tester, backend.adapter);
      await _fill(tester);

      await _tapReset(tester);

      expect(_bigButton(tester).isLoading, isTrue);
      expect(_field(tester, 0).enabled, isFalse);
      expect(_field(tester, 1).enabled, isFalse);
      expect(_field(tester, 2).enabled, isFalse);
      // A second tap, and the keyboard, send nothing more. (The button ignores
      // taps by itself while it works, so we also call what the keyboard calls.)
      await tester.tap(find.byType(PrimaryButton), warnIfMissed: false);
      _bigButton(tester).onPressed!();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(backend.adapter.requests, hasLength(1));

      backend.answerNow.complete();
      await tester.pumpAndSettle();
      expect(find.byType(PasswordUpdatedPage), findsOneWidget);
    });

    testWidgets('leaving the page before the answer does not break anything', (
      tester,
    ) async {
      final backend = _slowBackend();
      final router = await _openReset(tester, backend.adapter);
      await _fill(tester);
      await _tapReset(tester);

      router.go(AppRoutes.forgotPassword);
      await tester.pump();
      backend.answerNow.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);
      // The user went away: the answer does not move them to another page.
      expect(find.byType(ForgotPasswordPage), findsOneWidget);
      expect(_address(router), AppRoutes.forgotPassword);
    });
  });

  group('the backend says no', () {
    testWidgets('a code that is wrong (400): the message is under the code, '
        'and the page stays', (tester) async {
      final router = await _openReset(
        tester,
        FakeHttpAdapter.answers(400, _invalidCode),
      );
      await _fill(tester);

      await _tapReset(tester);
      await tester.pumpAndSettle();

      expect(find.text('Invalid reset token.'), findsOneWidget);
      expect(_field(tester, 0).errorText, 'Invalid reset token.');
      expect(_banner, findsNothing);
      expect(find.byType(ResetPasswordPage), findsOneWidget);
      expect(_address(router), AppRoutes.resetPassword);
      // The user can try again.
      expect(_bigButton(tester).isLoading, isFalse);
      expect(_field(tester, 0).enabled, isTrue);
    });

    testWidgets('a code that is too old (400)', (tester) async {
      await _openReset(tester, FakeHttpAdapter.answers(400, _expiredCode));
      await _fill(tester);

      await _tapReset(tester);
      await tester.pumpAndSettle();

      expect(_field(tester, 0).errorText, 'Password reset token expired.');
    });

    testWidgets('the message goes away when the user writes again', (
      tester,
    ) async {
      await _openReset(tester, FakeHttpAdapter.answers(400, _invalidCode));
      await _fill(tester);
      await _tapReset(tester);
      await tester.pumpAndSettle();
      expect(find.text('Invalid reset token.'), findsOneWidget);

      await tester.enterText(_codeBox, 'another-code');
      await tester.pump();

      expect(find.text('Invalid reset token.'), findsNothing);
    });

    testWidgets('a password that the backend refuses: the message is under the '
        'password', (tester) async {
      await _openReset(tester, FakeHttpAdapter.answers(400, _shortPassword));
      await _fill(tester);

      await _tapReset(tester);
      await tester.pumpAndSettle();

      expect(
        _field(tester, 1).errorText,
        'Ensure this field has at least 8 characters.',
      );
      expect(_field(tester, 0).errorText, isNull);
    });

    testWidgets('a code field that the backend refuses (blank): under the '
        'code', (tester) async {
      await _openReset(tester, FakeHttpAdapter.answers(400, _blankCode));
      await _fill(tester);

      await _tapReset(tester);
      await tester.pumpAndSettle();

      expect(_field(tester, 0).errorText, 'This field may not be blank.');
    });

    testWidgets('no network: an error banner, and the page stays', (
      tester,
    ) async {
      await _openReset(tester, FakeHttpAdapter.down());
      await _fill(tester);

      await _tapReset(tester);
      await tester.pumpAndSettle();

      final banner = tester.widget<AppBanner>(_banner);
      expect(banner.kind, AppBannerKind.error);
      expect(banner.message, startsWith("Can't reach the server"));
      expect(find.byType(ResetPasswordPage), findsOneWidget);
      expect(_field(tester, 0).errorText, isNull);
      expect(_bigButton(tester).onPressed, isNotNull);
    });

    testWidgets('a crash of the backend (500): an error banner with the '
        'sentence of the app', (tester) async {
      await _openReset(
        tester,
        FakeHttpAdapter.answers(
          500,
          '<h1>Server Error (500)</h1>',
          'text/html',
        ),
      );
      await _fill(tester);

      await _tapReset(tester);
      await tester.pumpAndSettle();

      final banner = tester.widget<AppBanner>(_banner);
      expect(banner.kind, AppBannerKind.error);
      expect(
        banner.message,
        'The server has a problem. Try again in a moment.',
      );
    });

    testWidgets('a good try after a problem: the banner goes and the page '
        'opens', (tester) async {
      var up = false;
      final adapter = FakeHttpAdapter((options) async {
        if (!up) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'The server is off (a fake, for the test).',
          );
        }
        return jsonAnswer(_changed, 200);
      });
      final router = await _openReset(tester, adapter);
      await _fill(tester);
      await _tapReset(tester);
      await tester.pumpAndSettle();
      expect(_banner, findsOneWidget);

      up = true;
      await _tapReset(tester);
      await tester.pumpAndSettle();

      expect(_banner, findsNothing);
      expect(_address(router), AppRoutes.passwordUpdated);
    });
  });
}
