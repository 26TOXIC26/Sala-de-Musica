import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/events/events_intro.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The title block of the Events tab (mini phase 4.4). The numbers come from the
// Figma frame "Music Room — Events Discovery" (`1:502`), block `1:506`: 350 x 66, the
// title of 30, the sentence of 2 lines of 18, and a round-cornered button of 40 on
// the right.

Widget _page(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        // The width of the phone (390), with 20 at each side like on the page.
        child: SizedBox(
          width: 390,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: child,
          ),
        ),
      ),
    ),
  );
}

const _sentence = 'Live social rooms, proximity beats, and shared queues';

void main() {
  setUpAll(loadAppFonts);

  group('EventsIntro', () {
    testWidgets('is 350 x 66: the title, the sentence on 2 lines, the button', (
      tester,
    ) async {
      await tester.pumpWidget(_page(const EventsIntro()));

      expect(
        tester.getRect(find.byType(EventsIntro)),
        const Rect.fromLTWH(20, 0, 350, 66),
      );
      // The title is 30 high; the sentence starts under it, 2 lines of 18.
      final title = tester.getRect(find.text('Discover Events'));
      expect(title.left, 20);
      expect(title.top, 0);
      expect(title.height, 30);
      final sentence = tester.getRect(find.text(_sentence));
      expect(sentence.top, 30);
      expect(sentence.height, 36);
      expect(sentence.left, 20);
    });

    testWidgets('the sentence breaks after "shared" like in Figma', (
      tester,
    ) async {
      await tester.pumpWidget(_page(const EventsIntro()));

      final paragraph = tester.renderObject<RenderParagraph>(
        find.text(_sentence),
      );
      expect(paragraph.size.height, 36);
      double lineOf(String word) {
        final start = _sentence.indexOf(word);
        return paragraph
            .getBoxesForSelection(
              TextSelection(
                baseOffset: start,
                extentOffset: start + word.length,
              ),
            )
            .single
            .top;
      }

      // A box starts a little under the top of its line.
      expect(lineOf('shared'), lessThan(18));
      expect(lineOf('queues'), greaterThanOrEqualTo(18));
    });

    testWidgets('the texts: Plus Jakarta 22 for the title, Inter 12 soft for '
        'the sentence', (tester) async {
      await tester.pumpWidget(_page(const EventsIntro()));

      final title = tester.widget<Text>(find.text('Discover Events')).style!;
      expect(title.fontFamily, AppText.titleFont);
      expect(title.fontSize, 22);
      expect(title.fontWeight, FontWeight.w600);
      expect(title.height, closeTo(30 / 22, 0.001));
      expect(title.letterSpacing, -0.22);
      expect(title.color, AppColors.textPrimary);

      final sentence = tester.widget<Text>(find.text(_sentence)).style!;
      expect(sentence.fontFamily, AppText.bodyFont);
      expect(sentence.fontSize, 12);
      expect(sentence.fontWeight, FontWeight.w400);
      expect(sentence.color, AppColors.textSoft);
      expect(sentence.letterSpacing, 0.12);
    });

    testWidgets('the radar button is 40 x 40 at the right edge, 13 from the '
        'top, with a shadow and corners of 12', (tester) async {
      await tester.pumpWidget(_page(const EventsIntro()));

      final button = find.byType(InkWell);
      expect(tester.getRect(button), const Rect.fromLTWH(330, 13, 40, 40));
      final material = tester.widget<Material>(
        find.ancestor(of: button, matching: find.byType(Material)).first,
      );
      expect(material.color, AppColors.surfaceChip);
      expect(material.borderRadius, BorderRadius.circular(12));
      final box = tester.widget<DecoratedBox>(
        find.ancestor(of: button, matching: find.byType(DecoratedBox)).first,
      );
      expect((box.decoration as BoxDecoration).boxShadow, AppShadows.subtle);
      expect(
        (box.decoration as BoxDecoration).borderRadius,
        BorderRadius.circular(12),
      );
      // The wave of a tap has the same corners.
      expect(
        tester.widget<InkWell>(button).borderRadius,
        BorderRadius.circular(12),
      );
    });

    testWidgets('the radar is cyan, 17 wide, in the middle of the button', (
      tester,
    ) async {
      await tester.pumpWidget(_page(const EventsIntro()));

      final radar = find.byType(SvgPicture);
      final picture = tester.widget<SvgPicture>(radar);
      expect(
        (picture.bytesLoader as SvgAssetLoader).assetName,
        'assets/icons/radar_17.svg',
      );
      expect(
        picture.colorFilter,
        const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
      );
      final size = tester.getSize(radar);
      expect(size.width, closeTo(16.6667, 0.001));
      expect(size.height, closeTo(11.7917, 0.001));
      expect(tester.getCenter(radar), tester.getCenter(find.byType(InkWell)));
    });

    testWidgets('a tap on the radar calls onRadar; with no onRadar it does '
        'nothing', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_page(EventsIntro(onRadar: () => taps++)));
      await tester.tap(find.byType(InkWell));
      await tester.tap(find.byType(InkWell));
      expect(taps, 2);

      await tester.pumpWidget(_page(const EventsIntro()));
      await tester.tap(find.byType(InkWell));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('the radar button is a button with a name', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_page(const EventsIntro()));

      final node = tester.getSemantics(find.byType(InkWell));
      expect(node.label, 'Nearby radar');
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.flagsCollection.isEnabled.toBoolOrNull(), isTrue);
      handle.dispose();
    });
  });
}
