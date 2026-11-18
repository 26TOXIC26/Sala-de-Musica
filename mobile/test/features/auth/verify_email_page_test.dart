import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/data/pending_verification.dart';
import 'package:app/features/auth/verify_email_page.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';
import '../../helpers/pending_verification_override.dart';
import '../../helpers/pump_app.dart';

const _email = 'maya@studio.cc';

const _waiting = PendingVerification(email: _email, waitToken: 'secret');

Finder get _title => find.text('Check your inbox.', findRichText: true);
Finder get _waitingCopy => find.text(
  'We sent a verification link to $_email. Open the link in the email: this '
  'page goes on by itself.',
  findRichText: true,
);
Finder get _manualCopy => find.text(
  'We sent a verification link to $_email. Open the link in the email, then '
  'log in.',
  findRichText: true,
);
Finder get _waitingLine => find.text('Waiting for you to open the link…');

Future<void> _openVerify(
  WidgetTester tester, {
  String? email = _email,
  PendingVerification? pending = _waiting,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await pumpApp(
    tester,
    location: email == null
        ? AppRoutes.verifyEmail
        : AppRoutes.verifyEmailFor(email),
    overrides: [pendingVerification(pending)],
    settle: false,
    settleTime: Duration.zero,
  );
}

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

  group('how often the page asks', () {
    test('every 3 seconds, then every 10 after about 2 minutes', () {
      expect(askEvery, const Duration(seconds: 3));
      expect(askEvery * fastAsks, const Duration(minutes: 2));
      expect(askSlowlyEvery, const Duration(seconds: 10));
    });
  });

  testWidgets('shows the texts of the page that waits', (tester) async {
    await _openVerify(tester);

    expect(find.byType(VerifyEmailPage), findsOneWidget);
    expect(find.text('SALA DE MUSICA'), findsOneWidget);
    expect(find.text('Verify email'), findsOneWidget);
    expect(_title, findsOneWidget);
    expect(_waitingCopy, findsOneWidget);
    expect(_waitingLine, findsOneWidget);
    expect(find.text('Resend email'), findsOneWidget);
    expect(find.text('You can resend in 0:30.'), findsOneWidget);
    expect(find.text('Use a different email'), findsOneWidget);
    expect(find.byTooltip('Profile'), findsNothing);
  });

  testWidgets('has no code field, no Paste and no big button', (tester) async {
    await _openVerify(tester);

    expect(find.byType(TextField), findsNothing);
    expect(find.byType(AppTextField), findsNothing);
    expect(find.byType(PrimaryButton), findsNothing);
    expect(find.text('Verification code'), findsNothing);
    expect(find.text('Enter your code'), findsNothing);
    expect(find.text('Paste'), findsNothing);
  });

  testWidgets('every box is where Figma puts it (390 x 844)', (tester) async {
    await _openVerify(tester);

    final badge = find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).shape == BoxShape.circle,
    );
    _expectBox(
      'badge',
      tester.getRect(badge),
      left: 147,
      top: 124,
      width: 96,
      height: 96,
    );
    _expectBox('title', tester.getRect(_title), top: 244, height: 36);
    final copy = tester.getRect(_waitingCopy);
    _expectBox('copy', copy, left: 20, top: 304, width: 350);
    expect(copy.height % 22, closeTo(0, 0.01));

    final waiting = tester.getRect(_waitingLine);
    expect(waiting.top, closeTo(copy.bottom + 28, 0.01));
    final resend = tester.getRect(find.text('Resend email'));
    expect(resend.height, closeTo(18, 0.01));
    expect(resend.top, closeTo(waiting.bottom + 28, 0.01));
    final countdown = tester.getRect(find.text('You can resend in 0:30.'));
    expect(countdown.height, closeTo(18, 0.01));
    expect(countdown.top, closeTo(resend.bottom + 6, 0.01));
    final different = tester.getRect(find.text('Use a different email'));
    expect(different.height, closeTo(18, 0.01));
    expect(different.top, closeTo(countdown.bottom + 28, 0.01));

    for (final text in [
      find.text('Resend email'),
      find.text('You can resend in 0:30.'),
      find.text('Use a different email'),
    ]) {
      expect(tester.getCenter(text).dx, closeTo(195, 0.5));
    }
    expect(tester.getCenter(_title).dx, closeTo(195, 0.5));
    final spinner = tester.getRect(find.byType(CircularProgressIndicator));
    expect(
      (spinner.left + waiting.right) / 2,
      closeTo(195, 0.5),
      reason: 'the spinner and the sentence together are in the middle',
    );
  });

  testWidgets('the badge has the mail icon in cyan, 40 pixels wide', (
    tester,
  ) async {
    await _openVerify(tester);

    final mail = find.byWidgetPredicate(
      (widget) =>
          widget is SvgPicture &&
          widget.colorFilter ==
              const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
    );
    expect(mail, findsOneWidget);

    final box = tester.getRect(mail);
    expect(box.size, const Size(40, 40));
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

    final inbox = spansOf(_title).last;
    expect(inbox.text, 'inbox.');
    expect(inbox.style!.fontStyle, FontStyle.italic);
    expect(inbox.style!.fontFamily, AppText.titleFont);
    expect(inbox.style!.color, AppColors.actionPrimary);

    final pieces = spansOf(_waitingCopy);
    expect(pieces.map((s) => s.text), [
      'We sent a verification link to ',
      '$_email.',
      ' Open the link in the email: this page goes on by itself.',
    ]);
    expect(pieces[1].style!.fontWeight, FontWeight.w500);
    expect(pieces[1].style!.color, AppColors.textPrimary);
  });

  testWidgets('the waiting line has a small cyan spinner, and a screen reader '
      'reads only the sentence', (tester) async {
    await _openVerify(tester);

    final spinner = find.byType(CircularProgressIndicator);
    expect(tester.getSize(spinner), const Size(16, 16));
    expect(
      tester.widget<CircularProgressIndicator>(spinner).color,
      AppColors.accentCyan,
    );
    expect(
      find.ancestor(of: spinner, matching: find.byType(ExcludeSemantics)),
      findsOneWidget,
    );
    final sentence = tester.widget<Text>(_waitingLine);
    expect(sentence.style!.color, AppColors.textSoft);
  });

  group('a page without the secret (it cannot go on by itself)', () {
    testWidgets('says to open the link and then log in, with a Log in '
        'button', (tester) async {
      await _openVerify(tester, pending: null);

      expect(_manualCopy, findsOneWidget);
      expect(_waitingLine, findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      final button = tester.getRect(find.byType(PrimaryButton));
      final copy = tester.getRect(_manualCopy);
      _expectBox('Log in', button, left: 20, width: 350, height: 52);
      expect(button.top, closeTo(copy.bottom + 28, 0.01));
      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).label,
        'Log in',
      );
      expect(find.text('Resend email'), findsOneWidget);
      expect(find.text('Use a different email'), findsOneWidget);
    });

    testWidgets('the secret of another email is not used', (tester) async {
      await _openVerify(
        tester,
        pending: const PendingVerification(
          email: 'sam@studio.cc',
          waitToken: 'secret-of-sam',
        ),
      );

      expect(_manualCopy, findsOneWidget);
      expect(_waitingLine, findsNothing);
    });

    testWidgets('a secret that is not there is the same as no secret', (
      tester,
    ) async {
      await _openVerify(
        tester,
        pending: const PendingVerification(email: _email),
      );

      expect(_manualCopy, findsOneWidget);
      expect(_waitingLine, findsNothing);
    });
  });

  testWidgets('without an email in the address the copy still makes sense', (
    tester,
  ) async {
    await _openVerify(tester, email: null, pending: null);

    expect(
      find.text(
        'We sent a verification link to your email. Open the link in the '
        'email, then log in.',
        findRichText: true,
      ),
      findsOneWidget,
    );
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
      overrides: [pendingVerification(_waiting)],
      settle: false,
      settleTime: Duration.zero,
    );

    await tester.ensureVisible(find.text('Use a different email'));
    await tester.pump(const Duration(milliseconds: 500));

    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.text('Use a different email')).bottom,
      lessThanOrEqualTo(600),
    );
  });
}
