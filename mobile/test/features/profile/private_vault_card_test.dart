import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/profile/private_vault_card.dart';
import 'package:app/features/profile/profile_layer_card.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The numbers come from "Section - LEVEL 3: Private Information & Connected
// Devices" of Figma (`1:1735`): 350 wide, the title row of 56, then the boxes.
// Figma has the connected sound systems in the first box (no data in the
// backend): the app puts the private notes there, and keeps the row of the
// security email (48 high).

const _notes = 'Set list ideas for the rooftop night.';
const _email = 'm***@studio.cc';

Widget _page({
  String notes = _notes,
  String email = _email,
  VoidCallback? onManageDevices,
}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 350,
          child: PrivateVaultCard(
            notes: notes,
            maskedEmail: email,
            onManageDevices: onManageDevices,
          ),
        ),
      ),
    ),
  );
}

Finder get _card => find.byType(PrivateVaultCard);

/// The dark row of the security email (the second dark box of the card).
Finder get _emailRow => find.byWidgetPredicate(
  (widget) =>
      widget is DecoratedBox &&
      widget.decoration is BoxDecoration &&
      (widget.decoration as BoxDecoration).color ==
          AppColors.surfaceTextField &&
      widget.child is Padding &&
      (widget.child! as Padding).child is Row,
);

