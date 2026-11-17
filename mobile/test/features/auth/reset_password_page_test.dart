import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/auth/forgot_password_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Reset password page (mini phase 1.16, the look). The numbers come from the
// frame "Music Room — Reset password" of Figma (`17:48821`): 390 x 844, the
// content starts under the top bar (64 pixels) and 48 pixels of space, with 28
// pixels under the title and 20 pixels between the fields. What the page does is
// tested in `reset_password_live_test.dart`.

Finder get _title => find.text('A fresh start', findRichText: true);
Finder get _fields => find.byType(AppTextField);

AppTextField _field(WidgetTester tester, int index) {
  return tester.widget<AppTextField>(_fields.at(index));
}

/// Opens the page in a window of 390 x 844.
Future<GoRouter> _openReset(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  return pumpApp(tester, location: AppRoutes.resetPassword);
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

  testWidgets('the top bar says Reset password, with a back arrow', (
    tester,
  ) async {
    await _openReset(tester);

    expect(find.text('Reset password'), findsWidgets);
    expect(find.text('SALA DE MUSICA'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
  });

  testWidgets('every part is where Figma puts it', (tester) async {
    await _openReset(tester);

    _expectBox('title', tester.getRect(_title), left: 20, top: 112, height: 36);
    expect(_fields, findsNWidgets(3));
    _expectBox(
      'reset code field',
      tester.getRect(_fields.at(0)),
      left: 20,
      top: 176,
      width: 350,
      height: 72,
    );
    // The password field is higher: the helper "At least 8 characters" is under
    // the box.
    _expectBox(
      'new password field',
      tester.getRect(_fields.at(1)),
      left: 20,
      top: 268,
      width: 350,
      height: 96,
    );
    _expectBox(
      'confirm field',
      tester.getRect(_fields.at(2)),
      left: 20,
      top: 384,
      width: 350,
      height: 72,
    );
    _expectBox(
      'big button',
      tester.getRect(find.byType(PrimaryButton)),
      left: 20,
      top: 484,
      width: 350,
      height: 52,
    );
  });

  testWidgets('the page has only a title, no text under it', (tester) async {
    await _openReset(tester);

    // Figma: the "Introduction" frame is only 36 pixels high.
    expect(tester.getRect(_title).height, closeTo(36, 0.01));
    expect(
      tester.getRect(_fields.at(0)).top - tester.getRect(_title).bottom,
      28,
    );
  });

  testWidgets('the title has the word "start" in italic and cyan', (
    tester,
  ) async {
    await _openReset(tester);

    final rich = tester.widget<RichText>(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText && widget.text.toPlainText() == 'A fresh start',
      ),
    );
    final whole = (rich.text as TextSpan).children!.single as TextSpan;
    final parts = whole.children!.cast<TextSpan>();
    expect(parts.map((part) => part.text), ['A fresh ', 'start']);
    expect(parts.last.style!.fontStyle, FontStyle.italic);
    expect(parts.last.style!.color, AppColors.actionPrimary);
    expect(parts.last.style!.fontFamily, AppText.titleFont);
  });

  testWidgets('the 3 fields have the labels and the hints of the design', (
    tester,
  ) async {
    await _openReset(tester);

    final code = _field(tester, 0);
    expect(code.label, 'Reset code');
    expect(code.hintText, 'Enter your code');
    // The small cyan action inside the box.
    expect(code.actionLabel, 'Paste');
    expect(find.text('Paste'), findsOneWidget);
    expect(code.isPassword, isFalse);

    final password = _field(tester, 1);
    expect(password.label, 'New password');
    expect(password.hintText, 'Create a password');
    expect(password.helperText, 'At least 8 characters');
    expect(password.isPassword, isTrue);
    expect(find.text('At least 8 characters'), findsOneWidget);

    final confirm = _field(tester, 2);
    expect(confirm.label, 'Confirm new password');
    expect(confirm.hintText, 'Re-enter your password');
    expect(confirm.isPassword, isTrue);
  });

  testWidgets('the 2 passwords are hidden, each with its own eye', (
    tester,
  ) async {
    await _openReset(tester);

    final boxes = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(boxes.map((box) => box.obscureText), [false, true, true]);
  });

  testWidgets('the big button says "Reset password", and is pale at first', (
    tester,
  ) async {
    await _openReset(tester);

    final button = tester.widget<PrimaryButton>(find.byType(PrimaryButton));
    expect(button.label, 'Reset password');
    // Figma draws only the active button. A button that works with empty fields
    // would be a lie, so it is pale until the 3 values are fine.
    expect(button.onPressed, isNull);
  });

  testWidgets('no banner at first', (tester) async {
    await _openReset(tester);

    expect(find.byType(AppBanner), findsNothing);
  });

  testWidgets('the back arrow goes to the Forgot password page', (
    tester,
  ) async {
    final router = await _openReset(tester);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(ForgotPasswordPage), findsOneWidget);
    expect(
      router.routeInformationProvider.value.uri.path,
      AppRoutes.forgotPassword,
    );
  });
}
