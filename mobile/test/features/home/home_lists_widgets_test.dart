import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/features/home/community_queue_card.dart';
import 'package:app/features/home/home_event_card.dart';
import 'package:app/features/home/home_section_heading.dart';
import 'package:app/features/home/taste_row.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/track_artwork.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The parts of the lists of the Home page (mini phase 6.2), 350 wide like in the Figma frame
// `1:779`: the headings (`1:841`, `1:897`, `1:982`), the card *Community Queue In Play*
// (`1:849`), the event cards (`1:908`, `1:943`) and the row *Based on Your Taste* (`1:990`).

Widget _underParent(Widget child) => cardPage(
  SizedBox(
    width: 350,
    height: 400,
    child: Semantics(
      label: 'The page',
      child: Align(alignment: Alignment.topLeft, child: child),
    ),
  ),
);

int _childrenOf(SemanticsNode node) {
  var count = 0;
  node.visitChildren((child) {
    count++;
    return true;
  });
  return count;
}

Widget _top(Widget child) =>
    cardPage(Align(alignment: Alignment.topLeft, child: child));

BoxDecoration _boxOf(WidgetTester tester, Type type) =>
    tester
            .widget<DecoratedBox>(
              find
                  .descendant(
                    of: find.byType(type),
                    matching: find.byType(DecoratedBox),
                  )
                  .first,
            )
            .decoration
        as BoxDecoration;

Widget _queue({
  String room = 'Midnight Grooves',
  String title = 'Borderline',
}) => _top(
  CommunityQueueCard(
    roomName: room,
    title: title,
    artist: 'Tame Impala · The Slow Rush',
    score: 28,
  ),
);

Widget _event({
  bool live = true,
  bool public = true,
  String? playing = 'Melancholy Hill · Gorillaz',
  String? subtitle = 'Brooklyn Soundspace',
  String title = 'Lo-Fi Loft Sanctuary',
  VoidCallback? onTuneIn,
}) => _top(
  HomeEventCard(
    title: title,
    subtitle: subtitle,
    isLive: live,
    timeText: 'in 15m',
    isPublic: public,
    nowPlaying: playing,
    hostName: 'Julian K.',
    onTuneIn: onTuneIn,
  ),
);