void main() {
  setUpAll(loadAppFonts);

  group('the title row', () {
    testWidgets('the icon: a dark vault on a light cyan square of 22.88 x 32, '
        'in the middle of the row of 56', (tester) async {
      await tester.pumpWidget(_page());

      final icon = tester.widget<SvgPicture>(
        find.descendant(of: _card, matching: find.byType(SvgPicture)).first,
      );
      expect(icon.bytesLoader.toString(), contains('vault.svg'));
      expect(
        icon.colorFilter,
        const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
      );
      final square = tester.getRect(
        find
            .ancestor(of: find.byWidget(icon), matching: find.byType(SizedBox))
            .first,
      );
      // 16 + 12: a square of 32 in a row of 56.
      expect(square, const Rect.fromLTWH(16, 28, 22.88, 32));
      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find
                        .ancestor(
                          of: find.byWidget(icon),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(decoration.color, AppColors.statusWarning);
    });

    testWidgets('the title, and the line of what the card holds, on 2 lines', (
      tester,
    ) async {
      await tester.pumpWidget(_page());

      final title = tester.getRect(find.text('Private Vault'));
      final line = tester.getRect(
        find.text('Private notes & account security'),
      );
      expect(title.top, 16);
      expect(title.height, 20);
      expect(line.top, 36);
      expect(line.height, 36);
      expect(line.left, title.left);
      // Figma says "Hardware routes & authenticated credentials": the devices
      // are not in the app, so the line does not promise them.
      expect(find.textContaining('Hardware'), findsNothing);
    });

    testWidgets('the pill Private · Only you: light cyan, a lock, dark text, a '
        'light shadow, about 137 wide, at the right', (tester) async {
      await tester.pumpWidget(_page());

      final pill = tester.getRect(find.byType(LayerPill));
      expect(pill.right, 334);
      expect(pill.height, 20);
      expect(pill.width, closeTo(137, 2));
      expect(pill.center.dy, 16 + 28);
      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find.descendant(
                      of: find.byType(LayerPill),
                      matching: find.byType(DecoratedBox),
                    ),
                  )
                  .decoration
              as BoxDecoration;
      expect(decoration.color, AppColors.statusWarning);
      expect(decoration.boxShadow, AppShadows.subtle);
      expect(
        tester.widget<Text>(find.text('Private · Only you')).style!.color,
        AppColors.textOnPrimary,
      );
    });
  });

  group('the notes', () {
    testWidgets('are in the first box, at y 80 (16 + 56 + 8, like Figma)', (
      tester,
    ) async {
      await tester.pumpWidget(_page());

      final box = tester.getRect(find.byType(ProfileTextBox));
      expect(box.top, 80);
      expect(box.left, 16);
      expect(box.width, 318);
      expect(
        find.descendant(
          of: find.byType(ProfileTextBox),
          matching: find.text(_notes),
        ),
        findsOneWidget,
      );
    });

    testWidgets('there is no list of devices, and no link without '
        'onManageDevices', (tester) async {
      await tester.pumpWidget(_page());

      for (final text in const [
        'Connected Sound Systems',
        '3 Devices Online',
        'Living Room Sonos Arc',
        'Manage Delegated Control & Master Handoff',
        'Manage Delegated Control',
      ]) {
        expect(find.text(text), findsNothing, reason: text);
      }
      expect(find.byType(ManageDevicesLink), findsNothing);
    });
  });

  group('the link Manage Delegated Control (Figma 1:1775, mini phase 7.3)', () {
    testWidgets(
      'is 318 x 20, 8 under the notes, and the email row 8 under it',
      (tester) async {
        await tester.pumpWidget(_page(onManageDevices: () {}));

        final notes = tester.getRect(find.byType(ProfileTextBox));
        final link = tester.getRect(find.byType(ManageDevicesLink));
        expect(link.left, 16);
        expect(link.width, 318);
        expect(link.height, 20);
        expect(link.top, notes.bottom + 8);
        expect(tester.getRect(_emailRow).top, link.bottom + 8);
      },
    );

    testWidgets('the cyan words on the left, the small arrow on the right', (
      tester,
    ) async {
      await tester.pumpWidget(_page(onManageDevices: () {}));

      final link = tester.getRect(find.byType(ManageDevicesLink));
      final words = tester.getRect(find.text('Manage Delegated Control'));
      expect(words.left, 16);
      expect(words.top, link.top + 4);
      expect(words.height, 16);
      final style = tester
          .widget<Text>(find.text('Manage Delegated Control'))
          .style!;
      expect(style.color, AppColors.actionPrimary);
      expect(style.fontFamily, AppText.bodyFont);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.fontSize, 12);
      expect(style.height, 16 / 12);
      expect(style.letterSpacing, 0.24);
      final arrow = find.descendant(
        of: find.byType(ManageDevicesLink),
        matching: find.byType(SvgPicture),
      );
      final rect = tester.getRect(arrow);
      expect(rect.right, closeTo(334, 0.01));
      expect(rect.width, closeTo(9.3333, 0.001));
      expect(rect.height, closeTo(9.3333, 0.001));
      expect(rect.top, closeTo(link.top + 7.3333, 0.001));
      final loader =
          tester.widget<SvgPicture>(arrow).bytesLoader as SvgAssetLoader;
      expect(loader.assetName, 'assets/icons/arrow_right_9.svg');
    });

    testWidgets('in a narrow place the link stays one line that ends with …', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 100,
                child: ManageDevicesLink(onPressed: () {}),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(ManageDevicesLink)),
        const Size(100, 20),
      );
      final words = tester.widget<Text>(find.text('Manage Delegated Control'));
      expect(words.maxLines, 1);
      expect(words.overflow, TextOverflow.ellipsis);
      final ink = tester.widget<InkWell>(
        find.descendant(
          of: find.byType(ManageDevicesLink),
          matching: find.byType(InkWell),
        ),
      );
      expect(ink.borderRadius, BorderRadius.circular(4));
    });

    testWidgets('under a part that has its own words, the link keeps only its '
        'name', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Semantics(
              label: 'The vault',
              child: SizedBox(
                width: 350,
                child: PrivateVaultCard(
                  notes: _notes,
                  maskedEmail: _email,
                  onManageDevices: () {},
                ),
              ),
            ),
          ),
        ),
      );

      expect(
        tester.getSemantics(find.byType(ManageDevicesLink)).label,
        'Manage Delegated Control',
      );
      semantics.dispose();
    });

    testWidgets('a tap, or a screen reader, opens the devices', (tester) async {
      final semantics = tester.ensureSemantics();
      var opened = 0;
      await tester.pumpWidget(_page(onManageDevices: () => opened++));

      await tester.tap(find.byType(ManageDevicesLink));
      expect(opened, 1);
      expect(
        tester.getSemantics(find.byType(ManageDevicesLink)),
        matchesSemantics(
          label: 'Manage Delegated Control',
          isButton: true,
          hasTapAction: true,
        ),
      );
      tester.semantics.tap(find.semantics.byLabel('Manage Delegated Control'));
      expect(opened, 2);
      semantics.dispose();
    });
  });

  group('the row of the security email', () {
    testWidgets('is 318 x 48, 8 under the notes, dark with corners of 8', (
      tester,
    ) async {
      await tester.pumpWidget(_page());

      final notes = tester.getRect(find.byType(ProfileTextBox));
      final row = tester.getRect(_emailRow);
      expect(row.left, 16);
      expect(row.width, 318);
      expect(row.height, 48);
      expect(row.top, notes.bottom + 8);
      expect(
        (tester.widget<DecoratedBox>(_emailRow).decoration as BoxDecoration)
            .borderRadius,
        BorderRadius.circular(8),
      );
      expect(tester.getSize(_card).height, closeTo(row.bottom + 16, 0.01));
    });

    testWidgets(
      'has the small icon, the name of the row and the email with its '
      'middle hidden, in the style of Figma',
      (tester) async {
        await tester.pumpWidget(_page());

        final row = tester.getRect(_emailRow);
        final icon = tester.getRect(
          find
              .descendant(of: _emailRow, matching: find.byType(SvgPicture))
              .first,
        );
        expect(icon.size.width, closeTo(13.33, 0.01));
        expect(icon.left, row.left + 8);
        final mail = tester.widget<SvgPicture>(
          find
              .descendant(of: _emailRow, matching: find.byType(SvgPicture))
              .first,
        );
        expect(mail.bytesLoader.toString(), contains('mail_small.svg'));
        expect(
          mail.colorFilter,
          const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
        );
        final label = tester.getRect(find.text('Account Security Email'));
        final value = tester.getRect(find.text(_email));
        // The icon, 8, then the two texts: 8 + 13.33 + 8 inside the row.
        expect(label.left, closeTo(row.left + 8 + 13.33 + 8, 0.01));
        expect(value.left, label.left);
        // Two lines of 16 in the 32 pixels of the row.
        expect(label.top, row.top + 8);
        expect(label.height, 16);
        expect(value.top, label.bottom);
        expect(value.height, 16);
        final labelStyle = tester
            .widget<Text>(find.text('Account Security Email'))
            .style!;
        expect(labelStyle.fontSize, 12);
        expect(labelStyle.fontWeight, FontWeight.w500);
        expect(labelStyle.letterSpacing, 0.24);
        expect(labelStyle.color, AppColors.textSoft);
        final valueStyle = tester.widget<Text>(find.text(_email)).style!;
        expect(valueStyle.fontFamily, AppText.bodyFont);
        expect(valueStyle.fontSize, 14);
        expect(valueStyle.fontWeight, FontWeight.w600);
        expect(valueStyle.height, closeTo(16 / 14, 0.001));
        expect(valueStyle.letterSpacing, 0.28);
        expect(valueStyle.color, AppColors.textPrimary);
      },
    );

    testWidgets('ends with a green pill Verified, 8 from the edge of the row '
        '(Figma has a button Verify: an email that is not verified cannot '
        'log in)', (tester) async {
      await tester.pumpWidget(_page());

      final row = tester.getRect(_emailRow);
      final pill = tester.getRect(find.byType(StatusPill));
      expect(find.text('Verified'), findsOneWidget);
      expect(pill.right, row.right - 8);
      expect(pill.center.dy, row.center.dy);
      expect(find.text('Verify'), findsNothing);
    });

    testWidgets('a long email is cut with "…" and does not push the pill', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          email: 'a-very-very-very-long-name@a-very-long-domain.example.com',
        ),
      );

      expect(tester.takeException(), isNull);
      final value = tester.widget<Text>(find.textContaining('a-very-very'));
      expect(value.maxLines, 1);
      expect(value.overflow, TextOverflow.ellipsis);
      expect(tester.getRect(find.byType(StatusPill)).right, 350 - 16 - 8);
    });
  });
}
