import 'package:app/app/router/app_routes.dart';
import 'package:app/features/auth/register_page.dart';
import 'package:app/features/welcome/welcome_page.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

const _nameMessage = 'Write your name.';
const _emailEmptyMessage = 'Write your email address.';
const _emailMessage = 'This is not a valid email address.';
const _passwordMessage = 'Use at least 8 characters.';
const _passwordHelper = 'At least 8 characters';

Finder get _name => find.byType(TextField).at(0);
Finder get _email => find.byType(TextField).at(1);
Finder get _password => find.byType(TextField).at(2);

Future<void> _openRegister(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await pumpApp(tester, location: AppRoutes.register);
}

Future<void> _typeAndLeave(
  WidgetTester tester,
  Finder field,
  String text, {
  TextInputAction action = TextInputAction.next,
}) async {
  await tester.enterText(field, text);
  await tester.testTextInput.receiveAction(action);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

PrimaryButton _bigButton(WidgetTester tester) {
  return tester.widget<PrimaryButton>(find.byType(PrimaryButton));
}

double _bigButtonTop(WidgetTester tester) {
  return tester.getTopLeft(find.byType(PrimaryButton)).dy;
}

Future<void> _fillAllFine(WidgetTester tester) async {
  await _type(tester, _name, 'Maya');
  await _type(tester, _email, 'maya@studio.cc');
  await _type(tester, _password, 'secret1234');
}

void main() {
  setUpAll(loadAppFonts);

  group('at first', () {
    testWidgets('no message, and the big button is pale and does nothing', (
      tester,
    ) async {
      await _openRegister(tester);

      for (final message in [
        _nameMessage,
        _emailEmptyMessage,
        _emailMessage,
        _passwordMessage,
      ]) {
        expect(find.text(message), findsNothing, reason: message);
      }
      expect(find.text(_passwordHelper), findsOneWidget);

      expect(_bigButton(tester).onPressed, isNull);
    });

    testWidgets('a tap on the pale button changes nothing', (tester) async {
      await _openRegister(tester);

      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();

      expect(find.byType(RegisterPage), findsOneWidget);
      expect(find.text(_nameMessage), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('when a message shows', () {
    testWidgets('not while the user is still writing in the field', (
      tester,
    ) async {
      await _openRegister(tester);

      await _type(tester, _email, 'abc');

      expect(find.text(_emailMessage), findsNothing);
    });

    testWidgets('the name: empty or only spaces', (tester) async {
      await _openRegister(tester);

      await _typeAndLeave(tester, _name, '   ');

      expect(find.text(_nameMessage), findsOneWidget);
    });

    testWidgets('leaving an empty field is enough', (tester) async {
      await _openRegister(tester);

      await tester.tap(_name);
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();

      expect(find.text(_nameMessage), findsOneWidget);
    });

    testWidgets('the email: empty, and wrong', (tester) async {
      await _openRegister(tester);

      await tester.tap(_email);
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      expect(find.text(_emailEmptyMessage), findsOneWidget);

      await tester.tap(_email);
      await _typeAndLeave(tester, _email, 'maya@studio');
      expect(find.text(_emailEmptyMessage), findsNothing);
      expect(find.text(_emailMessage), findsOneWidget);
    });

    testWidgets('the password: too short', (tester) async {
      await _openRegister(tester);

      await _typeAndLeave(
        tester,
        _password,
        '1234567',
        action: TextInputAction.done,
      );

      expect(find.text(_passwordMessage), findsOneWidget);
    });

    testWidgets('only the field that was left shows its message', (
      tester,
    ) async {
      await _openRegister(tester);

      await _typeAndLeave(tester, _email, 'abc');

      expect(find.text(_emailMessage), findsOneWidget);
      expect(find.text(_nameMessage), findsNothing);
      expect(find.text(_passwordMessage), findsNothing);
    });

    testWidgets('the key *next* moves the cursor to the next field', (
      tester,
    ) async {
      await _openRegister(tester);

      await _typeAndLeave(tester, _name, 'Maya');

      final email = tester.widget<EditableText>(
        find.descendant(of: _email, matching: find.byType(EditableText)),
      );
      expect(email.focusNode.hasFocus, isTrue);
    });
  });

  group('after the user left a field', () {
    testWidgets('the message goes when the value is fine, and comes back', (
      tester,
    ) async {
      await _openRegister(tester);
      await _typeAndLeave(tester, _email, 'abc');
      expect(find.text(_emailMessage), findsOneWidget);

      await _type(tester, _email, 'maya@studio.cc');
      expect(find.text(_emailMessage), findsNothing);

      await _type(tester, _email, 'maya@');
      expect(find.text(_emailMessage), findsOneWidget);
    });

    testWidgets('the password message takes the place of the helper', (
      tester,
    ) async {
      await _openRegister(tester);
      expect(find.text(_passwordHelper), findsOneWidget);

      await _typeAndLeave(
        tester,
        _password,
        '123',
        action: TextInputAction.done,
      );
      expect(find.text(_passwordMessage), findsOneWidget);
      expect(find.text(_passwordHelper), findsNothing);

      await _type(tester, _password, 'secret1234');
      expect(find.text(_passwordMessage), findsNothing);
      expect(find.text(_passwordHelper), findsOneWidget);
    });
  });

  group('the layout', () {
    testWidgets('a message under the name or the email moves the rest down by '
        '24, and the password message does not move it', (tester) async {
      await _openRegister(tester);
      expect(_bigButtonTop(tester), closeTo(506, 0.01));

      await _typeAndLeave(tester, _name, '');
      expect(_bigButtonTop(tester), closeTo(506 + 24, 0.01));

      await _typeAndLeave(tester, _email, 'abc');
      expect(_bigButtonTop(tester), closeTo(506 + 48, 0.01));

      await _typeAndLeave(
        tester,
        _password,
        '123',
        action: TextInputAction.done,
      );
      expect(_bigButtonTop(tester), closeTo(506 + 48, 0.01));
      expect(tester.takeException(), isNull);
    });
  });

  group('the big button', () {
    testWidgets('wakes up when the 3 values are fine', (tester) async {
      await _openRegister(tester);

      await _fillAllFine(tester);

      expect(_bigButton(tester).onPressed, isNotNull);
      expect(find.text(_nameMessage), findsNothing);
      expect(find.text(_emailMessage), findsNothing);
      expect(find.text(_passwordMessage), findsNothing);
    });

    testWidgets('is pale again when one value is not fine anymore', (
      tester,
    ) async {
      await _openRegister(tester);
      await _fillAllFine(tester);
      expect(_bigButton(tester).onPressed, isNotNull);

      await _type(tester, _password, '1234567');
      expect(_bigButton(tester).onPressed, isNull);

      await _type(tester, _password, '12345678');
      expect(_bigButton(tester).onPressed, isNotNull);

      await _type(tester, _name, '   ');
      expect(_bigButton(tester).onPressed, isNull);
    });

    testWidgets('2 good values out of 3 are not enough', (tester) async {
      await _openRegister(tester);

      await _type(tester, _name, 'Maya');
      await _type(tester, _email, 'maya@studio.cc');
      expect(_bigButton(tester).onPressed, isNull);

      await _type(tester, _password, 'secret1234');
      expect(_bigButton(tester).onPressed, isNotNull);
    });

    testWidgets('spaces around the name and the email do not matter', (
      tester,
    ) async {
      await _openRegister(tester);

      await _type(tester, _name, '  Maya  ');
      await _type(tester, _email, '  maya@studio.cc  ');
      await _type(tester, _password, 'secret1234');

      expect(_bigButton(tester).onPressed, isNotNull);
    });
  });

  testWidgets('leaving the page while the cursor is in a field does not break '
      'anything', (tester) async {
    await _openRegister(tester);

    await tester.tap(_name);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
