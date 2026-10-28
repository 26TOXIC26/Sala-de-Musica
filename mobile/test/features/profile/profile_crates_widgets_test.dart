import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/features/profile/crate_collection.dart';
import 'package:app/features/profile/profile_section_title.dart';
import 'package:app/features/profile/profile_stats_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The parts of mini phase 6.4 on the Profile page, drawn alone: the row of numbers of the
// public card, the crates (Figma `1:1569`, the bottom) and the title of a part.

/// Draws [child] [width] wide at the top left, under a parent that has words (a part must
/// stay a node of its own for a screen reader).
Widget _page(Widget child, {double width = 350}) => cardPage(
  Semantics(
    label: 'The page',
    child: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(width: width, child: child),
    ),
  ),
);

Widget _crate({
  String title = 'Late Night Synthesis',
  String subtitle = 'Analog Modular & Drone',
  int tracks = 24,
  ImageProvider? cover,
  VoidCallback? onTap,
}) => CrateCard(
  title: title,
  subtitle: subtitle,
  tracksCount: tracks,
  cover: cover,
  onTap: onTap,
);

void main() {
  setUpAll(loadAppFonts);

  group('the row of numbers', () {
    Widget row({int? rooms = 4, int? crates = 12, int? friends = 142}) => _page(
      ProfileStatsRow(
        roomsHosted: rooms,
        sharedCrates: crates,
        friends: friends,
      ),
      width: 318,
    );

    testWidgets('318 x 50: the text field color, corners of 8', (tester) async {
      await tester.pumpWidget(row());

      expect(tester.getSize(find.byType(ProfileStatsRow)), const Size(318, 50));
      final box = decorationAround(tester, find.text('Rooms Hosted'));
      expect(box.color, AppColors.surfaceTextField);
      expect(box.borderRadius, BorderRadius.circular(8));
    });

    testWidgets(
      '3 columns of 98, 4 apart, 8 inside; each number in the middle of its column',
      (tester) async {
        await tester.pumpWidget(row());
        final origin = tester.getTopLeft(find.byType(ProfileStatsRow));

        for (final (number, name, left) in const [
          ('4', 'Rooms Hosted', 8.0),
          ('12', 'Shared Crates', 110.0),
          ('142', 'Friends', 212.0),
        ]) {
          final value = tester.getRect(find.text(number)).shift(-origin);
          final label = tester.getRect(find.text(name)).shift(-origin);
          expect(value.center.dx, closeTo(left + 49, 0.01), reason: number);
          expect(label.center.dx, closeTo(left + 49, 0.01), reason: name);
          expect(value.top, 8, reason: number);
          expect(value.height, 16, reason: number);
          // 2 under the number.
          expect(label.top, 8 + 16 + 2, reason: name);
          expect(label.height, 16, reason: name);
        }
      },
    );

    testWidgets(
      'the number: Inter Semi Bold 14, tracking 0.28; its name: Medium 12, 0.24, soft',
      (tester) async {
        await tester.pumpWidget(row());

        final number = styleOf(tester, '12');
        expect(
          (number.fontSize, number.fontWeight, number.letterSpacing),
          (14, FontWeight.w600, 0.28),
        );
        expect(number.color, AppColors.textPrimary);
        final name = styleOf(tester, 'Shared Crates');
        expect(
          (name.fontSize, name.fontWeight, name.letterSpacing, name.color),
          (12, FontWeight.w500, 0.24, AppColors.textSoft),
        );
        for (final text in ['12', 'Shared Crates']) {
          final widget = tester.widget<Text>(find.text(text));
          expect(
            (widget.maxLines, widget.overflow),
            (1, TextOverflow.ellipsis),
          );
        }
      },
    );

    testWidgets('a number that is not known is a dash', (tester) async {
      await tester.pumpWidget(row(rooms: null, crates: 0, friends: null));

      expect(find.text('–'), findsNWidgets(2));
      expect(find.text('0'), findsOneWidget);
    });

    testWidgets(
      'a screen reader: each column is one node with its name and its number',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(row(friends: null));

        for (final label in const [
          'Rooms Hosted: 4',
          'Shared Crates: 12',
          'Friends: not known yet',
        ]) {
          final node = tester.getSemantics(find.bySemanticsLabel(label));
          expect(node.rect.width, 98, reason: label);
        }
        expect(find.bySemanticsLabel('Rooms Hosted'), findsNothing);
        expect(find.bySemanticsLabel('4'), findsNothing);
        handle.dispose();
      },
    );
  });

  group('a crate', () {
    testWidgets(
      '171 x 219: the chip color, corners of 12, the shadow of a floating thing',
      (tester) async {
        await tester.pumpWidget(_page(_crate(), width: 171));

        expect(tester.getSize(find.byType(CrateCard)), const Size(171, 219));
        final box = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(CrateCard),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final decoration = box.decoration as BoxDecoration;
        expect(decoration.color, AppColors.surfaceChip);
        expect(decoration.borderRadius, BorderRadius.circular(12));
        expect(decoration.boxShadow, AppShadows.floating);
      },
    );

    testWidgets(
      'the picture: 155 square at 8, the raised color, corners of 8',
      (tester) async {
        await tester.pumpWidget(_page(_crate(), width: 171));

        final clip = find.descendant(
          of: find.byType(CrateCard),
          matching: find.byType(ClipRRect),
        );
        expect(tester.getRect(clip), const Rect.fromLTWH(8, 8, 155, 155));
        expect(
          tester.widget<ClipRRect>(clip).borderRadius,
          BorderRadius.circular(8),
        );
        final back = tester.widget<ColoredBox>(
          find.descendant(of: clip, matching: find.byType(ColoredBox)).first,
        );
        expect(back.color, AppColors.surfaceRaised);
        // No cover: the music note fills the picture.
        expect(
          tester.getRect(find.byType(EventCoverPlaceholder)),
          const Rect.fromLTWH(8, 8, 155, 155),
        );
      },
    );

    testWidgets(
      'the pill: 8 from the bottom left of the picture, round, the page color, cyan bars of 8',
      (tester) async {
        await tester.pumpWidget(_page(_crate(), width: 171));

        final words = find.text('24 Tracks');
        final pill = find
            .ancestor(of: words, matching: find.byType(DecoratedBox))
            .first;
        final rect = tester.getRect(pill);
        expect(rect.left, 8 + 8);
        expect(rect.bottom, 8 + 155 - 8);
        expect(rect.height, 2 + 16 + 2);
        final decoration =
            tester.widget<DecoratedBox>(pill).decoration as BoxDecoration;
        expect(decoration.color, AppColors.backgroundPage);
        expect(decoration.borderRadius, BorderRadius.circular(9999));
        expect(decoration.boxShadow, AppShadows.subtle);
        expectSize(tester, iconNamed('bars_8.svg'), 8, 8);
        expect(tester.getRect(iconNamed('bars_8.svg')).left, rect.left + 8);
        expect(
          iconColor(tester, 'bars_8.svg'),
          const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
        );
        // 4 after the bars, 8 after the words.
        expect(tester.getRect(words).left, rect.left + 8 + 8 + 4);
        expect(tester.getRect(words).right, rect.right - 8);
        final style = styleOf(tester, '24 Tracks');
        expect(
          (style.fontSize, style.fontWeight, style.letterSpacing),
          (12, FontWeight.w500, 0.24),
        );
        expect(style.height! * 12, closeTo(16, 0.001));
        expect(style.color, AppColors.textPrimary);
      },
    );

    testWidgets(
      'a cover fills the picture (cut to a square), and the note of no picture is 32 high',
      (tester) async {
        await tester.pumpWidget(
          _page(
            _crate(
              cover: const AssetImage('assets/images/event_cover_live.jpg'),
            ),
            width: 171,
          ),
        );
        await tester.pumpAndSettle();

        final image = find.byType(Image);
        expect(tester.getRect(image), const Rect.fromLTWH(8, 8, 155, 155));
        expect(tester.widget<Image>(image).fit, BoxFit.cover);

        await tester.pumpWidget(_page(_crate(), width: 171));
        expect(
          tester
              .widget<EventCoverPlaceholder>(find.byType(EventCoverPlaceholder))
              .noteHeight,
          32,
        );
      },
    );

    testWidgets('1 Track', (tester) async {
      await tester.pumpWidget(_page(_crate(tracks: 1), width: 171));

      expect(find.text('1 Track'), findsOneWidget);
    });

    testWidgets(
      'the name 10 under the picture (Semi Bold 14, line 20) and the line under it (12, soft)',
      (tester) async {
        await tester.pumpWidget(_page(_crate(), width: 171));

        final name = tester.getRect(find.text('Late Night Synthesis'));
        expect(name.left, 8);
        expect(name.top, 8 + 155 + 10);
        expect(name.height, 20);
        final line = tester.getRect(find.text('Analog Modular & Drone'));
        expect(line.left, 8);
        expect(line.top, name.bottom);
        expect(line.height, 18);
        // 8 under the line.
        expect(line.bottom, 219 - 8);
        final nameStyle = styleOf(tester, 'Late Night Synthesis');
        expect(
          (nameStyle.fontSize, nameStyle.fontWeight, nameStyle.letterSpacing),
          (14, FontWeight.w600, 0.14),
        );
        final lineStyle = styleOf(tester, 'Analog Modular & Drone');
        expect(
          (lineStyle.fontSize, lineStyle.letterSpacing, lineStyle.color),
          (12, 0.12, AppColors.textSoft),
        );
      },
    );

    testWidgets('long words are cut with … on one line', (tester) async {
      final long = 'Late Night Synthesis ' * 5;
      await tester.pumpWidget(
        _page(_crate(title: long, subtitle: long), width: 171),
      );

      for (final text in tester.widgetList<Text>(find.text(long))) {
        expect((text.maxLines, text.overflow), (1, TextOverflow.ellipsis));
      }
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(CrateCard)), const Size(171, 219));
    });

    testWidgets('a picture that cannot be loaded shows the music note', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          _crate(cover: const AssetImage('assets/images/missing.png')),
          width: 171,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EventCoverPlaceholder), findsOneWidget);
      expect(
        tester
            .widget<EventCoverPlaceholder>(find.byType(EventCoverPlaceholder))
            .noteHeight,
        32,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tap anywhere on the card calls its function', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(_page(_crate(onTap: () => taps++), width: 171));

      await tester.tap(find.text('Late Night Synthesis'));
      await tester.tap(find.text('24 Tracks'));
      await tester.tapAt(const Offset(80, 60));

      expect(taps, 3);
    });

    testWidgets(
      'a screen reader: one button with its words; the pill has no node of its own',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(_page(_crate(onTap: () {}), width: 171));

        expect(
          tester.getSemantics(
            find.bySemanticsLabel(
              'Late Night Synthesis, Analog Modular & Drone, 24 Tracks',
            ),
          ),
          isSemantics(
            label: 'Late Night Synthesis, Analog Modular & Drone, 24 Tracks',
            isButton: true,
            hasTapAction: true,
            rect: const Rect.fromLTWH(0, 0, 171, 219),
          ),
        );
        expect(find.bySemanticsLabel('24 Tracks'), findsNothing);
        expect(find.bySemanticsLabel('Late Night Synthesis'), findsNothing);
        // Nothing under it: no second node to tap, no picture, no words said twice.
        expect(
          tester
              .getSemantics(
                find.bySemanticsLabel(
                  'Late Night Synthesis, Analog Modular & Drone, 24 Tracks',
                ),
              )
              .childrenCount,
          0,
        );
        handle.dispose();
      },
    );
  });

  group('the row of crates', () {
    testWidgets('two crates of 171, 8 apart, in 350', (tester) async {
      await tester.pumpWidget(
        _page(
          CrateRow(
            cards: [
              _crate(title: 'One'),
              _crate(title: 'Two'),
            ],
          ),
        ),
      );

      final cards = find.byType(CrateCard);
      expect(tester.getRect(cards.first), const Rect.fromLTWH(0, 0, 171, 219));
      expect(tester.getRect(cards.last), const Rect.fromLTWH(179, 0, 171, 219));
    });

    testWidgets('it takes one or two crates, not more', (tester) async {
      await tester.pumpWidget(
        _page(CrateRow(cards: [_crate(), _crate(), _crate()])),
      );

      expect(tester.takeException(), isAssertionError);
    });

    testWidgets('one crate keeps the width of one column', (tester) async {
      await tester.pumpWidget(_page(CrateRow(cards: [_crate()])));

      expect(
        tester.getRect(find.byType(CrateCard)),
        const Rect.fromLTWH(0, 0, 171, 219),
      );
    });
  });

  group('View all', () {
    testWidgets(
      'the words (Medium 12, soft) and 2 after them a soft chevron of 4.32 x 7',
      (tester) async {
        await tester.pumpWidget(
          _page(
            Align(
              alignment: Alignment.topLeft,
              child: ViewAllLink(count: 12, onTap: () {}),
            ),
          ),
        );

        final words = tester.getRect(find.text('View all (12)'));
        expect(words.height, 16);
        final style = styleOf(tester, 'View all (12)');
        expect(
          (style.fontSize, style.fontWeight, style.letterSpacing, style.color),
          (12, FontWeight.w500, 0.24, AppColors.textSoft),
        );
        expectSize(tester, iconNamed('chevron_right_7.svg'), 4.31667, 7);
        final chevron = tester.getRect(iconNamed('chevron_right_7.svg'));
        expect(chevron.left, words.right + 2);
        expect(chevron.center.dy, words.center.dy);
        expect(
          iconColor(tester, 'chevron_right_7.svg'),
          const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
        );
        // As wide as its words and its chevron (it does not take the free room).
        expect(
          tester.getSize(find.byType(ViewAllLink)).width,
          closeTo(words.width + 2 + 4.31667, 0.001),
        );
      },
    );

    testWidgets(
      'a tap on the words or on the chevron calls its function; a button for a screen reader',
      (tester) async {
        final handle = tester.ensureSemantics();
        var taps = 0;
        await tester.pumpWidget(
          _page(
            Align(
              alignment: Alignment.topLeft,
              child: ViewAllLink(count: 3, onTap: () => taps++),
            ),
          ),
        );

        await tester.tap(find.text('View all (3)'));
        await tester.tap(iconNamed('chevron_right_7.svg'));
        // Between the words and the chevron.
        final words = tester.getRect(find.text('View all (3)'));
        await tester.tapAt(Offset(words.right + 1, words.center.dy));
        expect(taps, 3);
        expect(
          tester.getSemantics(find.bySemanticsLabel('View all (3)')),
          isSemantics(
            label: 'View all (3)',
            isButton: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      },
    );
  });

  group('the title of a part', () {
    testWidgets(
      'the label 4 down, the title under it; something on the right in the middle',
      (tester) async {
        await tester.pumpWidget(
          _page(
            ProfileSectionTitle(
              label: 'CRATE COLLECTION',
              title: 'Curated Vinyl Crates',
              trailing: ViewAllLink(count: 12, onTap: () {}),
            ),
          ),
        );

        final label = tester.getRect(find.text('CRATE COLLECTION'));
        expect((label.left, label.top, label.height), (0, 4, 16));
        final title = tester.getRect(find.text('Curated Vinyl Crates'));
        expect((title.left, title.top, title.height), (0, 20, 24));
        expect(
          tester.getSize(find.byType(ProfileSectionTitle)),
          const Size(350, 44),
        );
        final link = tester.getRect(find.byType(ViewAllLink));
        expect(link.right, 350);
        // In the middle of the 40 of the label and the title.
        expect(link.top, 4 + 12);
        expect(styleOf(tester, 'CRATE COLLECTION').color, AppColors.accentCyan);
        final style = styleOf(tester, 'Curated Vinyl Crates');
        expect((style.fontSize, style.letterSpacing), (18, -0.09));
        expect(style.height! * 18, closeTo(24, 0.001));
      },
    );

    testWidgets('without something on the right: the same place', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          const ProfileSectionTitle(
            label: 'PRIVACY ARCHITECTURE',
            title: 'Information Access Layers',
          ),
        ),
      );

      expect(
        tester.getTopLeft(find.text('PRIVACY ARCHITECTURE')),
        const Offset(0, 4),
      );
      expect(
        tester.getTopLeft(find.text('Information Access Layers')),
        const Offset(0, 20),
      );
    });
  });
}
