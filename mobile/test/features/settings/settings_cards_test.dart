import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/settings/device_card.dart';
import 'package:app/features/settings/linked_accounts_card.dart';
import 'package:app/features/settings/security_card.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The cards of the Settings page (mini phase 2.1). The numbers come from the
// frame "Music Room — Settings" of Figma (`17:49316`): each card is 350 wide,
// has 16 pixels of padding, and a title of 28 pixels with 16 under it. A position
// is written as the distance from the left and the top of its card.

/// Shows [card] 350 pixels wide at the top left, and gives its rectangle.
Future<Rect> _show(WidgetTester tester, Widget card) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: 350, child: card),
        ),
      ),
    ),
  );
  return tester.getRect(
    find.byType(Card).evaluate().isEmpty
        ? find
              .byWidgetPredicate(
                (w) =>
                    w is DecoratedBox &&
                    w.decoration is BoxDecoration &&
                    (w.decoration as BoxDecoration).color ==
                        AppColors.surfaceCard,
              )
              .first
        : find.byType(Card),
  );
}

/// The arrow of the row *Change password* (the pill has an icon too).
final _chevron = find.byWidgetPredicate(
  (widget) =>
      widget is SvgPicture &&
      widget.bytesLoader.toString().contains('chevron_right'),
);

/// A rectangle given as distances from the card [card].
Rect _in(Rect card, Rect inner) => inner.shift(-card.topLeft);

