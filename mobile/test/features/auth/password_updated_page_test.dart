import 'dart:io';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/auth/login_page.dart';
import 'package:app/features/auth/password_updated_page.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Password updated page (mini phase 1.16). The numbers come from the frame
// "Music Room — Password updated" of Figma (`17:48854`): 390 x 844, a message in
// the middle (a round badge of 96, the title, a text, 24 pixels apart) that starts
// 160 pixels under the top bar, and the big button 32 pixels under it.

/// The big title of the page. (The top bar also says "Password updated": the
/// title is the one that is made of 2 parts, so it has children.)
Finder get _title {
  return find.byWidgetPredicate(
    (widget) =>
        widget is RichText &&
        widget.text.toPlainText() == 'Password updated' &&
        (widget.text as TextSpan).children?.isNotEmpty == true,
  );
}

/// The check mark in the badge. (The back arrow of the top bar is an SVG too.)
Finder get _checkMark {
  return find.byWidgetPredicate(
    (widget) =>
        widget is SvgPicture &&
        widget.bytesLoader is SvgAssetLoader &&
        (widget.bytesLoader as SvgAssetLoader).assetName ==
            'assets/icons/check_badge.svg',
  );
}

Finder get _copy => find.text('You can now log in with your new password.');

/// Opens the page in a window of 390 x 844.
Future<GoRouter> _openUpdated(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  return pumpApp(tester, location: AppRoutes.passwordUpdated);
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the top bar says Password updated, with a back arrow', (
    tester,
  ) async {
    await _openUpdated(tester);

    expect(find.text('Password updated'), findsWidgets);
    expect(find.text('SALA DE MUSICA'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
  });

  testWidgets('every part is where Figma puts it', (tester) async {
    await _openUpdated(tester);

    // The badge: 96 x 96, in the middle, 160 pixels under the top bar.
    final badge = tester.getRect(_checkMark);
    // (The check mark of 40 is inside the badge, in its middle.)
    expect(badge.size, const Size(40, 40));
    expect(badge.center.dx, closeTo(195, 0.01));
    expect(badge.center.dy, closeTo(224 + 48, 0.01));

    final title = tester.getRect(_title);
    expect(title.top, closeTo(344, 0.01), reason: 'title: top');
    expect(title.height, closeTo(36, 0.01), reason: 'title: height');
    expect(title.center.dx, closeTo(195, 0.01), reason: 'title: in the middle');

    final copy = tester.getRect(_copy);
    expect(copy.top, closeTo(404, 0.01), reason: 'text: top');
    expect(copy.height, closeTo(22, 0.01), reason: 'text: height');
    expect(copy.center.dx, closeTo(195, 0.01), reason: 'text: in the middle');

    final button = tester.getRect(find.byType(PrimaryButton));
    expect(button.left, closeTo(20, 0.01), reason: 'button: left');
    expect(button.top, closeTo(458, 0.01), reason: 'button: top');
    expect(button.width, closeTo(350, 0.01), reason: 'button: width');
    expect(button.height, closeTo(52, 0.01), reason: 'button: height');
  });

  testWidgets('the badge is a green circle of 96 with the check mark of 40', (
    tester,
  ) async {
    await _openUpdated(tester);

    final circle = tester.widget<DecoratedBox>(
      find.ancestor(of: _checkMark, matching: find.byType(DecoratedBox)).first,
    );
    final decoration = circle.decoration as BoxDecoration;
    expect(decoration.shape, BoxShape.circle);
    expect(decoration.color, AppColors.surfaceSuccessTint);

    final badgeBox = tester.getRect(
      find.ancestor(of: _checkMark, matching: find.byType(DecoratedBox)).first,
    );
    expect(badgeBox.size, const Size(96, 96));
    expect(badgeBox.left, closeTo(147, 0.01));
    expect(badgeBox.top, closeTo(224, 0.01));

    expect(_checkMark, findsOneWidget);
    expect(File('assets/icons/check_badge.svg').existsSync(), isTrue);
  });

  testWidgets('the title has the word "updated" in italic and cyan', (
    tester,
  ) async {
    await _openUpdated(tester);

    final rich = tester.widget<RichText>(_title);
    final whole = (rich.text as TextSpan).children!.single as TextSpan;
    final parts = whole.children!.cast<TextSpan>();
    expect(parts.map((part) => part.text), ['Password ', 'updated']);
    expect(whole.style!.fontSize, 28);
    expect(parts.last.style!.fontStyle, FontStyle.italic);
    expect(parts.last.style!.color, AppColors.actionPrimary);
    expect(parts.last.style!.fontFamily, AppText.titleFont);
  });

  testWidgets('the text is soft, Body/14, in the middle', (tester) async {
    await _openUpdated(tester);

    final text = tester.widget<Text>(_copy);
    expect(text.style!.color, AppColors.textSoft);
    expect(text.style!.fontSize, 14);
    expect(text.textAlign, TextAlign.center);
  });

  testWidgets('the big button is active and says "Back to log in"', (
    tester,
  ) async {
    await _openUpdated(tester);

    final button = tester.widget<PrimaryButton>(find.byType(PrimaryButton));
    expect(button.label, 'Back to log in');
    expect(button.onPressed, isNotNull);
  });

  testWidgets('the big button opens the Log in page', (tester) async {
    final router = await _openUpdated(tester);

    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(PasswordUpdatedPage), findsNothing);
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
  });

  testWidgets('the back arrow opens the Log in page too', (tester) async {
    final router = await _openUpdated(tester);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
  });
}
