import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/person_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

import 'package:app/shared/widgets/premium_ring.dart';

// The numbers come from the List row component of Figma (`17:48989`): 350 x 76, the
// card color with corners of 12, 16 inside, the picture of 44 and the name (Inter
// Semi Bold 14, a line of 22) 12 apart, and the arrow of 18 at the right edge.

Widget _page({
  String name = 'Julian K.',
  ImageProvider? image,
  VoidCallback? onTap,
  double width = 350,
}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: PersonRow(name: name, image: image, onTap: onTap),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the row is 350 x 76', (tester) async {
    await tester.pumpWidget(_page());

    expect(tester.getSize(find.byType(PersonRow)), const Size(350, 76));
  });

  testWidgets('the card color, corners of 12 and the shadow of the cards', (
    tester,
  ) async {
    await tester.pumpWidget(_page());

    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(PersonRow),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, AppColors.surfaceCard);
    expect(decoration.borderRadius, BorderRadius.circular(12));
    expect(decoration.boxShadow, AppShadows.card);
  });

  testWidgets('the picture is 44 at (16, 16), the name 12 after it, in the '
      'middle', (tester) async {
    await tester.pumpWidget(_page());

    expect(
      tester.getRect(find.byType(AppAvatar)),
      const Rect.fromLTWH(16, 16, 44, 44),
    );
    final name = tester.getRect(find.text('Julian K.'));
    expect(name.left, 72);
    expect(name.top, 27);
    expect(name.height, 22);
    final style = tester.widget<Text>(find.text('Julian K.')).style!;
    expect(style.fontSize, 14);
    expect(style.fontWeight, FontWeight.w600);
    expect(style.color, AppColors.textPrimary);
  });

  testWidgets('the name has 232 of room (12 before the arrow)', (tester) async {
    await tester.pumpWidget(_page(name: 'A very long name ' * 10));

    expect(tester.getRect(find.textContaining('A very long')).width, 232);
  });

  testWidgets('two rows are two stops for a screen reader, not one', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Column(
            children: [
              // No tap: such rows have no action to keep them apart.
              PersonRow(name: 'Julian K.'),
              PersonRow(name: 'Sara Chen'),
            ],
          ),
        ),
      ),
    );

    expect(find.bySemanticsLabel('Julian K.'), findsOneWidget);
    expect(find.bySemanticsLabel('Sara Chen'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the arrow is 18, soft, at 16 from the right edge', (
    tester,
  ) async {
    await tester.pumpWidget(_page());

    final arrow = tester.widgetList<SvgPicture>(find.byType(SvgPicture)).last;
    expect(
      arrow.bytesLoader.toString(),
      contains('assets/icons/chevron_right.svg'),
    );
    expect(
      arrow.colorFilter,
      const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
    );
    expect(
      tester.getRect(find.byWidget(arrow)),
      const Rect.fromLTWH(316, 29, 18, 18),
    );
  });

  testWidgets('a person with no picture has the person icon; with an address '
      'the picture is the network one', (tester) async {
    await tester.pumpWidget(_page());
    expect(tester.widget<AppAvatar>(find.byType(AppAvatar)).image, isNull);

    await tester.pumpWidget(
      _page(image: const NetworkImage('https://x.test/a.png')),
    );
    expect(
      (tester.widget<AppAvatar>(find.byType(AppAvatar)).image! as NetworkImage)
          .url,
      'https://x.test/a.png',
    );
  });

  testWidgets('a very long name ends with "…" and does not overflow', (
    tester,
  ) async {
    await tester.pumpWidget(_page(name: 'A very long name ' * 10));

    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.textContaining('A very long name'));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(tester.getSize(find.byType(PersonRow)).height, 76);
  });

  testWidgets('a tap calls onTap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_page(onTap: () => taps++));

    await tester.tap(find.text('Julian K.'));
    await tester.tapAt(const Offset(340, 38));

    expect(taps, 2);
  });

  testWidgets('a screen reader finds a button with the name when the row can '
      'be tapped', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_page(onTap: () {}));

    expect(
      tester.getSemantics(find.byType(PersonRow)),
      isSemantics(label: 'Julian K.', isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });

  testWidgets('without onTap the row is not a button', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_page());

    expect(
      tester.getSemantics(find.byType(PersonRow)),
      isSemantics(label: 'Julian K.'),
    );
    expect(
      tester.getSemantics(find.byType(PersonRow)),
      isNot(isSemantics(isButton: true)),
    );
    handle.dispose();
  });

  testWidgets(
    'a Premium account has the ring of the primary color on its picture (bonus VI.3)',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 350,
                child: PersonRow(name: 'Julian K.', premium: true),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(PremiumRing), findsOneWidget);
      // The row and the picture keep their sizes: the ring is inside the 44.
      expect(tester.getSize(find.byType(PersonRow)), const Size(350, 76));
      expect(tester.getSize(find.byType(AppAvatar)), const Size(44, 44));
    },
  );

  testWidgets('a Free account has no ring', (tester) async {
    await tester.pumpWidget(_page());

    expect(find.byType(PremiumRing), findsNothing);
  });
}
