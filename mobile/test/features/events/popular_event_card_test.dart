import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/features/events/popular_event_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The cards of *Popular Tonight* (mini phase 4.5). The numbers come from the Figma
// frame "Music Room — Events Discovery" (`1:502`), cards `1:647` and `1:684`: 350
// wide, 16 inside, a photo of 64, a pill, the name, the host, and a line of 34 with
// 8 inside. The cards of Figma have one more row (RSVP, faces, *Request Invite*) that
// the API cannot fill, so ours are 146 high.

const _image = AssetImage('assets/images/event_popular_1.jpg');

PopularEventCard _public({String? startsIn = 'Starts in 40m'}) {
  return PopularEventCard(
    image: _image,
    isPublic: true,
    startsIn: startsIn,
    title: 'Warehouse Dub & Deep House',
    hostName: 'Devon Vance',
    info: const PopularEventInfo.upNext('Bicep — Glue'),
  );
}

const _inviteOnly = PopularEventCard(
  image: _image,
  isPublic: false,
  title: 'Golden Hour Vinyl Club',
  hostName: 'Elena Rostova',
  info: PopularEventInfo.theme("'70s Japanese City Pop"),
);

/// The pill around the word [word].
Finder _pill(String word) {
  return find.ancestor(
    of: find.text(word),
    matching: find.byType(DecoratedBox),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the card', () {
    testWidgets('is 350 x 146 (the row of RSVP is left out)', (tester) async {
      await tester.pumpWidget(cardPage(_public()));

      expect(
        tester.getRect(find.byType(PopularEventCard)),
        const Rect.fromLTWH(0, 0, 350, 146),
      );
    });

    testWidgets('the second card has the same height', (tester) async {
      await tester.pumpWidget(cardPage(_inviteOnly));

      expect(tester.getSize(find.byType(PopularEventCard)).height, 146);
    });

    testWidgets('has the chip color, corners of 16 and a very light shadow', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_public()));

      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(PopularEventCard),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceChip);
      expect(decoration.borderRadius, BorderRadius.circular(16));
      expect(decoration.boxShadow, AppShadows.subtle);
    });

    testWidgets('the photo is 64 x 64 at (16, 16), corners of 12', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_public()));

      final photo = find.byWidgetPredicate(
        (widget) => widget is Image && widget.image == _image,
      );
      expect(tester.getRect(photo), const Rect.fromLTWH(16, 16, 64, 64));
      expect(tester.widget<Image>(photo).fit, BoxFit.cover);
      final clip = tester.widget<ClipRRect>(
        find.ancestor(of: photo, matching: find.byType(ClipRRect)).first,
      );
      expect(clip.borderRadius, BorderRadius.circular(12));
    });
  });

  group('the pill', () {
    testWidgets('Public: dark green with a light green word, 18 high at (88, '
        '16), 8 on the sides', (tester) async {
      await tester.pumpWidget(cardPage(_public()));

      final pill = _pill('Public').first;
      final rect = tester.getRect(pill);
      expect(rect.left, 88);
      expect(rect.top, 16);
      expect(rect.height, 18);
      final decoration =
          tester.widget<DecoratedBox>(pill).decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceSuccessDeep);
      expect(decoration.borderRadius, BorderRadius.circular(999));
      final word = tester.getRect(find.text('Public'));
      expect(word.left - rect.left, 8);
      expect(rect.right - word.right, 8);
      expect(word.top - rect.top, 2);
      expect(styleOf(tester, 'Public').color, AppColors.textSuccessSoft);
    });

    testWidgets('the word is Inter Medium 11 with a line of 14', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_public()));

      final style = styleOf(tester, 'Public');
      expect(style.fontFamily, AppText.bodyFont);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.fontSize, 11);
      expect(style.height! * style.fontSize!, closeTo(14, 0.001));
    });

    testWidgets('Invite-only: gray with a cyan word and a lock of 8 x 10.5, 2 '
        'before the word', (tester) async {
      await tester.pumpWidget(cardPage(_inviteOnly));

      final pill = _pill('Invite-only').first;
      final rect = tester.getRect(pill);
      expect(rect.left, 88);
      expect(rect.top, 16);
      expect(rect.height, 18);
      final decoration =
          tester.widget<DecoratedBox>(pill).decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceRaised);
      expect(decoration.borderRadius, BorderRadius.circular(999));
      final lock = iconNamed('lock_small.svg');
      expect(tester.getRect(lock).left - rect.left, 8);
      expectSize(tester, lock, 8, 10.5);
      expect(
        tester.getRect(find.text('Invite-only')).left -
            tester.getRect(lock).right,
        closeTo(2, 0.01),
      );
      expect(styleOf(tester, 'Invite-only').color, AppColors.textWarning);
      expect(
        iconColor(tester, 'lock_small.svg'),
        const ColorFilter.mode(AppColors.textWarning, BlendMode.srcIn),
      );
    });

    testWidgets('a public card has no lock; an invite-only card has no word '
        '"Public"', (tester) async {
      await tester.pumpWidget(cardPage(_public()));
      expect(iconNamed('lock_small.svg'), findsNothing);
      expect(find.text('Invite-only'), findsNothing);

      await tester.pumpWidget(cardPage(_inviteOnly));
      expect(find.text('Public'), findsNothing);
    });
  });

  group('the texts', () {
    testWidgets('"Starts in 40m" is 6 after the pill, at y 16, 18 high: Inter '
        '12, soft, tracking 0.12', (tester) async {
      await tester.pumpWidget(cardPage(_public()));

      final pill = tester.getRect(_pill('Public').first);
      final rect = tester.getRect(find.text('Starts in 40m'));
      expect(rect.left - pill.right, 6);
      expect(rect.top, 16);
      expect(rect.height, 18);
      final style = styleOf(tester, 'Starts in 40m');
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w400);
      expect(style.color, AppColors.textSoft);
      expect(style.letterSpacing, 0.12);
    });

    testWidgets('with no start time there is only the pill', (tester) async {
      await tester.pumpWidget(cardPage(_public(startsIn: null)));

      expect(find.textContaining('Starts'), findsNothing);
      expect(tester.getRect(find.text('Public')).top, 18);
    });

    testWidgets('the name is 4 under the pill, at (88, 38), 20 high: Inter '
        'SemiBold 14, tracking 0.14', (tester) async {
      await tester.pumpWidget(cardPage(_public()));

      final rect = tester.getRect(find.text('Warehouse Dub & Deep House'));
      expect(rect.left, 88);
      expect(rect.top, 38);
      expect(rect.height, 20);
      final style = styleOf(tester, 'Warehouse Dub & Deep House');
      expect(style.fontWeight, FontWeight.w600);
      expect(style.fontSize, 14);
      expect(style.height, closeTo(20 / 14, 0.001));
      expect(style.letterSpacing, 0.14);
      expect(style.color, AppColors.textPrimary);
    });

    testWidgets('the host is under the name, at (88, 58), 18 high, soft; there '
        'is no RSVP count', (tester) async {
      await tester.pumpWidget(cardPage(_public()));

      final rect = tester.getRect(find.text('Devon Vance'));
      expect(rect.left, 88);
      expect(rect.top, 58);
      expect(rect.height, 18);
      expect(styleOf(tester, 'Devon Vance').color, AppColors.textSoft);
      expect(find.textContaining("RSVP'd"), findsNothing);
    });

    testWidgets('a long name stays on one line', (tester) async {
      await tester.pumpWidget(
        cardPage(
          const PopularEventCard(
            image: _image,
            isPublic: true,
            startsIn: 'Starts in 40m',
            title: 'A very long name of an evening with a lot of friends and music',
            hostName: 'A host with a very very long name, really, it is true',
            info: PopularEventInfo.upNext(
              'A long track name — an artist with a long name',
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(PopularEventCard)).height, 146);
    });
  });

  group('the line at the bottom', () {
    testWidgets('is the card color, corners of 12, 34 high at (16, 96), 8 '
        'inside', (tester) async {
      await tester.pumpWidget(cardPage(_public()));

      final line = find
          .ancestor(
            of: find.byWidgetPredicate(
              (widget) =>
                  widget is RichText &&
                  widget.text.toPlainText() == 'Up next: Bicep — Glue',
            ),
            matching: find.byType(DecoratedBox),
          )
          .first;
      expect(tester.getRect(line), const Rect.fromLTWH(16, 96, 318, 34));
      final decoration =
          tester.widget<DecoratedBox>(line).decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(12));
    });

    testWidgets('Up next: a muted icon of 12.7 x 9.3 at x 24, 8 before the '
        'text; the word is soft, the track is Medium and white', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_public()));

      final icon = iconNamed('queue_13.svg');
      expect(tester.getRect(icon).left, 24);
      expectSize(tester, icon, 12.6667, 9.3333);
      expect(
        iconColor(tester, 'queue_13.svg'),
        const ColorFilter.mode(AppColors.textMuted, BlendMode.srcIn),
      );
      final text = find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText() == 'Up next: Bicep — Glue',
      );
      final rect = tester.getRect(text);
      expect(rect.left - tester.getRect(icon).right, closeTo(8, 0.01));
      expect(rect.top, 104);
      expect(rect.height, 18);
      // The Text widget wraps the span of the card in one of its own.
      final outer = tester.widget<RichText>(text).text as TextSpan;
      final span = outer.children!.single as TextSpan;
      expect(span.style!.color, AppColors.textSoft);
      expect(span.style!.fontSize, 12);
      expect(span.style!.letterSpacing, 0.12);
      final parts = span.children!.cast<TextSpan>();
      expect(parts[0].text, 'Up next: ');
      expect(parts[1].text, 'Bicep — Glue');
      expect(parts[1].style!.fontWeight, FontWeight.w500);
      expect(parts[1].style!.color, AppColors.textPrimary);
    });

    testWidgets(
      'Theme: a cyan ring icon of 13.3, then "Theme: " and the theme',
      (tester) async {
        await tester.pumpWidget(cardPage(_inviteOnly));

        final icon = iconNamed('theme_13.svg');
        expect(tester.getRect(icon).left, 24);
        expectSize(tester, icon, 13.3333, 13.3333);
        expect(
          iconColor(tester, 'theme_13.svg'),
          const ColorFilter.mode(AppColors.textWarning, BlendMode.srcIn),
        );
        final text = find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              widget.text.toPlainText() == "Theme: '70s Japanese City Pop",
        );
        expect(text, findsOneWidget);
        expect(
          tester.getRect(text).left - tester.getRect(icon).right,
          closeTo(8, 0.01),
        );
      },
    );

    testWidgets('there is no RSVP, no faces, no countdown, no seal and no '
        'Request Invite', (tester) async {
      await tester.pumpWidget(cardPage(_public()));
      expect(find.text('RSVP'), findsNothing);
      expect(find.text('04:29'), findsNothing);
      expect(find.text('+56'), findsNothing);

      await tester.pumpWidget(cardPage(_inviteOnly));
      expect(find.text('Request Invite'), findsNothing);
      expect(find.text('Curated queue'), findsNothing);
      expect(find.text('Verified Members'), findsNothing);
    });
  });

  group('PopularEventInfo', () {
    test('upNext and theme have their words and icons', () {
      const next = PopularEventInfo.upNext('A — B');
      expect(next.label, 'Up next: ');
      expect(next.value, 'A — B');
      expect(next.iconAsset, 'assets/icons/queue_13.svg');
      const theme = PopularEventInfo.theme('Jazz');
      expect(theme.label, 'Theme: ');
      expect(theme.value, 'Jazz');
      expect(theme.iconAsset, 'assets/icons/theme_13.svg');
    });
  });

  testWidgets('the texts stay on one line each, with three dots', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_public()));

    for (final text in [
      'Starts in 40m',
      'Warehouse Dub & Deep House',
      'Devon Vance',
    ]) {
      final widget = tester.widget<Text>(find.text(text));
      expect(widget.maxLines, 1, reason: text);
      expect(widget.overflow, TextOverflow.ellipsis, reason: text);
    }
    final info = tester.widget<RichText>(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText() == 'Up next: Bicep — Glue',
      ),
    );
    expect(info.maxLines, 1);
    expect(info.overflow, TextOverflow.ellipsis);
  });

  testWidgets('the value of the bottom line is Inter Medium 12 — 18 with a '
      'tracking of 0.12', (tester) async {
    await tester.pumpWidget(cardPage(_public()));

    final outer =
        tester
                .widget<RichText>(
                  find.byWidgetPredicate(
                    (widget) =>
                        widget is RichText &&
                        widget.text.toPlainText() == 'Up next: Bicep — Glue',
                  ),
                )
                .text
            as TextSpan;
    final value =
        (outer.children!.single as TextSpan).children!.last as TextSpan;
    expect(value.style!.fontSize, 12);
    expect(value.style!.fontWeight, FontWeight.w500);
    expect(value.style!.height, closeTo(18 / 12, 0.001));
    expect(value.style!.letterSpacing, 0.12);
  });

  group('with no photo', () {
    testWidgets('the photo is a dark tile of 64 with a muted note, corners of '
        '12', (tester) async {
      await tester.pumpWidget(
        cardPage(
          PopularEventCard(
            isPublic: true,
            title: 'Title',
            hostName: 'Host',
            info: PopularEventInfo.queue(3),
          ),
        ),
      );

      final tile = find.byType(EventCoverPlaceholder);
      expect(tester.getRect(tile), const Rect.fromLTWH(16, 16, 64, 64));
      expect(find.byType(Image), findsNothing);
      final clip = tester.widget<ClipRRect>(
        find.ancestor(of: tile, matching: find.byType(ClipRRect)).first,
      );
      expect(clip.borderRadius, BorderRadius.circular(12));
      final note = iconNamed('music_note_13.svg');
      expect(tester.getCenter(note), tester.getCenter(tile));
      expectSize(tester, note, 14, 21);
    });
  });

  group('PopularEventInfo.queue', () {
    test('says the length of the queue', () {
      final none = PopularEventInfo.queue(0);
      final one = PopularEventInfo.queue(1);
      final many = PopularEventInfo.queue(12);

      expect(none.value, 'empty');
      expect(one.value, '1 track');
      expect(many.value, '12 tracks');
      expect(many.label, 'Queue: ');
      expect(many.iconAsset, 'assets/icons/queue_13.svg');
      expect(many.iconColor, AppColors.textMuted);
    });

    testWidgets('the card draws "Queue: 3 tracks" with the list icon', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(
          PopularEventCard(
            image: _image,
            isPublic: true,
            title: 'Title',
            hostName: 'Host',
            info: PopularEventInfo.queue(3),
          ),
        ),
      );

      expect(find.text('Queue: 3 tracks', findRichText: true), findsOneWidget);
      expect(iconNamed('queue_13.svg'), findsOneWidget);
    });
  });
}