void main() {
  setUpAll(loadAppFonts);

  group('the headings', () {
    testWidgets(
      'a title only: Plus Jakarta Sans Semi Bold 18, a line of 24, tracking -0.09',
      (tester) async {
        await tester.pumpWidget(
          _top(const HomeSectionHeading(title: 'Curated')),
        );

        expect(
          tester.getSize(find.byType(HomeSectionHeading)),
          const Size(350, 24),
        );
        final style = styleOf(tester, 'Curated');
        expect(style.fontSize, 18);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.letterSpacing, -0.09);
        expect(style.height, closeTo(24 / 18, 0.001));
      },
    );

    testWidgets(
      'a line under the title: Inter Regular 12, a line of 18, tracking 0.12, soft',
      (tester) async {
        await tester.pumpWidget(
          _top(
            const HomeSectionHeading(title: 'Curated', subtitle: 'Live rooms'),
          ),
        );

        expect(tester.getSize(find.byType(HomeSectionHeading)).height, 42);
        expect(tester.getRect(find.text('Live rooms')).top, 24);
        expect(tester.getRect(find.text('Live rooms')).left, 0);
        final style = styleOf(tester, 'Live rooms');
        expect(style.fontSize, 12);
        expect(style.fontWeight, FontWeight.w400);
        expect(style.letterSpacing, 0.12);
        expect(style.color, AppColors.textSoft);
      },
    );

    testWidgets(
      'an icon before the title: cyan, 12 x 12.98, 8 before the words',
      (tester) async {
        await tester.pumpWidget(
          _top(
            const HomeSectionHeading(
              title: 'Community',
              iconAsset: 'assets/icons/queue_music_13.svg',
            ),
          ),
        );

        final icon = iconNamed('queue_music_13.svg');
        expectSize(tester, icon, 12, 12.984);
        expect(tester.getRect(icon).left, 0);
        expect(tester.getCenter(icon).dy, closeTo(12, 0.01));
        expect(tester.getRect(find.text('Community')).left, closeTo(20, 0.01));
        expect(
          iconColor(tester, 'queue_music_13.svg'),
          const ColorFilter.mode(AppColors.accentCyan, BlendMode.srcIn),
        );
      },
    );

    testWidgets(
      'the right part is at the right end, in the middle, 12 after long words',
      (tester) async {
        final long = 'Curated Active Events ' * 4;
        await tester.pumpWidget(
          _top(
            HomeSectionHeading(
              title: long,
              subtitle: 'Live rooms',
              trailing: const SizedBox(
                width: 22,
                height: 22,
                child: Placeholder(),
              ),
            ),
          ),
        );

        final right = tester.getRect(find.byType(Placeholder));
        expect(right.right, 350);
        expect(right.center.dy, 21);
        expect(
          right.left - tester.getRect(find.text(long)).right,
          closeTo(12, 0.01),
        );
        final text = tester.widget<Text>(find.text(long));
        expect(text.maxLines, 1);
        expect(text.overflow, TextOverflow.ellipsis);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a long line under the title is cut with … too', (
      tester,
    ) async {
      final long = 'Live social rooms in your network ' * 4;
      await tester.pumpWidget(
        _top(HomeSectionHeading(title: 'Curated', subtitle: long)),
      );

      final text = tester.widget<Text>(find.text(long));
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
    });

    testWidgets('a long title after an icon is cut with … and nothing breaks', (
      tester,
    ) async {
      final long = 'Community Queue In Play ' * 4;
      await tester.pumpWidget(
        _top(
          HomeSectionHeading(
            title: long,
            iconAsset: 'assets/icons/queue_music_13.svg',
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.text(long)).right, 350);
    });
  });

  group('the links', () {
    testWidgets(
      'Live Room: Inter Semi Bold 12, a line of 16, tracking 0.24, cyan',
      (tester) async {
        await tester.pumpWidget(
          _top(const HomeLink(label: 'Live Room', strong: true)),
        );

        final style = styleOf(tester, 'Live Room');
        expect(style.fontSize, 12);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.height, closeTo(16 / 12, 0.001));
        expect(style.letterSpacing, 0.24);
        expect(style.color, AppColors.accentCyan);
        expect(iconNamed('chevron_right_7.svg'), findsNothing);
      },
    );

    testWidgets(
      'Explore all: Inter Medium 12 and a cyan chevron of 4.32 x 7, 4 after it',
      (tester) async {
        await tester.pumpWidget(
          _top(const HomeLink(label: 'Explore all', chevron: true)),
        );

        expect(styleOf(tester, 'Explore all').fontWeight, FontWeight.w500);
        final chevron = iconNamed('chevron_right_7.svg');
        expectSize(tester, chevron, 4.31667, 7);
        // 4 of space between the words and the chevron.
        expect(
          tester.getRect(chevron).left,
          closeTo(tester.getRect(find.text('Explore all')).right + 4, 0.01),
        );
        expect(
          tester.getCenter(chevron).dy,
          closeTo(tester.getCenter(find.text('Explore all')).dy, 0.01),
        );
        expect(
          iconColor(tester, 'chevron_right_7.svg'),
          const ColorFilter.mode(AppColors.accentCyan, BlendMode.srcIn),
        );
      },
    );

    testWidgets(
      'a tap anywhere on a link calls it, and a screen reader hears a button',
      (tester) async {
        final handle = tester.ensureSemantics();
        var taps = 0;
        await tester.pumpWidget(
          _top(
            HomeLink(label: 'Explore all', chevron: true, onTap: () => taps++),
          ),
        );

        await tester.tap(find.text('Explore all'));
        await tester.tap(iconNamed('chevron_right_7.svg'));
        expect(taps, 2);
        expect(
          tester.getSemantics(find.bySemanticsLabel('Explore all')),
          isSemantics(label: 'Explore all', isButton: true, hasTapAction: true),
        );
        handle.dispose();
      },
    );
  });

  group('the card Community Queue In Play', () {
    testWidgets(
      'is 350 x 136 (no faces of voters, no Up next): the card color, corners of 16, a thin line',
      (tester) async {
        await tester.pumpWidget(_queue());

        expect(
          tester.getSize(find.byType(CommunityQueueCard)),
          const Size(350, 136),
        );
        final box = _boxOf(tester, CommunityQueueCard);
        expect(box.color, AppColors.surfaceCard);
        expect(box.borderRadius, BorderRadius.circular(16));
        expect(box.border, Border.all(color: AppColors.borderSubtle));
        expect(box.boxShadow, isNull);
      },
    );

    testWidgets(
      'the first row: a cyan dot of 8, Room: the name, and Top contender at the right end',
      (tester) async {
        await tester.pumpWidget(_queue());

        final room = tester.getRect(find.text('Room: Midnight Grooves'));
        expect(room.left, 16 + 8 + 8);
        expect(room.top, 16);
        expect(room.height, 16);
        expect(tester.getRect(find.text('Top contender')).right, 350 - 16);
        for (final text in ['Room: Midnight Grooves', 'Top contender']) {
          final style = styleOf(tester, text);
          expect(style.fontWeight, FontWeight.w500, reason: text);
          expect(style.letterSpacing, 0.24, reason: text);
          expect(style.color, AppColors.textSoft, reason: text);
        }
        final dot = find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).shape == BoxShape.circle &&
              (w.decoration as BoxDecoration).color == AppColors.accentCyan,
        );
        expect(tester.getRect(dot), const Rect.fromLTWH(16, 20, 8, 8));
      },
    );

    testWidgets(
      'the cover: 56 at (16, 40), the small shadow, the badge #1 at (4, 4)',
      (tester) async {
        await tester.pumpWidget(_queue());

        expect(
          tester.getRect(find.byType(TrackArtwork)),
          const Rect.fromLTWH(16, 40, 56, 56),
        );
        expect(
          decorationAround(tester, find.byType(TrackArtwork)).boxShadow,
          AppShadows.subtle,
        );
        final badge = find
            .ancestor(of: find.text('#1'), matching: find.byType(DecoratedBox))
            .first;
        expect(tester.getRect(badge).topLeft, const Offset(20, 44));
        expect(tester.getRect(badge).height, 15);
        final box =
            tester.widget<DecoratedBox>(badge).decoration as BoxDecoration;
        expect(box.color, AppColors.backgroundPage);
        expect(box.borderRadius, BorderRadius.circular(4));
        expect(
          tester.getRect(find.text('#1')).left - tester.getRect(badge).left,
          4,
        );
        expect(styleOf(tester, '#1').color, AppColors.textPrimary);
        // The shadow of the cover has its corners.
        expect(
          decorationAround(tester, find.byType(TrackArtwork)).borderRadius,
          BorderRadius.circular(8),
        );
        final style = styleOf(tester, '#1');
        expect(style.fontSize, 10);
        expect(style.fontWeight, FontWeight.w700);
        expect(style.height, closeTo(15 / 10, 0.001));
      },
    );

    testWidgets(
      'the song: 16 after the cover, Semi Bold 14 (line 20) and the artist under it',
      (tester) async {
        await tester.pumpWidget(_queue());

        final title = tester.getRect(find.text('Borderline'));
        final artist = tester.getRect(find.text('Tame Impala · The Slow Rush'));
        expect(title.left, 16 + 56 + 16);
        expect(title.height, 20);
        expect(artist.top, title.bottom);
        expect(artist.height, 18);
        // In the middle of the cover.
        expect((title.top + artist.bottom) / 2, closeTo(40 + 28, 0.01));
        expect(styleOf(tester, 'Borderline').letterSpacing, 0.14);
        expect(styleOf(tester, 'Borderline').fontWeight, FontWeight.w600);
        final a = styleOf(tester, 'Tame Impala · The Slow Rush');
        expect(a.fontWeight, FontWeight.w400);
        expect(a.letterSpacing, 0.12);
        expect(a.color, AppColors.textSoft);
      },
    );

    testWidgets(
      'the vote capsule: at the right end, the chip color, corners of 8, a cyan thumb and the score',
      (tester) async {
        await tester.pumpWidget(_queue());

        final capsule = find
            .ancestor(of: find.text('28'), matching: find.byType(DecoratedBox))
            .first;
        final rect = tester.getRect(capsule);
        expect(rect.right, 350 - 16);
        // 12 at the sides of the wider of the thumb and the score.
        final scoreWidth = tester.getSize(find.text('28')).width;
        expect(rect.width, 24 + (scoreWidth > 17.5 ? scoreWidth : 17.5));
        expect(rect.height, closeTo(8 + 16.6667 + 2 + 16 + 8, 0.01));
        expect(rect.center.dy, closeTo(40 + 28, 0.01));
        final box =
            tester.widget<DecoratedBox>(capsule).decoration as BoxDecoration;
        expect(box.color, AppColors.surfaceChip);
        expect(box.borderRadius, BorderRadius.circular(8));
        expect(box.boxShadow, AppShadows.subtle);
        expectSize(tester, iconNamed('thumb_up_12.svg'), 17.5, 16.6667);
        expect(
          tester.getRect(iconNamed('thumb_up_12.svg')).top,
          closeTo(rect.top + 8, 0.01),
        );
        expect(
          iconColor(tester, 'thumb_up_12.svg'),
          const ColorFilter.mode(AppColors.accentCyan, BlendMode.srcIn),
        );
        final score = styleOf(tester, '28');
        expect(score.fontSize, 14);
        expect(score.fontWeight, FontWeight.w600);
        expect(score.height, closeTo(16 / 14, 0.001));
        expect(score.letterSpacing, 0.28);
        expect(
          tester.getRect(find.text('28')).top -
              tester.getRect(iconNamed('thumb_up_12.svg')).bottom,
          closeTo(2, 0.01),
        );
      },
    );

    testWidgets(
      'the four bars: 4 wide, 4 apart, 10, 12, 6 and 8 high, cyan at 70, 90, 100 and 80%',
      (tester) async {
        await tester.pumpWidget(_queue());

        final bars = tester
            .widgetList<DecoratedBox>(
              find.descendant(
                of: find.byType(CommunityQueueCard),
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is DecoratedBox &&
                      w.decoration is BoxDecoration &&
                      (w.decoration as BoxDecoration).borderRadius ==
                          BorderRadius.circular(9999),
                ),
              ),
            )
            .toList();
        expect(bars, hasLength(4));
        final rects = [
          for (final bar in bars) tester.getRect(find.byWidget(bar)),
        ];
        expect(rects.map((r) => r.height), [10, 12, 6, 8]);
        expect(rects.map((r) => r.width), [4, 4, 4, 4]);
        expect(rects.map((r) => r.left), [16, 24, 32, 40]);
        for (final r in rects) {
          // In the middle of a row of 12, 12 under the second row, 16 above the bottom.
          expect(r.center.dy, closeTo(136 - 16 - 6, 0.01));
        }
        expect(bars.map((b) => ((b.decoration as BoxDecoration).color!).a), [
          closeTo(0.7, 0.01),
          closeTo(0.9, 0.01),
          closeTo(1.0, 0.01),
          closeTo(0.8, 0.01),
        ]);
        for (final b in bars) {
          expect(
            (b.decoration as BoxDecoration).color!.withValues(alpha: 1),
            AppColors.accentCyan,
          );
        }
      },
    );

    testWidgets('long words are cut with … and nothing breaks', (tester) async {
      final long = 'Midnight Grooves ' * 6;
      await tester.pumpWidget(_queue(room: long, title: long));

      expect(tester.takeException(), isNull);
      for (final text in tester.widgetList<Text>(
        find.textContaining('Midnight'),
      )) {
        expect(text.maxLines, 1);
        expect(text.overflow, TextOverflow.ellipsis);
      }
      expect(
        tester.widget<Text>(find.text('Tame Impala · The Slow Rush')).maxLines,
        1,
      );
      expect(
        tester.widget<Text>(find.text('Tame Impala · The Slow Rush')).overflow,
        TextOverflow.ellipsis,
      );
      expect(find.text('Top contender'), findsOneWidget);
    });

    testWidgets('a long title stops 16 before the vote capsule', (
      tester,
    ) async {
      final long = 'Borderline ' * 8;
      await tester.pumpWidget(_queue(title: long));

      final capsule = find
          .ancestor(of: find.text('28'), matching: find.byType(DecoratedBox))
          .first;
      expect(
        tester.getRect(capsule).left - tester.getRect(find.text(long)).right,
        closeTo(16, 0.01),
      );
    });

    testWidgets('a long room name stops 8 before Top contender', (
      tester,
    ) async {
      final long = 'Midnight Grooves ' * 6;
      await tester.pumpWidget(_queue(room: long));

      expect(
        tester.getRect(find.text('Top contender')).left -
            tester.getRect(find.text('Room: $long')).right,
        closeTo(8, 0.01),
      );
    });

    testWidgets('alone, a link is as wide as its words (not the whole row)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _top(const HomeLink(label: 'Explore all', chevron: true)),
      );

      expect(
        tester.getSize(find.byType(HomeLink)).width,
        closeTo(
          tester.getSize(find.text('Explore all')).width + 4 + 4.31667,
          0.01,
        ),
      );
    });

    testWidgets('a screen reader hears the whole card in one sentence', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_queue());

      expect(
        find.bySemanticsLabel(
          'Top contender in Midnight Grooves: Borderline, Tame Impala · The Slow Rush, 28 votes',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('#1'), findsNothing);
      handle.dispose();
    });

    testWidgets(
      'the queue card is a node of its own, also under a parent with words',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _underParent(
            const CommunityQueueCard(
              roomName: 'Midnight Grooves',
              title: 'Borderline',
              artist: 'Tame Impala',
              score: 28,
            ),
          ),
        );

        final node = tester.getSemantics(
          find.bySemanticsLabel(
            'Top contender in Midnight Grooves: Borderline, Tame Impala, 28 votes',
          ),
        );
        expect(node.rect.size, tester.getSize(find.byType(CommunityQueueCard)));
        handle.dispose();
      },
    );
  });

  group('the event cards', () {
    testWidgets(
      'a card with a song: 350 x 169, the chip color, corners of 16, a thin line',
      (tester) async {
        await tester.pumpWidget(_event());

        expect(
          tester.getSize(find.byType(HomeEventCard)),
          const Size(350, 169),
        );
        final box = _boxOf(tester, HomeEventCard);
        expect(box.color, AppColors.surfaceChip);
        expect(box.borderRadius, BorderRadius.circular(16));
        expect(box.border, Border.all(color: AppColors.borderSubtle));
        expect(box.boxShadow, isNull);
      },
    );

    testWidgets('without a song the cover sets the height: 152', (
      tester,
    ) async {
      await tester.pumpWidget(_event(playing: null));

      expect(tester.getSize(find.byType(HomeEventCard)).height, 152);
      expect(iconNamed('music_note_13.svg'), findsWidgets);
    });

    testWidgets(
      'the cover: 80 at (16, 16), the music note, corners of 8, the small shadow',
      (tester) async {
        await tester.pumpWidget(_event());

        final cover = find.byType(EventCoverPlaceholder);
        expect(tester.getRect(cover), const Rect.fromLTWH(16, 16, 80, 80));
        expect(tester.widget<EventCoverPlaceholder>(cover).noteHeight, 24);
        final clip = tester.widget<ClipRRect>(
          find.ancestor(of: cover, matching: find.byType(ClipRRect)).first,
        );
        expect(clip.borderRadius, BorderRadius.circular(8));
        expect(
          decorationAround(tester, find.byType(ClipRRect)).boxShadow,
          AppShadows.subtle,
        );
        expect(
          decorationAround(tester, find.byType(ClipRRect)).borderRadius,
          BorderRadius.circular(8),
        );
      },
    );

    testWidgets(
      'live: the badge at the bottom left of the cover with a green dot of 6 and Live',
      (tester) async {
        await tester.pumpWidget(_event());

        final badge = find
            .ancestor(
              of: find.text('Live'),
              matching: find.byType(DecoratedBox),
            )
            .first;
        final rect = tester.getRect(badge);
        expect(rect.left, 20);
        expect(rect.bottom, 16 + 80 - 4);
        expect(rect.height, 19);
        final box =
            tester.widget<DecoratedBox>(badge).decoration as BoxDecoration;
        expect(box.color, AppColors.backgroundPage);
        expect(box.borderRadius, BorderRadius.circular(4));
        final style = styleOf(tester, 'Live');
        expect(style.fontSize, 10);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.color, AppColors.statusSuccess);
        final dot = find.descendant(
          of: badge,
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                (w.decoration as BoxDecoration).shape == BoxShape.circle,
          ),
        );
        expect(tester.getSize(dot), const Size(6, 6));
        expect(
          (tester.widget<DecoratedBox>(dot).decoration as BoxDecoration).color,
          AppColors.statusSuccess,
        );
        expect(tester.getRect(dot).left, 26);
        expect(
          tester.getRect(find.text('Live')).left - tester.getRect(dot).right,
          4,
        );
        expect(iconNamed('clock_10.svg'), findsNothing);
      },
    );

    testWidgets('not live yet: a soft clock of 8.33 and the time', (
      tester,
    ) async {
      await tester.pumpWidget(_event(live: false));

      expect(find.text('in 15m'), findsOneWidget);
      expect(find.text('Live'), findsNothing);
      expectSize(tester, iconNamed('clock_10.svg'), 8.33333, 8.33333);
      expect(
        iconColor(tester, 'clock_10.svg'),
        const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
      );
      expect(styleOf(tester, 'in 15m').color, AppColors.textSoft);
    });

    testWidgets(
      'the pill PUBLIC: 16 after the cover, the raised color, Semi Bold 10, soft',
      (tester) async {
        await tester.pumpWidget(_event());

        final pill = find
            .ancestor(
              of: find.text('PUBLIC'),
              matching: find.byType(DecoratedBox),
            )
            .first;
        expect(tester.getRect(pill).topLeft, const Offset(112, 16));
        expect(tester.getRect(pill).height, 19);
        final box =
            tester.widget<DecoratedBox>(pill).decoration as BoxDecoration;
        expect(box.color, AppColors.surfaceRaised);
        expect(box.borderRadius, BorderRadius.circular(4));
        expect(tester.getRect(find.text('PUBLIC')).left, 118);
        // As wide as its words (not the whole column).
        expect(
          tester.getRect(pill).width,
          closeTo(tester.getSize(find.text('PUBLIC')).width + 12, 0.01),
        );
        expect(styleOf(tester, 'PUBLIC').color, AppColors.textSoft);
        expect(styleOf(tester, 'PUBLIC').fontWeight, FontWeight.w600);
        expect(iconNamed('lock_closed_11.svg'), findsNothing);
      },
    );

    testWidgets('INVITE-ONLY has a lock of 6.67 x 8.75, 2 before the words', (
      tester,
    ) async {
      await tester.pumpWidget(_event(public: false));

      expect(find.text('INVITE-ONLY'), findsOneWidget);
      expect(find.text('PUBLIC'), findsNothing);
      expectSize(tester, iconNamed('lock_closed_11.svg'), 6.6667, 8.75);
      expect(
        tester.getRect(find.text('INVITE-ONLY')).left -
            tester.getRect(iconNamed('lock_closed_11.svg')).right,
        closeTo(2, 0.01),
      );
      expect(
        iconColor(tester, 'lock_closed_11.svg'),
        const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
      );
    });

    testWidgets(
      'the name 4 under the pill (Plus Jakarta Sans 16, line 24) and the line under it',
      (tester) async {
        await tester.pumpWidget(_event());

        final title = tester.getRect(find.text('Lo-Fi Loft Sanctuary'));
        expect(title.top, 16 + 19 + 4);
        expect(title.left, 112);
        expect(title.height, 24);
        final style = styleOf(tester, 'Lo-Fi Loft Sanctuary');
        expect(style.fontSize, 16);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.height, closeTo(24 / 16, 0.001));
        expect(style.letterSpacing, 0);
        final sub = tester.getRect(find.text('Brooklyn Soundspace'));
        expect(sub.top, title.bottom);
        expect(sub.height, 18);
        expect(
          styleOf(tester, 'Brooklyn Soundspace').color,
          AppColors.textSoft,
        );
        expect(styleOf(tester, 'Brooklyn Soundspace').letterSpacing, 0.12);
      },
    );

    testWidgets('no line under the name: nothing is drawn for it', (
      tester,
    ) async {
      await tester.pumpWidget(_event(subtitle: null, playing: null));

      expect(find.text('Brooklyn Soundspace'), findsNothing);
      expect(tester.getSize(find.byType(HomeEventCard)).height, 152);
    });

    testWidgets(
      'the song: 8 under the line, the text field color, corners of 6, a cyan note of 6 x 9',
      (tester) async {
        await tester.pumpWidget(_event());

        final pill = find
            .ancestor(
              of: find.text('Melancholy Hill · Gorillaz'),
              matching: find.byType(DecoratedBox),
            )
            .first;
        final rect = tester.getRect(pill);
        expect(rect.top, 16 + 19 + 4 + 24 + 18 + 8);
        expect(rect.left, 112);
        expect(rect.right, 350 - 16);
        expect(rect.height, 24);
        final box =
            tester.widget<DecoratedBox>(pill).decoration as BoxDecoration;
        expect(box.color, AppColors.surfaceTextField);
        expect(box.borderRadius, BorderRadius.circular(6));
        final note = find.descendant(
          of: pill,
          matching: iconNamed('music_note_13.svg'),
        );
        expectSize(tester, note, 6, 9);
        expect(tester.getRect(note).left, 120);
        expect(
          tester.widget<SvgPicture>(note).colorFilter,
          const ColorFilter.mode(AppColors.accentCyan, BlendMode.srcIn),
        );
        // The note at 120 (8 inside the pill), 6 wide, then 6 of space.
        expect(
          tester.getRect(find.text('Melancholy Hill · Gorillaz')).left,
          120 + 6 + 6,
        );
        final style = styleOf(tester, 'Melancholy Hill · Gorillaz');
        expect(style.fontWeight, FontWeight.w500);
        expect(style.letterSpacing, 0.24);
        expect(style.color, AppColors.textPrimary);
      },
    );

    testWidgets(
      'the host: a face of 16 and Hosted by ..., 12 under the first row',
      (tester) async {
        await tester.pumpWidget(_event());

        final face = tester.getRect(find.byType(AppAvatar));
        expect(face.size, const Size(16, 16));
        expect(face.left, 16);
        final host = tester.getRect(find.text('Hosted by Julian K.'));
        expect(host.left - face.right, 6);
        expect(host.center.dy, closeTo(face.center.dy, 0.01));
        expect(
          styleOf(tester, 'Hosted by Julian K.').color,
          AppColors.textSoft,
        );
        expect(styleOf(tester, 'Hosted by Julian K.').letterSpacing, 0.12);
      },
    );

    testWidgets(
      'Tune In: at the bottom right, the raised color, corners of 8, Semi Bold 12',
      (tester) async {
        await tester.pumpWidget(_event());

        final button = find
            .ancestor(of: find.text('Tune In'), matching: find.byType(Material))
            .first;
        final rect = tester.getRect(button);
        expect(rect.right, 350 - 16);
        expect(rect.bottom, 169 - 16);
        expect(rect.height, 28);
        final material = tester.widget<Material>(button);
        expect(material.color, AppColors.surfaceRaised);
        expect(material.borderRadius, BorderRadius.circular(8));
        expect(tester.getRect(find.text('Tune In')).left - rect.left, 12);
        final style = styleOf(tester, 'Tune In');
        expect(style.fontWeight, FontWeight.w600);
        expect(style.letterSpacing, 0.24);
        expect(style.height, closeTo(16 / 12, 0.001));
        expect(style.color, AppColors.textPrimary);
      },
    );

    testWidgets('a tap on Tune In calls it', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_event(onTuneIn: () => taps++));

      await tester.tap(find.text('Tune In'));

      expect(taps, 1);
    });

    testWidgets('a long host name stops 8 before Tune In', (tester) async {
      await tester.pumpWidget(
        _top(
          HomeEventCard(
            title: 'Room',
            isLive: true,
            timeText: 'Live',
            isPublic: true,
            hostName: 'Maximilian ' * 6,
          ),
        ),
      );

      final host = find.textContaining('Hosted by');
      final button = find
          .ancestor(of: find.text('Tune In'), matching: find.byType(Material))
          .first;
      expect(
        tester.getRect(button).left - tester.getRect(host).right,
        closeTo(8, 0.01),
      );
    });

    testWidgets('long words are cut with … and nothing breaks', (tester) async {
      final long = 'Lo-Fi Loft Sanctuary ' * 5;
      await tester.pumpWidget(
        _event(title: long, subtitle: long, playing: long),
      );

      expect(tester.takeException(), isNull);
      for (final text in tester.widgetList<Text>(find.text(long))) {
        expect(text.maxLines, 1);
        expect(text.overflow, TextOverflow.ellipsis);
      }
      final host = tester.widget<Text>(find.text('Hosted by Julian K.'));
      expect(host.maxLines, 1);
      expect(host.overflow, TextOverflow.ellipsis);
    });

    testWidgets(
      'a screen reader hears the first row in one sentence, and Tune In as a button',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(_event(onTuneIn: () {}));

        expect(
          find.bySemanticsLabel(
            'Lo-Fi Loft Sanctuary, Brooklyn Soundspace, Live, Public, Playing Melancholy Hill · Gorillaz',
          ),
          findsOneWidget,
        );
        // The words inside the button are not a second node.
        expect(find.bySemanticsLabel('Tune In'), findsNothing);
        expect(
          tester.getSemantics(
            find.bySemanticsLabel('Tune in to Lo-Fi Loft Sanctuary'),
          ),
          isSemantics(
            label: 'Tune in to Lo-Fi Loft Sanctuary',
            isButton: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      },
    );

    testWidgets(
      'a room that is not live and invite-only says so to a screen reader',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _event(live: false, public: false, playing: null, subtitle: null),
        );

        expect(
          find.bySemanticsLabel('Lo-Fi Loft Sanctuary, in 15m, Invite-only'),
          findsOneWidget,
        );
        handle.dispose();
      },
    );
  });

  group('the row Based on Your Taste', () {
    List<TastePick> picks({VoidCallback? onTap, VoidCallback? onPlay}) => [
      TastePick(
        title: 'Warm Neo-Soul',
        subtitle: 'Cleo Sol, Joy Oladokun',
        tracksCount: 18,
        onTap: onTap,
        onPlay: onPlay ?? () {},
      ),
      const TastePick(
        title: 'Deep House Haven',
        subtitle: 'Fred again.., Bonobo',
        tracksCount: 1,
      ),
      const TastePick(
        title: 'Tokyo Jazz Fusion',
        subtitle: 'Casiopea',
        tracksCount: 15,
      ),
    ];

    Widget row({VoidCallback? onTap, VoidCallback? onPlay}) => MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 390,
            child: TasteRow(
              picks: picks(onTap: onTap, onPlay: onPlay),
            ),
          ),
        ),
      ),
    );

    Finder card(String title) =>
        find.ancestor(of: find.text(title), matching: find.byType(TasteCard));

    testWidgets(
      'is 390 x 214; the cards are 160 wide, 20 from the edge and 16 apart',
      (tester) async {
        await tester.pumpWidget(row());

        expect(tester.getSize(find.byType(TasteRow)), const Size(390, 214));
        expect(
          tester.getRect(card('Warm Neo-Soul')),
          const Rect.fromLTWH(20, 0, 160, 214),
        );
        expect(tester.getRect(card('Deep House Haven')).left, 196);
        expect(tester.getRect(card('Tokyo Jazz Fusion')).left, 372);
      },
    );

    testWidgets(
      'the picture: 160, corners of 16, floating, the music note when there is none',
      (tester) async {
        await tester.pumpWidget(row());

        final note = find.descendant(
          of: card('Warm Neo-Soul'),
          matching: find.byType(EventCoverPlaceholder),
        );
        expect(tester.getRect(note), const Rect.fromLTWH(20, 0, 160, 160));
        expect(tester.widget<EventCoverPlaceholder>(note).noteHeight, 32);
        final clip = tester.widget<ClipRRect>(
          find.descendant(
            of: card('Warm Neo-Soul'),
            matching: find.byType(ClipRRect),
          ),
        );
        expect(clip.borderRadius, BorderRadius.circular(16));
        expect(
          decorationAround(
            tester,
            find.descendant(
              of: card('Warm Neo-Soul'),
              matching: find.byType(ClipRRect),
            ),
          ).boxShadow,
          AppShadows.floating,
        );
      },
    );

    testWidgets(
      'the fade: the page color from 90% at the bottom to nothing at 62% of the height',
      (tester) async {
        await tester.pumpWidget(row());

        final fade =
            tester
                    .widgetList<DecoratedBox>(
                      find.descendant(
                        of: card('Warm Neo-Soul'),
                        matching: find.byType(DecoratedBox),
                      ),
                    )
                    .map((b) => b.decoration)
                    .whereType<BoxDecoration>()
                    .firstWhere((d) => d.gradient != null)
                    .gradient!
                as LinearGradient;
        expect(fade.begin, Alignment.bottomCenter);
        expect(fade.end, Alignment.topCenter);
        expect(fade.stops, [0, 0.62]);
        expect(
          fade.colors.first,
          AppColors.backgroundPage.withValues(alpha: 0.9),
        );
        expect(fade.colors.last.a, 0);
        // The fade covers the whole picture.
        final fadeBox = find.descendant(
          of: card('Warm Neo-Soul'),
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).gradient != null,
          ),
        );
        expect(tester.getRect(fadeBox), const Rect.fromLTWH(20, 0, 160, 160));
      },
    );

    testWidgets(
      'the pill 18 Tracks at 10 from the bottom left, Semi Bold 10, the page color a little see-through, round',
      (tester) async {
        await tester.pumpWidget(row());

        final pill = find
            .ancestor(
              of: find.text('18 Tracks'),
              matching: find.byType(DecoratedBox),
            )
            .first;
        final rect = tester.getRect(pill);
        expect(rect.left, 30);
        expect(rect.height, 21);
        // In the middle of the line of the play round (32 high, 10 from the bottom).
        expect(rect.center.dy, closeTo(160 - 10 - 16, 0.01));
        final box =
            tester.widget<DecoratedBox>(pill).decoration as BoxDecoration;
        expect(box.color, AppColors.backgroundPage.withValues(alpha: 0.72));
        expect(box.borderRadius, BorderRadius.circular(999));
        expect(styleOf(tester, '18 Tracks').fontWeight, FontWeight.w600);
        expect(tester.getRect(find.text('18 Tracks')).left - rect.left, 8);
        expect(styleOf(tester, '18 Tracks').color, AppColors.textPrimary);
        expect(find.text('1 Track'), findsOneWidget);
      },
    );

    testWidgets(
      'nothing to play: no play round on that card (the pill stays at the left)',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(row());

        expect(
          find.descendant(
            of: card('Deep House Haven'),
            matching: iconNamed('play_outline_7.svg'),
          ),
          findsNothing,
        );
        expect(find.bySemanticsLabel('Play Deep House Haven'), findsNothing);
        expect(
          tester.getRect(find.text('1 Track')).left -
              tester.getRect(card('Deep House Haven')).left,
          10 + 8,
        );
        // The pill is as high on the card as on a card with the play round.
        expect(
          tester.getRect(find.text('1 Track')).top,
          tester.getRect(find.text('18 Tracks')).top,
        );
        expect(
          find.descendant(
            of: card('Warm Neo-Soul'),
            matching: iconNamed('play_outline_7.svg'),
          ),
          findsOneWidget,
        );
        handle.dispose();
      },
    );

    testWidgets(
      'the play round: 32 at 10 from the bottom right, cyan with a ring, a dark play of 7.1 x 9',
      (tester) async {
        await tester.pumpWidget(row());

        final play = find.descendant(
          of: card('Warm Neo-Soul'),
          matching: iconNamed('play_outline_7.svg'),
        );
        final round = find
            .ancestor(of: play, matching: find.byType(SizedBox))
            .first;
        expect(
          tester.getRect(round),
          const Rect.fromLTWH(20 + 160 - 10 - 32, 160 - 10 - 32, 32, 32),
        );
        final box = decorationAround(tester, play);
        expect(box.color, AppColors.actionPrimary);
        expect(box.shape, BoxShape.circle);
        // A ring of the page color, so the round stands out on any cover.
        expect(
          box.border,
          Border.all(
            color: AppColors.backgroundPage.withValues(alpha: 0.4),
            width: 2,
          ),
        );
        expect(box.boxShadow, AppShadows.subtle);
        expectSize(tester, play, 7.0714, 9);
        expect(tester.getCenter(play), tester.getCenter(round));
        expect(
          tester.widget<SvgPicture>(play).colorFilter,
          const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
        );
      },
    );

    testWidgets(
      'the name 8 under the picture (Semi Bold 14, line 20) and the line under it',
      (tester) async {
        await tester.pumpWidget(row());

        final title = tester.getRect(find.text('Warm Neo-Soul'));
        expect(title.top, 168);
        expect(title.left, 20);
        expect(title.height, 20);
        expect(styleOf(tester, 'Warm Neo-Soul').letterSpacing, 0.14);
        final sub = tester.getRect(find.text('Cleo Sol, Joy Oladokun'));
        expect(sub.top, 188);
        expect(sub.height, 18);
        expect(
          styleOf(tester, 'Cleo Sol, Joy Oladokun').color,
          AppColors.textSoft,
        );
        expect(styleOf(tester, 'Cleo Sol, Joy Oladokun').letterSpacing, 0.12);
      },
    );

    testWidgets(
      'under the mouse the picture grows 4% and the name turns teal, softly',
      (tester) async {
        await tester.pumpWidget(row());
        final gesture = await tester.createGesture(
          kind: PointerDeviceKind.mouse,
        );
        await gesture.addPointer(location: const Offset(1, 300));
        addTearDown(gesture.removePointer);
        await tester.pump();

        double scale() => tester
            .widget<AnimatedScale>(
              find.descendant(
                of: card('Warm Neo-Soul'),
                matching: find.byType(AnimatedScale),
              ),
            )
            .scale;
        expect(scale(), 1);
        expect(styleOf(tester, 'Warm Neo-Soul').color, AppColors.textPrimary);

        await gesture.moveTo(tester.getCenter(card('Warm Neo-Soul')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(scale(), 1.04);
        expect(styleOf(tester, 'Warm Neo-Soul').color, AppColors.actionPrimary);
        // The card next to it is not touched.
        expect(
          styleOf(tester, 'Deep House Haven').color,
          AppColors.textPrimary,
        );

        await gesture.moveTo(const Offset(1, 300));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(scale(), 1);
        expect(styleOf(tester, 'Warm Neo-Soul').color, AppColors.textPrimary);
      },
    );

    testWidgets(
      'a tap on the picture and a tap on the play round call their own function',
      (tester) async {
        final taps = <String>[];
        await tester.pumpWidget(
          row(onTap: () => taps.add('card'), onPlay: () => taps.add('play')),
        );

        await tester.tapAt(
          tester.getRect(card('Warm Neo-Soul')).topLeft + const Offset(40, 40),
        );
        await tester.tap(
          find.descendant(
            of: card('Warm Neo-Soul'),
            matching: iconNamed('play_outline_7.svg'),
          ),
        );

        expect(taps, ['card', 'play']);
      },
    );

    testWidgets(
      'a tap on the name, on the line under it and between them opens the card too',
      (tester) async {
        var taps = 0;
        await tester.pumpWidget(row(onTap: () => taps++));
        final top = tester.getRect(card('Warm Neo-Soul')).topLeft;

        await tester.tap(find.text('Warm Neo-Soul'));
        await tester.tap(find.text('Cleo Sol, Joy Oladokun'));
        // The 8 between the picture (160 high) and the name.
        await tester.tapAt(top + const Offset(40, 160 + 4));

        expect(taps, 3);
      },
    );

    testWidgets(
      'a screen reader: the button is the whole card, and its words have no node of their own',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(row(onTap: () {}));

        final node = tester.getSemantics(
          find.bySemanticsLabel(
            'Warm Neo-Soul, Cleo Sol, Joy Oladokun, 18 Tracks',
          ),
        );
        expect(node.rect.size, const Size(160, 214));
        expect(find.bySemanticsLabel('Warm Neo-Soul'), findsNothing);
        expect(find.bySemanticsLabel('Cleo Sol, Joy Oladokun'), findsNothing);
        // Under the card only its play button: no second node to tap, no picture.
        expect(node.childrenCount, 1);
        // The card is a button, not an image (the picture says nothing).
        expect(node, isSemantics(isButton: true, isImage: false));
        final children = <SemanticsNode>[];
        node.visitChildren((child) {
          children.add(child);
          return true;
        });
        expect(children.single.label, 'Play Warm Neo-Soul');
        expect(children.single.childrenCount, 0);
        // A card with nothing to play has nothing under it.
        expect(
          tester
              .getSemantics(
                find.bySemanticsLabel(
                  'Deep House Haven, Fred again.., Bonobo, 1 Track',
                ),
              )
              .childrenCount,
          0,
        );
        handle.dispose();
      },
    );

    testWidgets(
      'a card is a node of its own under a parent with words (it does not take its words)',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _underParent(
            TasteCard(
              pick: TastePick(
                title: 'Warm Neo-Soul',
                subtitle: 'Cleo Sol',
                tracksCount: 18,
                onTap: () {},
              ),
            ),
          ),
        );

        expect(
          find.bySemanticsLabel('Warm Neo-Soul, Cleo Sol, 18 Tracks'),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('The page'), findsOneWidget);
        handle.dispose();
      },
    );

    testWidgets('the row scrolls sideways', (tester) async {
      await tester.pumpWidget(row());
      final before = tester.getRect(card('Tokyo Jazz Fusion')).left;

      await tester.drag(find.byType(TasteRow), const Offset(-200, 0));
      await tester.pumpAndSettle();

      expect(tester.getRect(card('Tokyo Jazz Fusion')).left, lessThan(before));
    });

    testWidgets('a mouse drags the row too (a browser)', (tester) async {
      await tester.pumpWidget(row());
      final before = tester.getRect(card('Tokyo Jazz Fusion')).left;

      await tester.drag(
        find.byType(TasteRow),
        const Offset(-200, 0),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();

      expect(tester.getRect(card('Tokyo Jazz Fusion')).left, lessThan(before));
    });

    testWidgets(
      'the first row of an event is a node of its own, also under a parent with words',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _underParent(
            const HomeEventCard(
              title: 'Room',
              isLive: true,
              timeText: 'Live',
              isPublic: true,
              hostName: 'Julian',
            ),
          ),
        );

        final node = tester.getSemantics(
          find.bySemanticsLabel('Room, Live, Public'),
        );
        expect(node.rect.width, 350 - 32);
        handle.dispose();
      },
    );

    testWidgets('long words are cut with … on one line', (tester) async {
      final long = 'Warm Neo-Soul ' * 5;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TasteRow(
              picks: [TastePick(title: long, subtitle: long, tracksCount: 2)],
            ),
          ),
        ),
      );

      for (final text in tester.widgetList<Text>(find.text(long))) {
        expect(text.maxLines, 1);
        expect(text.overflow, TextOverflow.ellipsis);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'a screen reader: the card is a button with its words, and the play round a button of its own',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(row(onTap: () {}, onPlay: () {}));

        expect(
          tester.getSemantics(
            find.bySemanticsLabel(
              'Warm Neo-Soul, Cleo Sol, Joy Oladokun, 18 Tracks',
            ),
          ),
          isSemantics(
            label: 'Warm Neo-Soul, Cleo Sol, Joy Oladokun, 18 Tracks',
            isButton: true,
            hasTapAction: true,
          ),
        );
        expect(
          tester.getSemantics(find.bySemanticsLabel('Play Warm Neo-Soul')),
          isSemantics(
            label: 'Play Warm Neo-Soul',
            isButton: true,
            hasTapAction: true,
          ),
        );
        expect(find.bySemanticsLabel('18 Tracks'), findsNothing);
        expect(
          _childrenOf(
            tester.getSemantics(find.bySemanticsLabel('Play Warm Neo-Soul')),
          ),
          0,
        );
        handle.dispose();
      },
    );

    testWidgets('a picture that cannot be loaded shows the music note', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TasteRow(
              picks: [
                TastePick(
                  title: 'Broken',
                  subtitle: 'x',
                  tracksCount: 3,
                  cover: NetworkImage('https://example.com/broken.jpg'),
                ),
              ],
            ),
          ),
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      expect(image.fit, BoxFit.cover);
      await tester.pumpAndSettle();
      expect(find.byType(EventCoverPlaceholder), findsOneWidget);
      expect(
        tester
            .widget<EventCoverPlaceholder>(find.byType(EventCoverPlaceholder))
            .noteHeight,
        32,
      );
    });
  });
}
