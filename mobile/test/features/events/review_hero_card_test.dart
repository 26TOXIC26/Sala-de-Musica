import 'dart:convert';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/features/events/review_hero_card.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/premium_ring.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The first card of the review page (mini phase 4.11). The numbers come from the Figma
// frame "Music Room — Create Room Review" (`1:286`), card `1:305`, 350 wide: a cover of
// 176, then 16 around the content and 8 between its blocks.

final _pixel = MemoryImage(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
    '60e6kgAAAABJRU5ErkJggg==',
  ),
);

Widget _card({
  String badge = 'Public Room',
  String? perimeter,
  String eyebrow = 'Sunday Session',
  String title = 'Midnight Grooves',
  String hostName = 'Maya Lin',
  ImageProvider? hostPicture,
  bool hostPremium = false,
  String description = 'Downtempo soul and dusty breaks.',
}) {
  return ReviewHeroCard(
    badge: badge,
    perimeter: perimeter,
    eyebrow: eyebrow,
    title: title,
    hostName: hostName,
    hostPicture: hostPicture,
    hostPremium: hostPremium,
    description: description,
  );
}

Rect _pillAround(WidgetTester tester, String text) {
  return tester.getRect(
    find
        .ancestor(of: find.text(text), matching: find.byType(DecoratedBox))
        .first,
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the cover', () {
    testWidgets('is 176 high over the whole width, a dark tile with a note', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(
        tester.getRect(find.byType(EventCoverPlaceholder)),
        const Rect.fromLTWH(0, 0, 350, 176),
      );
    });

    testWidgets(
      'fades to the card color at the bottom: 100, 60 and 0 percent',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final fade = tester
            .widgetList<DecoratedBox>(find.byType(DecoratedBox))
            .map((box) => box.decoration)
            .whereType<BoxDecoration>()
            .singleWhere((decoration) => decoration.gradient != null);
        final gradient = fade.gradient! as LinearGradient;
        expect(gradient.begin, Alignment.bottomCenter);
        expect(gradient.end, Alignment.topCenter);
        expect(gradient.colors, [
          AppColors.surfaceTextField,
          AppColors.surfaceTextField.withValues(alpha: 0.6),
          AppColors.surfaceTextField.withValues(alpha: 0),
        ]);
        expect(gradient.stops, [0, 0.5, 1]);
      },
    );

    testWidgets(
      'the badge is 8 from the top left: 24 high, the page color, a green '
      'dot of 8, 4, then the words',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final pill = _pillAround(tester, 'Public Room');
        expect(pill.left, 8);
        expect(pill.top, 8);
        expect(pill.height, 24);
        final text = tester.getRect(find.text('Public Room'));
        expect(text.left, 8 + 10 + 8 + 4);
        expect(pill.right - text.right, 10);
        final decoration = decorationAround(tester, find.text('Public Room'));
        expect(decoration.color, AppColors.backgroundPage);
        expect(decoration.borderRadius, BorderRadius.circular(999));
        expect(decoration.boxShadow, AppShadows.subtle);
      },
    );

    testWidgets(
      'the badge words are Inter Medium 12, a line of 16, tracking 0.24',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final style = styleOf(tester, 'Public Room');
        expect(style.fontWeight, FontWeight.w500);
        expect(style.fontSize, 12);
        expect(style.height, closeTo(16 / 12, 0.001));
        expect(style.letterSpacing, 0.24);
        expect(style.color, AppColors.textPrimary);
      },
    );

    testWidgets('the dot of the badge is green and 8 wide', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final dot = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).shape == BoxShape.circle &&
            (widget.decoration as BoxDecoration).color ==
                AppColors.statusSuccess,
      );
      expect(tester.getRect(dot.first), const Rect.fromLTWH(18, 16, 8, 8));
    });

    testWidgets(
      'the pill on the right is 8 from the corner, the card color, 14 '
      'SemiBold in soft',
      (tester) async {
        await tester.pumpWidget(cardPage(_card(perimeter: '50 m Perimeter')));

        final pill = _pillAround(tester, '50 m Perimeter');
        expect(pill.right, 350 - 8);
        expect(pill.top, 8);
        expect(pill.height, 24);
        final text = tester.getRect(find.text('50 m Perimeter'));
        expect(pill.right - text.right, 10);
        expect(text.left - pill.left, 10);
        expect(
          decorationAround(tester, find.text('50 m Perimeter')).color,
          AppColors.surfaceCard,
        );
        final style = styleOf(tester, '50 m Perimeter');
        expect(style.fontWeight, FontWeight.w600);
        expect(style.fontSize, 14);
        expect(style.height, closeTo(16 / 14, 0.001));
        expect(style.letterSpacing, 0.28);
        expect(style.color, AppColors.textSoft);
      },
    );

    testWidgets('with no perimeter there is no pill on the right', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(find.textContaining('Perimeter'), findsNothing);
    });
  });

  group('the title', () {
    testWidgets(
      'the small line is 16 from the left, 16 under the cover, in capital '
      'letters, cyan, Inter Medium 12 with a tracking of 0.3',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final rect = tester.getRect(find.text('SUNDAY SESSION'));
        expect(rect.left, 16);
        expect(rect.top, 176 + 16);
        expect(rect.height, 16);
        final style = styleOf(tester, 'SUNDAY SESSION');
        expect(style.fontWeight, FontWeight.w500);
        expect(style.fontSize, 12);
        expect(style.height, closeTo(16 / 12, 0.001));
        expect(style.letterSpacing, 0.3);
        expect(style.color, AppColors.actionPrimary);
      },
    );

    testWidgets(
      'the title is 2 under it: Plus Jakarta SemiBold 22, a line of 30, '
      'tracking -0.55',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final rect = tester.getRect(find.text('Midnight Grooves'));
        expect(rect.left, 16);
        expect(rect.top, 176 + 16 + 16 + 2);
        expect(rect.height, 30);
        final style = styleOf(tester, 'Midnight Grooves');
        expect(style.fontFamily, AppText.titleFont);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.fontSize, 22);
        expect(style.height, closeTo(30 / 22, 0.001));
        expect(style.letterSpacing, -0.55);
      },
    );

    testWidgets('a long title takes more lines and pushes the rest down', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card(title: 'A very long name ' * 6)));

      final title = tester.getRect(find.textContaining('A very long name'));
      expect(title.height, greaterThan(60));
      final host = tester.getRect(
        find.text('Hosted by Maya Lin (You)', findRichText: true),
      );
      expect(host.top, greaterThan(title.bottom));
    });

    testWidgets('the tile on the right is 40 x 40, 16 from the edge, with the '
        'waveform of 16.5 x 18.3 in cyan', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final icon = iconNamed('waveform_17.svg');
      expectSize(tester, icon, 16.5, 18.3333);
      final tile = tester.getRect(
        find.ancestor(of: icon, matching: find.byType(DecoratedBox)).first,
      );
      expect(tile, const Rect.fromLTWH(294, 192, 40, 40));
      expect(tester.getCenter(icon), tile.center);
      expect(
        iconColor(tester, 'waveform_17.svg'),
        const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
      );
      final decoration = decorationAround(tester, icon);
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(12));
    });
  });

  group('the host', () {
    testWidgets(
      'the line is 36 high, 8 under the title: a face of 28 at the left',
      (tester) async {
        await tester.pumpWidget(cardPage(_card(description: '')));

        // The heading is 48 high (16, 2, 30): the line starts at 192 + 48 + 8 = 248.
        final face = tester.getRect(find.text('ML'));
        expect(face.center.dx, closeTo(16 + 14, 0.5));
        expect(face.center.dy, closeTo(248 + 4 + 14, 0.5));
      },
    );

    testWidgets(
      'the face is cyan, round, with the first letters of the name in '
      'SemiBold 12 in the page color',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final decoration = decorationAround(tester, find.text('ML'));
        expect(decoration.color, AppColors.actionPrimary);
        expect(decoration.shape, BoxShape.circle);
        final style = styleOf(tester, 'ML');
        expect(style.fontWeight, FontWeight.w600);
        expect(style.fontSize, 12);
        expect(style.color, AppColors.textOnPrimary);
      },
    );

    testWidgets(
      'the green check sits on the corner: 12 wide, 2 outside, with a check of '
      '6.7 x 5.1 in dark green',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final check = iconNamed('check_7.svg');
        expectSize(tester, check, 6.7125, 5.11875);
        expect(
          iconColor(tester, 'check_7.svg'),
          const ColorFilter.mode(AppColors.textOnSuccess, BlendMode.srcIn),
        );
        final badge = decorationAround(tester, check);
        expect(badge.color, AppColors.statusSuccess);
        expect(badge.shape, BoxShape.circle);
        final face = tester.getRect(find.text('ML'));
        final dot = tester.getRect(
          find.ancestor(of: check, matching: find.byType(SizedBox)).first,
        );
        expect(dot.size, const Size(12, 12));
        // The face is 28 wide at x 16 and y 252: the check is 2 beyond its corner.
        expect(dot.right, 16 + 28 + 2);
        expect(dot.bottom, 252 + 28 + 2);
        expect(face.center.dx, closeTo(30, 0.5));
      },
    );

    testWidgets('says Hosted by, with the name in SemiBold, and (You)', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      final text = find.text('Hosted by Maya Lin (You)', findRichText: true);
      expect(text, findsOneWidget);
      // 16 + 28 + 8 from the left.
      expect(tester.getRect(text).left, 52);
      final root = tester.widget<RichText>(text).text as TextSpan;
      expect(root.style!.fontSize, 14);
      expect(root.style!.fontWeight, FontWeight.w400);
      final inner = root.children!.single as TextSpan;
      final name = inner.children!.last as TextSpan;
      expect(name.text, 'Maya Lin (You)');
      expect(name.style!.fontWeight, FontWeight.w600);
    });

    testWidgets(
      'a name that is not known says Hosted by You, with a person in the '
      'face',
      (tester) async {
        await tester.pumpWidget(cardPage(_card(hostName: '')));

        expect(find.text('Hosted by You', findRichText: true), findsOneWidget);
        expect(iconNamed('user_round.svg'), findsOneWidget);
        expect(find.text('ML'), findsNothing);
      },
    );

    testWidgets(
      'the picture of the host (the user) shows in the face, in place of the '
      'letters, with the green check on its corner',
      (tester) async {
        await tester.pumpWidget(cardPage(_card(hostPicture: _pixel)));

        final picture = find.byType(AppAvatar);
        expect(picture, findsOneWidget);
        expect(tester.getSize(picture), const Size(28, 28));
        // The same place as the face with letters: 16 from the left.
        expect(tester.getRect(picture).left, 16);
        expect(find.text('ML'), findsNothing);
        expect(iconNamed('check_7.svg'), findsOneWidget);
        expect(
          find.text('Hosted by Maya Lin (You)', findRichText: true),
          findsOneWidget,
        );
      },
    );

    testWidgets('a Premium host has the ring of the primary color on the '
        'picture, inside the same 28', (tester) async {
      await tester.pumpWidget(
        cardPage(_card(hostPicture: _pixel, hostPremium: true)),
      );

      expect(tester.widget<AppAvatar>(find.byType(AppAvatar)).premium, isTrue);
      expect(find.byType(PremiumRing), findsOneWidget);
      expect(tester.getSize(find.byType(AppAvatar)), const Size(28, 28));
    });

    testWidgets('a host with no picture keeps the letters, with no ring', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card(hostPremium: true)));

      expect(find.byType(AppAvatar), findsNothing);
      expect(find.byType(PremiumRing), findsNothing);
      expect(find.text('ML'), findsOneWidget);
    });

    testWidgets('there is no chip Master Host', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(find.text('Master Host'), findsNothing);
    });

    test(
      'initialsOf: the first letter of the first two words, in capitals',
      () {
        expect(ReviewHeroCard.initialsOf('Maya Lin'), 'ML');
        expect(ReviewHeroCard.initialsOf('maya'), 'M');
        expect(ReviewHeroCard.initialsOf('  alice   bob   carol '), 'AB');
        expect(ReviewHeroCard.initialsOf('Élodie Durand'), 'ÉD');
        expect(ReviewHeroCard.initialsOf('   '), '');
        expect(ReviewHeroCard.initialsOf(''), '');
      },
    );
  });

  group('the quote', () {
    testWidgets(
      'is 8 under the host line: the chip color, corners of 8, 8 inside',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final text = find.text('“Downtempo soul and dusty breaks.”');
        final box = tester.getRect(
          find.ancestor(of: text, matching: find.byType(DecoratedBox)).first,
        );
        // The line of the host ends at 248 + 36; then 8.
        expect(box.top, 248 + 36 + 8);
        expect(box.left, 16);
        expect(box.width, 318);
        final decoration = decorationAround(tester, text);
        expect(decoration.color, AppColors.surfaceChip);
        expect(decoration.borderRadius, BorderRadius.circular(8));
        expect(tester.getRect(text).top - box.top, 8);
      },
    );

    testWidgets(
      'the mark is cyan, 12.75 x 11, 8 from the left, then 8, then the '
      'text in italics',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final mark = iconNamed('quote_13.svg');
        expectSize(tester, mark, 12.75, 11);
        expect(
          iconColor(tester, 'quote_13.svg'),
          const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
        );
        expect(tester.getRect(mark).left, 16 + 8);
        final text = tester.getRect(
          find.text('“Downtempo soul and dusty breaks.”'),
        );
        expect(text.left, 16 + 8 + 12.75 + 8);
      },
    );

    testWidgets(
      'the text is Inter Italic 12, a line of 18, tracking 0.12, soft, in '
      'quotes',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final style = styleOf(tester, '“Downtempo soul and dusty breaks.”');
        expect(style.fontStyle, FontStyle.italic);
        expect(style.fontSize, 12);
        expect(style.height, closeTo(18 / 12, 0.001));
        expect(style.letterSpacing, 0.12);
        expect(style.color, AppColors.textSoft);
      },
    );

    testWidgets('a long text is shown whole, on as many lines as it needs', (
      tester,
    ) async {
      final long = List.filled(30, 'a line of words').join(' ');
      await tester.pumpWidget(cardPage(_card(description: long)));

      final text = tester.getRect(find.text('“$long”'));
      expect(text.height, greaterThan(100));
    });

    testWidgets(
      'no description: no box and no mark; the card ends 16 under the host '
      'line',
      (tester) async {
        await tester.pumpWidget(cardPage(_card(description: '   ')));

        expect(iconNamed('quote_13.svg'), findsNothing);
        // 176 + 16 + 48 + 8 + 36 + 16.
        expect(tester.getSize(find.byType(ReviewHeroCard)).height, 300);
      },
    );

    testWidgets('with a description of 2 lines the card is 8 + 52 taller', (
      tester,
    ) async {
      final two =
          'Downtempo soul, rare grooves, and dusty breaks. One upvote per '
          'person per track.';
      await tester.pumpWidget(cardPage(_card(description: two)));

      final box = tester.getRect(find.text('“$two”'));
      expect(box.height, 36);
      expect(tester.getSize(find.byType(ReviewHeroCard)).height, 300 + 8 + 52);
    });
  });

  testWidgets('the card has the shadow of the hero card', (tester) async {
    await tester.pumpWidget(cardPage(_card()));

    final shadow = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .where((decoration) => decoration.color == AppColors.surfaceTextField)
        .firstWhere((decoration) => decoration.boxShadow != null)
        .boxShadow!
        .single;
    final expected = AppShadows.reviewHero.single;
    expect(shadow.offset, expected.offset);
    expect(shadow.blurRadius, expected.blurRadius);
    expect(shadow.spreadRadius, expected.spreadRadius);
    expect(shadow.color, expected.color);
  });

  group('more checks from the break run (4.11)', () {
    testWidgets('the fade covers the whole cover', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final fade = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).gradient != null,
      );
      expect(tester.getRect(fade), const Rect.fromLTWH(0, 0, 350, 176));
    });

    testWidgets('the note of the cover is 60 high (and 40 wide)', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      expectSize(tester, iconNamed('music_note_13.svg'), 40, 60);
    });

    testWidgets('a long small line stays on one line', (tester) async {
      await tester.pumpWidget(
        cardPage(_card(eyebrow: 'a very long small line ' * 8)),
      );

      final rect = tester.getRect(
        find.textContaining('A VERY LONG SMALL LINE'),
      );
      expect(rect.height, 16);
      final text = tester.widget<Text>(
        find.textContaining('A VERY LONG SMALL LINE'),
      );
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
    });

    testWidgets('the title stops 12 before the tile on the right', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card(title: 'A very long name ' * 4)));

      final title = tester.getRect(find.textContaining('A very long name'));
      final tile = tester.getRect(
        find
            .ancestor(
              of: iconNamed('waveform_17.svg'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(tile.left - title.right, 12);
    });

    testWidgets('the tile and the face have the light shadow', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(
        decorationAround(tester, iconNamed('waveform_17.svg')).boxShadow,
        AppShadows.subtle,
      );
      expect(
        decorationAround(tester, find.text('ML')).boxShadow,
        AppShadows.subtle,
      );
    });

    testWidgets('the person in the face is in the page color', (tester) async {
      await tester.pumpWidget(cardPage(_card(hostName: '')));

      expect(
        iconColor(tester, 'user_round.svg'),
        const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
      );
    });

    testWidgets(
      'the letters of the face: a line of 16 and a tracking of 0.24',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final style = styleOf(tester, 'ML');
        expect(style.height, closeTo(16 / 12, 0.001));
        expect(style.letterSpacing, 0.24);
      },
    );

    testWidgets('the face does not cut its green check', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final stack = tester.widget<Stack>(
        find.ancestor(of: find.text('ML'), matching: find.byType(Stack)).first,
      );
      expect(stack.clipBehavior, Clip.none);
    });

    testWidgets('a long name stays on one line', (tester) async {
      await tester.pumpWidget(cardPage(_card(hostName: 'Maya ' * 30)));

      final rect = tester.getRect(
        find.textContaining('Hosted by', findRichText: true),
      );
      expect(rect.height, 22);
      final text = tester.widget<Text>(
        find.byWidgetPredicate(
          (widget) => widget is Text && widget.textSpan != null,
        ),
      );
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
    });

    testWidgets(
      'the mark is at the top of the box, 3.5 under the top of the text',
      (tester) async {
        final two =
            'Downtempo soul, rare grooves, and dusty breaks. One upvote per '
            'person per track.';
        await tester.pumpWidget(cardPage(_card(description: two)));

        final mark = tester.getRect(iconNamed('quote_13.svg'));
        final text = tester.getRect(find.text('“$two”'));
        expect(mark.top - text.top, 3.5);
      },
    );
  });
}
