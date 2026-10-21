import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/auth/verify_email_page.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The look of the Verify email page (mini phase 1.8). The numbers come from the
// Figma frame `17:48746`. What the page does is tested in
// `verify_email_live_test.dart`.

const _email = 'maya@studio.cc';

/// The title and the copy have pieces (`Text.rich`), so we look for them by
/// their whole text.
Finder get _title => find.text('Check your inbox.', findRichText: true);
Finder get _copy => find.text(
  'We sent a verification code to $_email. Copy the code from the email and '
  'paste it here.',
  findRichText: true,
);

/// Opens the page in a window of 390 x 844 (the size of the Figma frame).
Future<void> _openVerify(WidgetTester tester, {String? email = _email}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  // The page counts down 30 seconds. `settle: false` and no waiting show it at
  // the start, like the Figma frame ("You can resend in 0:30.").
  await pumpApp(
    tester,
    location: email == null
        ? AppRoutes.verifyEmail
        : AppRoutes.verifyEmailFor(email),
    settle: false,
    settleTime: Duration.zero,
  );
}

/// Checks the box of a widget. A number that is `null` is not checked.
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
  setUpAll(loadAppFonts);

  group('formatCountdown', () {
    test('writes the seconds like a clock', () {
      expect(formatCountdown(30), '0:30');
      expect(formatCountdown(9), '0:09');
      expect(formatCountdown(0), '0:00');
      expect(formatCountdown(60), '1:00');
      expect(formatCountdown(75), '1:15');
    });

    test('the wait before a new email is 30 seconds', () {
      expect(resendWaitSeconds, 30);
    });
  });

  testWidgets('shows all the texts of the Figma page', (tester) async {
    await _openVerify(tester);

    expect(find.byType(VerifyEmailPage), findsOneWidget);
    expect(find.text('MUSIC ROOM'), findsOneWidget);
    expect(find.text('Verify email'), findsNWidgets(2)); // top bar and button
    expect(_title, findsOneWidget);
    expect(_copy, findsOneWidget);
    expect(find.text('Verification code'), findsOneWidget);
    expect(find.text('Enter your code'), findsOneWidget);
    expect(find.text('Paste'), findsOneWidget);
    expect(find.text('Resend email'), findsOneWidget);
    expect(find.text('You can resend in 0:30.'), findsOneWidget);
    expect(find.text('Use a different email'), findsOneWidget);
    // A person who has no account yet has no profile.
    expect(find.byTooltip('Profile'), findsNothing);
  });

  testWidgets('every box is where Figma puts it (390 x 844)', (tester) async {
    await _openVerify(tester);

    // The frame: the top bar is 64 high, then 60 pixels of space, and the
    // groups are 28 pixels apart.
    final badge = find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).shape == BoxShape.circle,
    );
    _expectBox(
      'badge',
      tester.getRect(badge),
      left: 147, // in the middle: (390 - 96) / 2
      top: 124,
      width: 96,
      height: 96,
    );
    _expectBox('title', tester.getRect(_title), top: 244, height: 36);
    _expectBox(
      'copy',
      tester.getRect(_copy),
      left: 20,
      top: 304,
      width: 350,
      height: 44, // 2 lines of 22
    );
    _expectBox(
      'code field',
      tester.getRect(find.byType(AppTextField)),
      left: 20,
      top: 376,
      width: 350,
      height: 72,
    );
    _expectBox(
      'big button',
      tester.getRect(find.byType(PrimaryButton)),
      left: 20,
      top: 476,
      width: 350,
      height: 52,
    );
    _expectBox(
      '"Resend email"',
      tester.getRect(find.text('Resend email')),
      top: 556,
      height: 18,
    );
    _expectBox(
      '"You can resend in 0:30."',
      tester.getRect(find.text('You can resend in 0:30.')),
      top: 580,
      height: 18,
    );
    _expectBox(
      '"Use a different email"',
      tester.getRect(find.text('Use a different email')),
      top: 626,
      height: 18,
    );

    // The title, the copy and the three small texts are in the middle.
    for (final text in [
      find.text('Resend email'),
      find.text('You can resend in 0:30.'),
      find.text('Use a different email'),
    ]) {
      expect(tester.getCenter(text).dx, closeTo(195, 0.5));
    }
    expect(tester.getCenter(_title).dx, closeTo(195, 0.5));
  });

  testWidgets('the badge has the mail icon in cyan, 40 pixels wide', (
    tester,
  ) async {
    await _openVerify(tester);

    // The cyan picture is the mail (the arrow of the top bar is soft grey).
    final mail = find.byWidgetPredicate(
      (widget) =>
          widget is SvgPicture &&
          widget.colorFilter ==
              const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
    );
    expect(mail, findsOneWidget);

    final box = tester.getRect(mail);
    expect(box.size, const Size(40, 40));
    // In the middle of the circle of 96 (and of the screen).
    expect(box.center.dx, closeTo(195, 0.01));
    expect(box.center.dy, closeTo(124 + 48, 0.01));
  });

  testWidgets('the words that Figma marks have their own look', (tester) async {
    await _openVerify(tester);

    List<TextSpan> spansOf(Finder finder) {
      final text = tester.widget<Text>(
        find.ancestor(of: finder, matching: find.byType(Text)).first,
      );
      return (text.textSpan! as TextSpan).children!.cast<TextSpan>();
    }

    // "inbox.": italic and cyan.
    final inbox = spansOf(_title).last;
    expect(inbox.text, 'inbox.');
    expect(inbox.style!.fontStyle, FontStyle.italic);
    expect(inbox.style!.fontFamily, AppText.titleFont);
    expect(inbox.style!.color, AppColors.actionPrimary);

    // The email: Medium weight and the main color. The rest is soft.
    final pieces = spansOf(_copy);
    expect(pieces.map((s) => s.text), [
      'We sent a verification code to ',
      '$_email.',
      ' Copy the code from the email and paste it here.',
    ]);
    expect(pieces[1].style!.fontWeight, FontWeight.w500);
    expect(pieces[1].style!.color, AppColors.textPrimary);
  });

  testWidgets('without an email in the address the copy still makes sense', (
    tester,
  ) async {
    await _openVerify(tester, email: null);

    expect(
      find.text(
        'We sent a verification code to your email. Copy the code from the '
        'email and paste it here.',
        findRichText: true,
      ),
      findsOneWidget,
    );
  });

  testWidgets('the code field has the cursor, so it shows the cyan line', (
    tester,
  ) async {
    await _openVerify(tester);

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.focusNode!.hasFocus, isTrue);
    // A code is not a word: no spelling help.
    expect(field.autocorrect, isFalse);
    // Figma: the box has the cyan line of the focus.
    final box = tester.widget<DecoratedBox>(
      find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color ==
                AppColors.surfaceTextField,
      ),
    );
    final line = (box.decoration as BoxDecoration).border! as Border;
    expect(line.top.color, AppColors.actionPrimary);
    expect(line.top.width, 1.5);
  });

  group('the Paste action', () {
    /// Puts [text] on the (fake) clipboard of the system.
    void putOnClipboard(WidgetTester tester, String? text) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.getData') {
            return text == null ? null : <String, dynamic>{'text': text};
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
    }

    String codeText(WidgetTester tester) {
      return tester.widget<TextField>(find.byType(TextField)).controller!.text;
    }

    testWidgets('puts the text of the clipboard in the field', (tester) async {
      await _openVerify(tester);
      putOnClipboard(tester, '  Xk3-9fT_abc  ');

      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();

      // The spaces around are cut: a code never has them.
      expect(codeText(tester), 'Xk3-9fT_abc');
    });

    testWidgets('an empty clipboard changes nothing', (tester) async {
      await _openVerify(tester);
      await tester.enterText(find.byType(TextField), 'abc');
      putOnClipboard(tester, null);

      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();

      expect(codeText(tester), 'abc');
    });

    testWidgets('a clipboard that cannot be read changes nothing', (
      tester,
    ) async {
      await _openVerify(tester);
      await tester.enterText(find.byType(TextField), 'abc');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => throw PlatformException(code: 'denied'),
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();

      expect(codeText(tester), 'abc');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a long page scrolls on a short screen, without an overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      location: AppRoutes.verifyEmailFor(_email),
      settle: false,
      settleTime: Duration.zero,
    );

    await tester.ensureVisible(find.text('Use a different email'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.text('Use a different email')).bottom,
      lessThanOrEqualTo(600),
    );
  });
}
