import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/auth/login_page.dart';
import 'package:app/features/auth/register_page.dart';
import 'package:app/features/welcome/welcome_page.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/labeled_divider.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/social_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

/// The two lines of text at the end of the page.
Finder get _logInLine =>
    find.text('Already have an account? Log in', findRichText: true);
Finder get _termsLine => find.text(
  'By continuing, you agree to our Terms and Privacy.',
  findRichText: true,
);

/// Opens the Register page in a window of [size]. The default size is the
/// size of the Figma frame (390 x 844).
Future<void> _openRegister(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await pumpApp(tester, location: AppRoutes.register);
}

/// Checks the box of a widget. A number that is `null` is not checked (a text
/// is only as wide as its letters, so we do not check its width).
void _expectBox(
  String name,
  Rect box, {
  double? left,
  double? top,
  double? width,
  double? height,
}) {
  if (left != null) {
    expect(box.left, closeTo(left, 0.01), reason: '$name: left');
  }
  if (top != null) {
    expect(box.top, closeTo(top, 0.01), reason: '$name: top');
  }
  if (width != null) {
    expect(box.width, closeTo(width, 0.01), reason: '$name: width');
  }
  if (height != null) {
    expect(box.height, closeTo(height, 0.01), reason: '$name: height');
  }
}