void main() {
  setUpAll(loadAppFonts);

  group('LinkedAccountsCard', () {
    testWidgets('Google is not linked: the name and the small button Link, '
        '108 high', (tester) async {
      var taps = 0;
      final card = await _show(
        tester,
        LinkedAccountsCard(onLinkGoogle: () => taps++),
      );

      expect(card.size, const Size(350, 108));
      expect(find.text('Linked accounts'), findsOneWidget);
      expect(find.text('Google'), findsOneWidget);
      expect(find.text('Facebook'), findsNothing);
      expect(find.text('Linked'), findsNothing);
      expect(find.byType(StatusPill), findsNothing);

      // Figma (the Facebook row, with the logo of Google): the logo 16 x 16 at
      // 16 from the left, the name 28 further, the button 49 x 32 on the right.
      final logo = _in(card, tester.getRect(find.byType(SvgPicture)));
      expect(logo.left, 16);
      expect(logo.size, const Size(16, 16));
      expect(logo.center.dy, 60 + 16); // the middle of the row of 32
      final name = _in(card, tester.getRect(find.text('Google')));
      expect(name.left, 16 + 16 + 12);
      expect(name.height, 22);
      final button = _in(card, tester.getRect(find.byType(PrimaryButton)));
      // (Figma says 49: it measures the text of the button 1 pixel wider.)
      expect(button.height, 32);
      expect(button.width, closeTo(49, 1));
      expect(button.right, 350 - 16);
      expect(button.top, 60);

      await tester.tap(find.text('Link'));
      expect(taps, 1);
    });

    testWidgets('Google is linked: the green pill, and the email under the '
        'name, 126 high', (tester) async {
      final card = await _show(
        tester,
        const LinkedAccountsCard(googleLinked: true, email: 'maya@studio.cc'),
      );

      expect(card.size, const Size(350, 126));
      expect(find.text('Linked'), findsOneWidget);
      expect(find.text('Link'), findsNothing);
      expect(find.byType(PrimaryButton), findsNothing);

      // Figma (`17:52093`): a row of 26 (the pill), the logo and the name in
      // its middle, then 6 pixels, then the email (18).
      final pill = _in(card, tester.getRect(find.byType(StatusPill)));
      expect(pill.top, 60);
      expect(pill.size.height, 26);
      expect(pill.width, closeTo(75, 1));
      expect(pill.right, 350 - 16);
      final logo = _in(card, tester.getRect(find.byType(SvgPicture).first));
      expect(logo.top, 60 + 5);
      final name = _in(card, tester.getRect(find.text('Google')));
      expect(name.top, 60 + 2);
      final email = _in(card, tester.getRect(find.text('maya@studio.cc')));
      expect(email.left, 16);
      expect(email.top, 60 + 26 + 6);
      expect(email.height, 18);
      final style = tester.widget<Text>(find.text('maya@studio.cc')).style!;
      expect(style.color, AppColors.textSoft);
      expect(style.fontSize, 12);
    });

    testWidgets('a linked Google without an email shows no second line', (
      tester,
    ) async {
      final card = await _show(
        tester,
        const LinkedAccountsCard(googleLinked: true),
      );

      expect(card.height, 16 + 28 + 16 + 26 + 16);
      expect(find.text('Linked'), findsOneWidget);
    });

    testWidgets('the button Link looks pale without an action', (tester) async {
      await _show(tester, const LinkedAccountsCard());

      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
        isNull,
      );
    });

    testWidgets('the title is the Title 18 of the design', (tester) async {
      await _show(tester, const LinkedAccountsCard());

      final style = tester.widget<Text>(find.text('Linked accounts')).style!;
      expect(style.fontFamily, 'Plus Jakarta Sans');
      expect(style.fontSize, 18);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.color, AppColors.textPrimary);
    });
  });

  group('SecurityCard', () {
    testWidgets('has the row Change password and the pill Email verified, '
        '140 high', (tester) async {
      final card = await _show(tester, SecurityCard(onChangePassword: () {}));

      expect(card.size, const Size(350, 140));
      expect(find.text('Security'), findsOneWidget);
      expect(find.text('Change password'), findsOneWidget);
      expect(find.text('Email verified'), findsOneWidget);

      // Figma: the row is 22 high at 60, the arrow (18) at its right end, and
      // the pill (26) at 98.
      final row = _in(card, tester.getRect(find.text('Change password')));
      expect(row.left, 16);
      expect(row.top, 60);
      expect(row.height, 22);
      final arrow = _in(card, tester.getRect(_chevron));
      expect(arrow.size, const Size(18, 18));
      expect(arrow.right, 350 - 16);
      expect(arrow.top, 62);
      final pill = _in(card, tester.getRect(find.byType(StatusPill)));
      expect(pill.left, 16);
      expect(pill.top, 98);
      expect(pill.size.height, 26);
      expect(pill.width, closeTo(115, 1));
    });

    testWidgets('the arrow is the chevron-right icon', (tester) async {
      await _show(tester, SecurityCard(onChangePassword: () {}));

      final arrow = tester.widget<SvgPicture>(_chevron);
      expect(
        arrow.bytesLoader.toString(),
        contains('assets/icons/chevron_right.svg'),
      );
    });

    testWidgets('a tap on the row (and a little around it: 44 high) calls the '
        'action', (tester) async {
      var taps = 0;
      final card = await _show(
        tester,
        SecurityCard(onChangePassword: () => taps++),
      );

      await tester.tap(find.text('Change password'));
      expect(taps, 1);
      // 8 pixels under the text still counts: the finger is not exact.
      await tester.tapAt(card.topLeft + const Offset(100, 60 + 22 + 8));
      expect(taps, 2);
      // The title is not the row.
      await tester.tap(find.text('Security'));
      expect(taps, 2);
    });

    testWidgets('without an action the row does nothing', (tester) async {
      await _show(tester, const SecurityCard());

      await tester.tap(find.text('Change password'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the row text is Body 14 in the text color', (tester) async {
      await _show(tester, const SecurityCard());

      final style = tester.widget<Text>(find.text('Change password')).style!;
      expect(style.fontFamily, 'Inter');
      expect(style.fontSize, 14);
      expect(style.fontWeight, FontWeight.w400);
      expect(style.color, AppColors.textPrimary);
    });
  });

  group('ThisDeviceCard', () {
    const device = ThisDeviceCard(
      platform: 'Android',
      device: 'Pixel 8',
      appVersion: '1.0.0',
    );

    testWidgets('three rows and a note, 214 high', (tester) async {
      final card = await _show(tester, device);

      expect(card.size, const Size(350, 214));
      expect(find.text('This device'), findsOneWidget);
      for (final text in [
        'Platform',
        'Android',
        'Device',
        'Pixel 8',
        'App version',
        '1.0.0',
        'We send these with every action so the server can keep a log.',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('each label is on the left and its value on the right, the '
        'rows 34 apart (Figma)', (tester) async {
      final card = await _show(tester, device);

      var top = 60.0;
      for (final (label, value) in [
        ('Platform', 'Android'),
        ('Device', 'Pixel 8'),
        ('App version', '1.0.0'),
      ]) {
        final l = _in(card, tester.getRect(find.text(label)));
        final v = _in(card, tester.getRect(find.text(value)));
        expect(l.left, 16, reason: label);
        expect(l.top, top, reason: label);
        expect(l.height, 18, reason: label);
        expect(v.right, 350 - 16, reason: value);
        // The text itself (not only its box) ends at the right edge.
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(value),
        );
        final glyphs = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: value.length),
        );
        expect(
          v.left + glyphs.last.right,
          closeTo(350 - 16, 0.5),
          reason: '$value is written against the right edge',
        );
        expect(v.top, top, reason: value);
        expect(v.height, 17, reason: value);
        top += 34;
      }
      // Figma: the text "Android" is 52 wide. (The box of the text is wider: it
      // takes all the room that is left, and the text is written against its
      // right edge.)
      final paragraph = tester.renderObject<RenderParagraph>(
        find.text('Android'),
      );
      expect(paragraph.getMaxIntrinsicWidth(double.infinity), closeTo(52, 1));
    });

    testWidgets('the note is 2 lines of 18, 16 under the last row', (
      tester,
    ) async {
      final card = await _show(tester, device);

      final note = _in(
        card,
        tester.getRect(
          find.text(
            'We send these with every action so the server can keep a log.',
          ),
        ),
      );
      expect(note.left, 16);
      expect(note.top, 162);
      expect(note.height, 36);
      final style = tester
          .widget<Text>(find.textContaining('We send these'))
          .style!;
      expect(style.color, AppColors.textSoft);
    });

    testWidgets('a long value (a browser) goes to a second line and the row '
        'grows', (tester) async {
      final card = await _show(
        tester,
        const ThisDeviceCard(
          platform: 'Web',
          device: 'Chrome 155 on Linux x86_64 with a very long name',
          appVersion: '1.0.0',
        ),
      );

      expect(card.height, greaterThan(214));
      expect(tester.takeException(), isNull);
    });
  });
}
