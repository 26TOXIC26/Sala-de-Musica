import 'package:app/app/router/app_routes.dart';
import 'package:app/features/auth/register_page.dart';
import 'package:app/features/home/home_page.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The checks of the Register page (mini phase 1.6): a message under a field
// after the user leaves it, and a big button that waits until the 3 values are
// fine. The rules themselves are tested in `field_rules_test.dart`.

// The messages of the 3 rules.
const _nameMessage = 'Write your name.';
const _emailEmptyMessage = 'Write your email address.';
const _emailMessage = 'This is not a valid email address.';
const _passwordMessage = 'Use at least 8 characters.';
// The quiet text under the password box. A message takes its place.
const _passwordHelper = 'At least 8 characters';

// The 3 boxes, in the order of the page.
Finder get _name => find.byType(TextField).at(0);
Finder get _email => find.byType(TextField).at(1);
Finder get _password => find.byType(TextField).at(2);

/// Opens the Register page in a window of 390 x 844 (the size of the Figma
/// frame).
Future<void> _openRegister(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await pumpApp(tester, location: AppRoutes.register);
}

/// Types [text] in [field], and then presses the *next* key of the keyboard
/// (or [action]): the cursor leaves the field.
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

/// Types [text] in [field] and stays in it.
Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

/// The big "Create account" button.
PrimaryButton _bigButton(WidgetTester tester) {
  return tester.widget<PrimaryButton>(find.byType(PrimaryButton));
}

/// Where the big button is, from the top of the window.
double _bigButtonTop(WidgetTester tester) {
  return tester.getTopLeft(find.byType(PrimaryButton)).dy;
}

/// Types 3 good values.
Future<void> _fillAllFine(WidgetTester tester) async {
  await _type(tester, _name, 'Maya');
  await _type(tester, _email, 'maya@studio.cc');
  await _type(tester, _password, 'secret1234');
}

void main() {
  // The real width of the letters, so the page has the same height as on a phone.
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
      // The quiet helper is there.
      expect(find.text(_passwordHelper), findsOneWidget);

      // `null` is how Flutter says "disabled".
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

      // A tap puts the cursor in the field, and *next* takes it out. Nothing
      // was written.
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

      // The email is wrong, and the user leaves it. The name and the password
      // are empty (so wrong), but the user was never in them.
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

      // The user comes back and writes a good email: the message goes at once.
      await _type(tester, _email, 'maya@studio.cc');
      expect(find.text(_emailMessage), findsNothing);

      // And if the email gets wrong again, the message is back at once.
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
      expect(_bigButtonTop(tester), closeTo(506, 0.01)); // Figma

      // A message is 6 pixels of space and a line of 18.
      await _typeAndLeave(tester, _name, '');
      expect(_bigButtonTop(tester), closeTo(506 + 24, 0.01));

      await _typeAndLeave(tester, _email, 'abc');
      expect(_bigButtonTop(tester), closeTo(506 + 48, 0.01));

      // The helper of the password was already 24 high. The message replaces
      // it, so nothing moves.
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
      // And no message anywhere.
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

      await _type(tester, _password, '1234567'); // 7 characters
      expect(_bigButton(tester).onPressed, isNull);

      await _type(tester, _password, '12345678'); // 8 characters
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

    testWidgets(
      'does nothing yet when it is pressed (the backend comes in 1.7)',
      (tester) async {
        await _openRegister(tester);
        await _fillAllFine(tester);

        await tester.tap(find.byType(PrimaryButton));
        await tester.pumpAndSettle();

        expect(find.byType(RegisterPage), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  testWidgets('leaving the page while the cursor is in a field does not break '
      'anything', (tester) async {
    await _openRegister(tester);

    await tester.tap(_name);
    await tester.pumpAndSettle();

    // The back arrow closes the page. The field loses its cursor at the same
    // time, and the page must not try to draw itself again.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
