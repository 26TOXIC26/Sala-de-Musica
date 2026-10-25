import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/invitation_card.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The card of *Your Invitations* (mini phase 4.5). The numbers come from the Figma
// frame "Music Room — Events Discovery" (`1:502`), card `1:613`: 350 x 145.5, 16 inside,
// a photo of 40, three lines of text (20, 22 and 19.5), 8 and 4, then buttons of 40.

const _photo = AssetImage('assets/images/event_invite_avatar.jpg');

InvitationCard _card({
  ImageProvider? avatar = _photo,
  VoidCallback? onAccept,
  VoidCallback? onDecline,
}) {
  return InvitationCard(
    inviterName: 'Julian',
    inviterAvatar: avatar,
    eventTitle: 'Midnight Grooves',
    when: 'Tonight at 10:00 PM',
    onAccept: onAccept,
    onDecline: onDecline,
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the card', () {
    testWidgets('is 350 x 145.5', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(
        tester.getRect(find.byType(InvitationCard)),
        const Rect.fromLTWH(0, 0, 350, 145.5),
      );
    });

    testWidgets('has the card color, corners of 16 and the shadow of a raised '
        'card', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(InvitationCard),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(16));
      expect(decoration.boxShadow, AppShadows.floating);
    });
  });

  group('the photo and its badge', () {
    testWidgets('the photo is a circle of 40 at (16, 16) with a light shadow', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(
        tester.getRect(find.byType(AppAvatar)),
        const Rect.fromLTWH(16, 16, 40, 40),
      );
      expect(tester.widget<AppAvatar>(find.byType(AppAvatar)).image, _photo);
      final shadow = decorationAround(tester, find.byType(AppAvatar));
      expect(shadow.boxShadow, AppShadows.subtle);
      expect(shadow.shape, BoxShape.circle);
    });

    testWidgets('the badge is a cyan circle of 14, 2 pixels outside the corner '
        'of the photo, with a dark envelope of 8.3 x 6.7', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final envelope = iconNamed('invite_badge_8.svg');
      final badge = find.ancestor(
        of: envelope,
        matching: find.byType(DecoratedBox),
      );
      expect(tester.getRect(badge.first), const Rect.fromLTWH(44, 44, 14, 14));
      final decoration =
          tester.widget<DecoratedBox>(badge.first).decoration as BoxDecoration;
      expect(decoration.color, AppColors.actionPrimary);
      expect(decoration.shape, BoxShape.circle);
      expectSize(tester, envelope, 8.3333, 6.6667);
      expect(tester.getCenter(envelope), tester.getCenter(badge.first));
      expect(
        iconColor(tester, 'invite_badge_8.svg'),
        const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
      );
    });

    testWidgets('a person with no photo shows the person on a dark disc', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card(avatar: null)));

      expect(tester.widget<AppAvatar>(find.byType(AppAvatar)).image, isNull);
      expect(iconNamed('user_round.svg'), findsOneWidget);
    });
  });

  group('the texts', () {
    testWidgets('"Julian invited you" is 8 after the photo, at y 16, 20 high; '
        'Inter SemiBold 14, tracking 0.14', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final rect = tester.getRect(find.text('Julian invited you'));
      expect(rect.left, 64);
      expect(rect.top, 16);
      expect(rect.height, 20);
      final style = styleOf(tester, 'Julian invited you');
      expect(style.fontFamily, AppText.bodyFont);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.fontSize, 14);
      expect(style.height, closeTo(20 / 14, 0.001));
      expect(style.letterSpacing, 0.14);
      expect(style.color, AppColors.textPrimary);
    });

    testWidgets('the event is between quotes, in cyan, at y 36, 22 high; Inter '
        'Medium 14', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final rect = tester.getRect(find.text('“Midnight Grooves”'));
      expect(rect.left, 64);
      expect(rect.top, 36);
      expect(rect.height, 22);
      final style = styleOf(tester, '“Midnight Grooves”');
      expect(style.fontWeight, FontWeight.w500);
      expect(style.fontSize, 14);
      expect(style.color, AppColors.actionPrimary);
      expect(style.letterSpacing, 0);
    });

    testWidgets('the time has a small clock of 10, 4 before it, 1.5 under the '
        'event; Inter 12, soft, tracking 0.12', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final clock = iconNamed('clock_10.svg');
      expect(tester.getRect(clock), const Rect.fromLTWH(64, 63.5, 10, 10));
      expect(
        iconColor(tester, 'clock_10.svg'),
        const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
      );
      final time = tester.getRect(find.text('Tonight at 10:00 PM'));
      expect(time.left, 78);
      expect(time.top, 59.5);
      expect(time.height, 18);
      final style = styleOf(tester, 'Tonight at 10:00 PM');
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w400);
      expect(style.color, AppColors.textSoft);
      expect(style.letterSpacing, 0.12);
    });

    testWidgets('there is no place after the time', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(find.textContaining('Private Lounge'), findsNothing);
    });

    testWidgets('long texts stay on one line each', (tester) async {
      await tester.pumpWidget(
        cardPage(
          const InvitationCard(
            inviterName: 'A person with a very very long name indeed, really',
            eventTitle: 'An event with a very very long name, really, it is',
            when: 'Tonight at 10:00 PM in a place with a very long address',
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(InvitationCard)),
        const Size(350, 145.5),
      );
    });
  });

  group('the buttons', () {
    testWidgets('Accept is 233 x 40 at (16, 89.5): cyan, corners of 12, a '
        'check of 10.9 x 8, 6, the text', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final button = find.ancestor(
        of: find.text('Accept'),
        matching: find.byType(InkWell),
      );
      final rect = tester.getRect(button);
      expect(rect.left, 16);
      expect(rect.top, 89.5);
      expect(rect.height, 40);
      // 318 - 8 - the width of Decline (the word has 45.2 here, Figma draws 45).
      expect(rect.width, closeTo(233, 0.5));
      final material = tester.widget<Material>(
        find
            .ancestor(of: find.text('Accept'), matching: find.byType(Material))
            .first,
      );
      expect(material.color, AppColors.actionPrimary);
      expect(material.borderRadius, BorderRadius.circular(12));
      final check = iconNamed('check_11.svg');
      expectSize(tester, check, 10.8667, 8.0167);
      expect(
        tester.getRect(find.text('Accept')).left - tester.getRect(check).right,
        closeTo(6, 0.01),
      );
      // The check and the word are in the middle together.
      final both = tester
          .getRect(check)
          .expandToInclude(tester.getRect(find.text('Accept')));
      expect(both.center.dx, closeTo(rect.center.dx, 0.01));
      expect(
        iconColor(tester, 'check_11.svg'),
        const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
      );
    });

    testWidgets('Decline is 77 x 40, 8 after Accept: the chip color, a soft '
        'text, 16 on the sides', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final button = find.ancestor(
        of: find.text('Decline'),
        matching: find.byType(InkWell),
      );
      final rect = tester.getRect(button);
      expect(rect.right, 334);
      expect(rect.top, 89.5);
      expect(rect.height, 40);
      expect(rect.width, closeTo(77, 0.5));
      final material = tester.widget<Material>(
        find
            .ancestor(of: find.text('Decline'), matching: find.byType(Material))
            .first,
      );
      expect(material.color, AppColors.surfaceChip);
      expect(material.borderRadius, BorderRadius.circular(12));
      final text = tester.getRect(find.text('Decline'));
      expect(text.left - rect.left, closeTo(16, 0.01));
      expect(rect.right - text.right, closeTo(16, 0.01));
      expect(styleOf(tester, 'Decline').color, AppColors.textSoft);
    });

    testWidgets('both words are Inter Medium 12 — 16, tracking 0.24', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      for (final word in ['Accept', 'Decline']) {
        final style = styleOf(tester, word);
        expect(style.fontWeight, FontWeight.w500, reason: word);
        expect(style.fontSize, 12, reason: word);
        expect(style.height, closeTo(16 / 12, 0.001), reason: word);
        expect(style.letterSpacing, 0.24, reason: word);
        expect(tester.getRect(find.text(word)).height, 16, reason: word);
      }
      expect(styleOf(tester, 'Accept').color, AppColors.textOnPrimary);
    });

    testWidgets('a tap calls onAccept or onDecline; with none, nothing fails', (
      tester,
    ) async {
      var accepts = 0;
      var declines = 0;
      await tester.pumpWidget(
        cardPage(_card(onAccept: () => accepts++, onDecline: () => declines++)),
      );
      await tester.tap(find.text('Accept'));
      await tester.tap(find.text('Decline'));
      await tester.tap(find.text('Decline'));
      expect(accepts, 1);
      expect(declines, 2);

      await tester.pumpWidget(cardPage(_card()));
      await tester.tap(find.text('Accept'));
      await tester.tap(find.text('Decline'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('both are buttons for a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(cardPage(_card()));

      for (final label in ['Accept', 'Decline']) {
        final node = tester.getSemantics(find.bySemanticsLabel(label));
        expect(node.flagsCollection.isButton, isTrue, reason: label);
      }
      handle.dispose();
    });
  });

  testWidgets('the badge may go outside the photo: its box does not clip', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_card()));

    final stack = tester.widget<Stack>(
      find
          .ancestor(
            of: iconNamed('invite_badge_8.svg'),
            matching: find.byType(Stack),
          )
          .first,
    );
    expect(stack.clipBehavior, Clip.none);
  });

  testWidgets('the three lines stay on one line each, with three dots', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_card()));

    for (final text in [
      'Julian invited you',
      '“Midnight Grooves”',
      'Tonight at 10:00 PM',
    ]) {
      final widget = tester.widget<Text>(find.text(text));
      expect(widget.maxLines, 1, reason: text);
      expect(widget.overflow, TextOverflow.ellipsis, reason: text);
    }
  });
}