void main() {
  // The texts wrap like on a phone only with the real width of the letters.
  setUpAll(loadAppFonts);

  testWidgets('shows all the texts of the Figma page', (tester) async {
    await _openRegister(tester);

    expect(find.byType(RegisterPage), findsOneWidget);
    // The top bar.
    expect(find.text('MUSIC ROOM'), findsOneWidget);
    // "Create account" is the title of the top bar and the text of the button.
    expect(find.text('Create account'), findsNWidgets(2));
    // The introduction.
    expect(find.text('Join the room', findRichText: true), findsOneWidget);
    expect(
      find.text(
        'Create an account to vote on tracks and build playlists with friends.',
      ),
      findsOneWidget,
    );
    // The 3 fields: label, hint and (for the password) the helper.
    for (final text in [
      'Display name',
      'Your name',
      'Email',
      'you@example.com',
      'Password',
      'Create a password',
      'At least 8 characters',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    // The social part and the 2 lines at the end.
    expect(find.text('OR CONNECT WITH'), findsOneWidget);
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('Facebook'), findsOneWidget);
    expect(_logInLine, findsOneWidget);
    expect(_termsLine, findsOneWidget);
  });

  testWidgets('the page has no profile button and no bottom bar', (
    tester,
  ) async {
    await _openRegister(tester);

    // A person who has no account yet has no profile.
    expect(find.byTooltip('Profile'), findsNothing);
    expect(find.byTooltip('Back'), findsOneWidget);
  });

  testWidgets('every box is where Figma puts it (390 x 844)', (tester) async {
    await _openRegister(tester);

    // The numbers come from the Figma frame `17:48555`. The frame starts with
    // the top bar (64 pixels high), then 32 pixels of space, and the groups
    // are 24 pixels apart.
    _expectBox(
      'title',
      tester.getRect(find.text('Join the room', findRichText: true)),
      left: 20,
      top: 96,
      height: 36,
    );
    _expectBox(
      'copy',
      tester.getRect(
        find.text(
          'Create an account to vote on tracks and build playlists with '
          'friends.',
        ),
      ),
      left: 20,
      top: 142,
      height: 44, // 2 lines of 22
    );

    final fields = find.byType(AppTextField);
    expect(fields, findsNWidgets(3));
    _expectBox(
      'display name field',
      tester.getRect(fields.at(0)),
      left: 20,
      top: 210,
      width: 350,
      height: 72,
    );
    _expectBox(
      'email field',
      tester.getRect(fields.at(1)),
      left: 20,
      top: 298,
      width: 350,
      height: 72,
    );
    _expectBox(
      'password field',
      tester.getRect(fields.at(2)),
      left: 20,
      top: 386,
      width: 350,
      height: 96, // the helper text is under the box
    );

    _expectBox(
      'big button',
      tester.getRect(find.byType(PrimaryButton)),
      left: 20,
      top: 506,
      width: 350,
      height: 52,
    );
    _expectBox(
      'divider',
      tester.getRect(find.byType(LabeledDivider)),
      left: 20,
      top: 582,
      width: 350,
      height: 15,
    );

    final social = find.byType(SocialButton);
    expect(social, findsNWidgets(2));
    _expectBox(
      'Google',
      tester.getRect(social.at(0)),
      left: 20,
      top: 617,
      width: 169,
      height: 48,
    );
    _expectBox(
      'Facebook',
      tester.getRect(social.at(1)),
      left: 201,
      top: 617,
      width: 169,
      height: 48,
    );

    _expectBox(
      '"Already have an account?"',
      tester.getRect(_logInLine),
      left: 20,
      top: 689,
      width: 350,
      height: 18,
    );
    _expectBox(
      '"By continuing"',
      tester.getRect(_termsLine),
      left: 20,
      top: 731,
      width: 350,
      height: 18,
    );
  });

  testWidgets('the words that Figma marks have their own look', (tester) async {
    await _openRegister(tester);

    // The pieces of a text that has pieces (`Text.rich`). We read the `Text`
    // itself: the `RichText` that it builds inside has one more wrapper.
    List<TextSpan> spansOf(String plainText) {
      final text = tester.widget<Text>(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text && widget.textSpan?.toPlainText() == plainText,
        ),
      );
      return (text.textSpan! as TextSpan).children!.cast<TextSpan>();
    }

    // "room": the italic title style, in the cyan color.
    final room = spansOf('Join the room').last;
    expect(room.text, 'room');
    expect(room.style!.fontStyle, FontStyle.italic);
    expect(room.style!.fontFamily, AppText.titleFont);
    expect(room.style!.color, AppColors.actionPrimary);

    // "Log in": the Medium weight, in the cyan color.
    final logIn = spansOf('Already have an account? Log in').last;
    expect(logIn.text, 'Log in');
    expect(logIn.style!.fontWeight, FontWeight.w500);
    expect(logIn.style!.color, AppColors.accentCyan);

    // "Terms" and "Privacy.": the main text color (the rest is soft).
    final terms = spansOf('By continuing, you agree to our Terms and Privacy.');
    expect(terms.map((s) => s.text), [
      'By continuing, you agree to our ',
      'Terms',
      ' and ',
      'Privacy.',
    ]);
    expect(terms[1].style!.color, AppColors.textPrimary);
    expect(terms[3].style!.color, AppColors.textPrimary);
  });

  testWidgets('the fields ask for the right keyboards, and the password is '
      'hidden', (tester) async {
    await _openRegister(tester);

    final boxes = find.byType(TextField);
    expect(boxes, findsNWidgets(3));

    final name = tester.widget<TextField>(boxes.at(0));
    final email = tester.widget<TextField>(boxes.at(1));
    final password = tester.widget<TextField>(boxes.at(2));

    expect(name.keyboardType, TextInputType.name);
    expect(name.textInputAction, TextInputAction.next);

    expect(email.keyboardType, TextInputType.emailAddress);
    expect(email.autocorrect, isFalse);
    expect(email.textInputAction, TextInputAction.next);

    expect(password.obscureText, isTrue);
    expect(password.textInputAction, TextInputAction.done);
    // The eye of the password field shows the text.
    expect(find.bySemanticsLabel('Show password'), findsOneWidget);
  });

  testWidgets('on the Figma size the page does not need to scroll', (
    tester,
  ) async {
    await _openRegister(tester);

    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    expect(scroll.position.maxScrollExtent, 0);
  });

  testWidgets('on a short screen the page scrolls to the end, without an '
      'overflow', (tester) async {
    await _openRegister(tester, size: const Size(360, 640));

    // The last line is under the screen at first.
    expect(tester.getRect(_termsLine).bottom, greaterThan(640));

    await tester.ensureVisible(_termsLine);
    await tester.pumpAndSettle();

    expect(tester.getRect(_termsLine).bottom, lessThanOrEqualTo(640));
    // Flutter reports an overflow as an exception, so there must be none.
    expect(tester.takeException(), isNull);
  });

  testWidgets('Google and Facebook look active, and do nothing yet', (
    tester,
  ) async {
    await _openRegister(tester);

    // Active: a disabled button has no action.
    for (final button in tester.widgetList<SocialButton>(
      find.byType(SocialButton),
    )) {
      expect(button.onPressed, isNotNull, reason: button.provider.title);
    }

    await tester.tap(find.text('Google'));
    await tester.tap(find.text('Facebook'));
    await tester.pumpAndSettle();

    // We are still on the page, and nothing went wrong.
    expect(find.byType(RegisterPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the word "Log in" is a link to the Log in page', (tester) async {
    await _openRegister(tester);

    await tester.tapOnText(find.textRange.ofSubstring('Log in'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(RegisterPage), findsNothing);
  });

  testWidgets('the back arrow goes to the Welcome page', (tester) async {
    await _openRegister(tester);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.byType(RegisterPage), findsNothing);
  });
}
