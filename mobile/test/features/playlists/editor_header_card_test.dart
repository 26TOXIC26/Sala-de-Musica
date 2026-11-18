import 'dart:convert';
import 'dart:ui' show ImageFilter;

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/features/playlists/editor_header_card.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/premium_ring.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The card at the top of the editor (mini phase 5.8): Figma `1:5`, 350 x 128. Every place
// below is the one of Figma, inside the card (16 of padding: the cover is at (16, 16), the
// right part starts at x 128 and is 96 high, so the faces are at y 90).

final _pixel = MemoryImage(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
    '60e6kgAAAABJRU5ErkJggg==',
  ),
);

Widget _card({
  String title = 'Late Night Synthesis',
  bool isPublic = true,
  String curator = 'Maya',
  String tracks = '28 tracks',
  String? duration = '1 hr 54 min',
  ImageProvider? cover,
  List<String> initials = const ['M', 'S', 'J', 'D'],
  List<ImageProvider?> pictures = const [],
  List<bool> premiums = const [],
  int more = 2,
  String members = '5 Members',
  VoidCallback? onSettings,
  VoidCallback? onMembers,
  bool showSettings = true,
}) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: EditorHeaderCard(
        title: title,
        isPublic: isPublic,
        curatorName: curator,
        tracksText: tracks,
        durationText: duration,
        cover: cover ?? _pixel,
        initials: initials,
        pictures: pictures,
        premiums: premiums,
        moreCount: more,
        membersText: members,
        onSettings: onSettings,
        onMembers: onMembers,
        showSettings: showSettings,
      ),
    ),
  );
}

/// The round face (24 x 24) that has the text [letter].
Finder _face(String letter) {
  return find
      .ancestor(of: find.text(letter), matching: find.byType(SizedBox))
      .first;
}

BoxDecoration _faceDecoration(WidgetTester tester, String letter) {
  return tester
          .widget<DecoratedBox>(
            find
                .ancestor(
                  of: find.text(letter),
                  matching: find.byType(DecoratedBox),
                )
                .first,
          )
          .decoration
      as BoxDecoration;
}

void main() {
  setUpAll(loadAppFonts);

  group('the card', () {
    testWidgets('is 350 x 128', (tester) async {
      await tester.pumpWidget(_card());

      expect(
        tester.getRect(find.byType(EditorHeaderCard)),
        const Rect.fromLTWH(0, 0, 350, 128),
      );
    });

    testWidgets('has the card color, corners of 12 and the shadow of the mini '
        'player', (tester) async {
      await tester.pumpWidget(_card());

      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(EditorHeaderCard),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.boxShadow, AppShadows.miniPlayer);
    });

    testWidgets(
      'a soft cyan glow of 176 is in the top right corner, 40 outside '
      'the card, blurred; the card clips it',
      (tester) async {
        await tester.pumpWidget(_card());

        final filtered = find.descendant(
          of: find.byType(EditorHeaderCard),
          matching: find.byType(ImageFiltered),
        );
        expect(
          tester.getRect(filtered),
          const Rect.fromLTWH(214, -40, 176, 176),
        );
        final glow = tester.widget<DecoratedBox>(
          find.descendant(of: filtered, matching: find.byType(DecoratedBox)),
        );
        expect(
          (glow.decoration as BoxDecoration).color,
          AppColors.surfaceTealTint,
        );
        expect((glow.decoration as BoxDecoration).shape, BoxShape.circle);
        expect(
          tester.widget<ImageFiltered>(filtered).imageFilter,
          ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        );
        expect(
          find.descendant(
            of: find.byType(EditorHeaderCard),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is ClipRRect &&
                  widget.borderRadius == BorderRadius.circular(12),
            ),
          ),
          findsOneWidget,
        );
      },
    );
  });

  group('the cover', () {
    testWidgets(
      'is 96 x 96 at (16, 16), corners of 8, the raised color and the '
      'floating shadow',
      (tester) async {
        await tester.pumpWidget(_card());

        final cover = find.byType(Image);
        expect(tester.getRect(cover), const Rect.fromLTWH(16, 16, 96, 96));
        expect(tester.widget<Image>(cover).fit, BoxFit.cover);
        final box = tester.widget<DecoratedBox>(
          find.ancestor(of: cover, matching: find.byType(DecoratedBox)).first,
        );
        final decoration = box.decoration as BoxDecoration;
        expect(decoration.color, AppColors.surfaceRaised);
        expect(decoration.borderRadius, BorderRadius.circular(8));
        expect(decoration.boxShadow, AppShadows.floating);
      },
    );

    testWidgets('a dark fade covers the lower half of the cover', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      final fade = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(EditorHeaderCard),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .map((decoration) => decoration.gradient)
          .whereType<LinearGradient>()
          .single;
      expect(fade.begin, Alignment.bottomCenter);
      expect(fade.end, Alignment.topCenter);
      expect(fade.stops, [0, 0.5, 1]);
      expect(fade.colors, [
        AppColors.backgroundPage.withValues(alpha: 0.8),
        AppColors.backgroundPage.withValues(alpha: 0),
        AppColors.backgroundPage.withValues(alpha: 0),
      ]);
    });

    testWidgets(
      'Public: a green pill of 20 high in the bottom left corner, 6 from '
      'the edges',
      (tester) async {
        await tester.pumpWidget(_card());

        final pill = find.ancestor(
          of: find.text('Public'),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                (widget.decoration as BoxDecoration).color ==
                    AppColors.backgroundPage,
          ),
        );
        final rect = tester.getRect(pill);
        expect(rect.left, 16 + 6);
        expect(rect.bottom, 16 + 96 - 6);
        expect(rect.height, 20);
        expect(rect.width, closeTo(57, 2));
        final style = styleOf(tester, 'Public');
        expect(style.color, AppColors.statusSuccess);
        expect(style.fontSize, 12);
        expect(style.fontWeight, FontWeight.w500);
        expect(style.height, closeTo(16 / 12, 0.0001));
        expect(style.letterSpacing, 0.24);
        // The dot: 6 x 6, 6 inside the pill, 2 before the word.
        final dot = tester.getRect(
          find.descendant(of: pill, matching: find.byType(SizedBox)).first,
        );
        expect(dot.size, const Size(6, 6));
        expect(dot.left, rect.left + 6);
        expect(tester.getRect(find.text('Public')).left - dot.right, 2);
      },
    );

    testWidgets('private: the pill says Private in the soft color', (
      tester,
    ) async {
      await tester.pumpWidget(_card(isPublic: false));

      expect(find.text('Public'), findsNothing);
      expect(styleOf(tester, 'Private').color, AppColors.textSoft);
    });

    testWidgets('no cover: the music note', (tester) async {
      await tester.pumpWidget(
        cardPage(
          const Align(
            alignment: Alignment.topLeft,
            child: EditorHeaderCard(
              title: 'T',
              isPublic: true,
              curatorName: 'C',
              tracksText: '1 track',
              membersText: '1 Member',
            ),
          ),
        ),
      );

      expect(find.byType(Image), findsNothing);
      expect(
        tester.getRect(find.byType(EventCoverPlaceholder)),
        const Rect.fromLTWH(16, 16, 96, 96),
      );
      expectSize(tester, iconNamed('music_note_13.svg'), 24, 36);
    });
  });

  group('the title and the buttons', () {
    testWidgets('the title: 16 after the cover, 30 high, 1 under the top; Plus '
        'Jakarta Sans 22', (tester) async {
      await tester.pumpWidget(_card());

      final title = tester.getRect(find.text('Late Night Synthesis'));
      expect(title.left, 128);
      expect(title.top, 17);
      expect(title.height, 30);
      final style = styleOf(tester, 'Late Night Synthesis');
      expect(style.fontFamily, AppText.title22.fontFamily);
      expect(style.fontSize, 22);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.height, closeTo(30 / 22, 0.0001));
      expect(style.letterSpacing, -0.55);
    });

    testWidgets('Settings: round, 32, at the right end of the title row', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      final settings = tester.getRect(iconNamed('sliders_14.svg'));
      expect(settings.center.dx, closeTo(302 + 16, 0.01));
      expect(settings.center.dy, closeTo(32, 0.01));
      expectSize(tester, iconNamed('sliders_14.svg'), 13.5, 13.5);
      expect(
        iconColor(tester, 'sliders_14.svg'),
        const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
      );
      final buttons = tester.widgetList<Material>(
        find.descendant(
          of: find.byType(EditorHeaderCard),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Material &&
                widget.color == AppColors.surfaceChip &&
                widget.shape == const CircleBorder(),
          ),
        ),
      );
      expect(
        buttons,
        hasLength(1),
      ); // settings (the members button is a pill, not a circle)
    });

    testWidgets('a long title is cut with … and keeps away from the buttons', (
      tester,
    ) async {
      await tester.pumpWidget(_card(title: 'A very long title ' * 10));

      expect(tester.takeException(), isNull);
      final title = find.text('A very long title ' * 10);
      expect(tester.widget<Text>(title).overflow, TextOverflow.ellipsis);
      expect(tester.getSize(title).height, 30);
      // The title stops 11.52 before the round button (at x 302 of the card).
      expect(tester.getRect(title).right, closeTo(302 - 11.52, 0.01));
      expect(tester.getSize(find.byType(EditorHeaderCard)).height, 128);
    });
  });

  group('the button Playlist settings (mini phase 5.14)', () {
    testWidgets('a card made with no options has the gear', (tester) async {
      await tester.pumpWidget(
        cardPage(
          Align(
            alignment: Alignment.topLeft,
            child: EditorHeaderCard(
              title: 'x',
              isPublic: true,
              curatorName: 'Maya',
              tracksText: '1 track',
              cover: _pixel,
              initials: const ['M'],
              moreCount: 0,
              membersText: '1 Member',
            ),
          ),
        ),
      );

      expect(iconNamed('sliders_14.svg'), findsOneWidget);
    });

    testWidgets(
      'the gear: an icon of 13.5 in a round button of 32, at the right end',
      (tester) async {
        await tester.pumpWidget(_card());

        expectSize(tester, iconNamed('sliders_14.svg'), 13.5, 13.5);
        expect(
          tester.getRect(iconNamed('sliders_14.svg')).center.dx,
          closeTo(334 - 16, 0.6),
        );
      },
    );

    testWidgets('showSettings off: the gear is not drawn, and the card is 128 '
        'high', (tester) async {
      await tester.pumpWidget(_card(showSettings: false));

      expect(iconNamed('sliders_14.svg'), findsNothing);
      expect(
        tester.getRect(find.byType(EditorHeaderCard)),
        const Rect.fromLTWH(0, 0, 350, 128),
      );
    });

    testWidgets('showSettings off: the title has more room', (tester) async {
      final long = 'Late Night Synthesis for the long long evening';
      await tester.pumpWidget(_card(title: long));
      final withGear = tester.getRect(find.text(long)).width;

      await tester.pumpWidget(_card(title: long, showSettings: false));

      expect(tester.getRect(find.text(long)).width, withGear + 32);
    });

    testWidgets(
      'a tap on the gear calls onSettings; with none it does nothing',
      (tester) async {
        var taps = 0;
        await tester.pumpWidget(_card(onSettings: () => taps++));
        await tester.tap(iconNamed('sliders_14.svg'));
        expect(taps, 1);

        await tester.pumpWidget(_card());
        await tester.tap(iconNamed('sliders_14.svg'));
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('the line under the title', () {
    Finder curated() => find.textContaining('Curated by', findRichText: true);

    testWidgets('is 2 under the buttons, 12 / 18, up to 2 lines', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      final rect = tester.getRect(curated());
      expect(rect.left, 128);
      expect(rect.top, 50);
      // "Curated by Maya · 28 tracks · 1 hr 54 min" breaks in 2 lines in 206.
      expect(rect.height, 36);
      expect(rect.width, lessThanOrEqualTo(206));
    });

    testWidgets('the words: the name is Inter Medium in the main color, the '
        'rest soft', (tester) async {
      await tester.pumpWidget(_card());

      final text = tester.widget<RichText>(curated());
      final root = (text.text as TextSpan).children!.single as TextSpan;
      final spans = root.children!.cast<TextSpan>();
      expect(spans.map((span) => span.text).toList(), [
        'Curated by ',
        'Maya',
        ' · 28 tracks · 1 hr 54 min',
      ]);
      expect(root.style!.color, AppColors.textSoft);
      expect(root.style!.fontSize, 12);
      expect(root.style!.letterSpacing, 0.12);
      expect(spans[1].style!.color, AppColors.textPrimary);
      expect(spans[1].style!.fontWeight, FontWeight.w500);
      expect(spans[1].style!.letterSpacing, 0.12);
    });

    testWidgets('no length: only the count', (tester) async {
      await tester.pumpWidget(_card(duration: null));

      final text = tester.widget<RichText>(curated());
      final root = (text.text as TextSpan).children!.single as TextSpan;
      expect((root.children!.last as TextSpan).text, ' · 28 tracks');
    });

    testWidgets('very long words are cut after 2 lines', (tester) async {
      await tester.pumpWidget(_card(curator: 'Name ' * 40));

      expect(tester.takeException(), isNull);
      expect(tester.widget<RichText>(curated()).maxLines, 2);
      expect(
        tester.widget<RichText>(curated()).overflow,
        TextOverflow.ellipsis,
      );
      expect(tester.getSize(curated()).height, 36);
      expect(tester.getSize(find.byType(EditorHeaderCard)).height, 128);
    });

    testWidgets(
      'a short line of one row starts at the left, not in the middle',
      (tester) async {
        await tester.pumpWidget(
          _card(curator: 'M', tracks: '1 track', duration: null),
        );

        final rect = tester.getRect(curated());
        expect(rect.left, 128);
        expect(rect.height, 18);
      },
    );
  });

  group('the pill and the stack in detail', () {
    testWidgets('the dot of the pill is round', (tester) async {
      await tester.pumpWidget(_card());

      final dot = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.ancestor(
                of: find.text('Public'),
                matching: find.byType(Row),
              ),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((dot.decoration as BoxDecoration).shape, BoxShape.circle);
    });

    testWidgets(
      'nothing clips the faces: the row goes 2 under the 96 of the right '
      'part',
      (tester) async {
        await tester.pumpWidget(_card());

        final stack = find.byWidgetPredicate(
          (widget) => widget is Stack && widget.clipBehavior == Clip.none,
        );
        expect(stack, findsOneWidget);
        // It is the right part: 206 wide and 96 high, like the cover.
        expect(tester.getRect(stack), const Rect.fromLTWH(128, 16, 206, 96));
      },
    );

    testWidgets('a card made with no number of more people has no +N bubble', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(
          const Align(
            alignment: Alignment.topLeft,
            child: EditorHeaderCard(
              title: 'T',
              isPublic: true,
              curatorName: 'C',
              tracksText: '1 track',
              initials: ['M'],
              membersText: '1 Member',
            ),
          ),
        ),
      );

      expect(find.text('M'), findsOneWidget);
      expect(find.textContaining('+'), findsNothing);
    });
  });

  group('a collaborator with a picture (2026-11-18)', () {
    testWidgets(
      'shows the picture in place of the letter, 24 wide, in the same place',
      (tester) async {
        await tester.pumpWidget(
          _card(
            initials: const ['M', 'S', 'J'],
            pictures: [_pixel, null, _pixel],
            more: 0,
          ),
        );

        final pictures = find.byType(AppAvatar);
        expect(pictures, findsNWidgets(2));
        // M and J have a picture: their letters are gone; S keeps its letter.
        expect(find.text('M'), findsNothing);
        expect(find.text('J'), findsNothing);
        expect(find.text('S'), findsOneWidget);
        // The places of Figma: 128, 144 (the letter S) and 160, 16 apart, at y 90.
        final first = tester.getRect(pictures.first);
        final last = tester.getRect(pictures.last);
        expect(first, const Rect.fromLTWH(128, 90, 24, 24));
        expect(last, const Rect.fromLTWH(160, 90, 24, 24));
        expect(tester.getRect(_face('S')).left, 144);
      },
    );

    testWidgets('a Premium collaborator has the ring of the primary color', (
      tester,
    ) async {
      await tester.pumpWidget(
        _card(
          initials: const ['M', 'S'],
          pictures: [_pixel, _pixel],
          premiums: const [true, false],
          more: 0,
        ),
      );

      final avatars = tester.widgetList<AppAvatar>(find.byType(AppAvatar));
      expect([for (final avatar in avatars) avatar.premium], [true, false]);
      expect(find.byType(PremiumRing), findsOneWidget);
    });

    testWidgets('a list of pictures that is shorter leaves the other letters', (
      tester,
    ) async {
      await tester.pumpWidget(
        _card(initials: const ['M', 'S', 'J'], pictures: [_pixel], more: 0),
      );

      expect(find.byType(AppAvatar), findsOneWidget);
      expect(find.text('S'), findsOneWidget);
      expect(find.text('J'), findsOneWidget);
    });
  });

  group('the faces', () {
    testWidgets(
      'four faces and +2: 24 each, 16 apart (they overlap by 8), at y '
      '90',
      (tester) async {
        await tester.pumpWidget(_card());

        final lefts = [
          for (final letter in ['M', 'S', 'J', 'D', '+2'])
            tester.getRect(_face(letter)).left,
        ];
        expect(lefts, [128, 144, 160, 176, 192]);
        for (final letter in ['M', 'S', 'J', 'D', '+2']) {
          final rect = tester.getRect(_face(letter));
          expect(rect.size, const Size(24, 24), reason: letter);
          expect(rect.top, 90, reason: letter);
        }
      },
    );

    testWidgets(
      'the colors: cyan, green, light blue, raised, and the page color '
      'for +2',
      (tester) async {
        await tester.pumpWidget(_card());

        expect(_faceDecoration(tester, 'M').color, AppColors.actionPrimary);
        expect(_faceDecoration(tester, 'S').color, AppColors.statusSuccess);
        expect(_faceDecoration(tester, 'J').color, AppColors.statusWarning);
        expect(_faceDecoration(tester, 'D').color, AppColors.surfaceRaised);
        expect(_faceDecoration(tester, '+2').color, AppColors.backgroundPage);
        expect(styleOf(tester, 'M').color, AppColors.textOnPrimary);
        expect(styleOf(tester, 'S').color, AppColors.textOnSuccess);
        expect(styleOf(tester, 'J').color, AppColors.textOnPrimary);
        expect(styleOf(tester, 'D').color, AppColors.textPrimary);
        expect(styleOf(tester, '+2').color, AppColors.textSoft);
      },
    );

    testWidgets(
      'the letters: 10, a line of 15, bold; every face is round with the '
      'ring',
      (tester) async {
        await tester.pumpWidget(_card());

        final style = styleOf(tester, 'M');
        expect(style.fontSize, 10);
        expect(style.fontWeight, FontWeight.w700);
        expect(style.height, closeTo(1.5, 0.0001));
        expect(_faceDecoration(tester, 'M').shape, BoxShape.circle);
        expect(
          _faceDecoration(tester, 'M').boxShadow,
          AppShadows.collaboratorFace,
        );
        expect(
          _faceDecoration(tester, '+2').boxShadow,
          AppShadows.collaboratorMore,
        );
      },
    );

    testWidgets('the stack is as wide as its bubbles: 24 + 16 each more', (
      tester,
    ) async {
      await tester.pumpWidget(_card(initials: const ['M', 'S'], more: 0));

      expect(find.text('+0'), findsNothing);
      expect(find.text('M'), findsOneWidget);
      expect(tester.getRect(_face('S')).right, 128 + 16 + 24);
    });

    testWidgets('more than 4 faces: the colors start again', (tester) async {
      await tester.pumpWidget(
        _card(initials: const ['A', 'B', 'C', 'D', 'E'], more: 0),
      );

      expect(_faceDecoration(tester, 'E').color, AppColors.actionPrimary);
    });

    testWidgets('nobody: no faces, and the card is still 128 high', (
      tester,
    ) async {
      await tester.pumpWidget(_card(initials: const [], more: 0));

      expect(find.text('M'), findsNothing);
      expect(tester.getSize(find.byType(EditorHeaderCard)).height, 128);
    });
  });

  group('the width of the stack of faces', () {
    // The box of the stack: 24 high and wider than one face.
    Finder stack() => find.byWidgetPredicate(
      (widget) =>
          widget is SizedBox && widget.height == 24 && (widget.width ?? 0) > 24,
    );

    Widget sized(double width, List<String> initials, int more) {
      return MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: EditorHeaderCard(
                title: 'T',
                isPublic: true,
                curatorName: 'C',
                tracksText: '1 track',
                initials: initials,
                moreCount: more,
                membersText: '5 Members',
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('4 faces and +2: 5 bubbles, 24 + 4 x 16 = 88 wide', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      expect(tester.getSize(stack()).width, 88);
      // The last bubble is not cut: it is inside the box.
      expect(tester.getRect(_face('+2')).right, tester.getRect(stack()).right);
    });

    testWidgets('3 faces and +3: 72 wide', (tester) async {
      await tester.pumpWidget(sized(330.6, const ['M', 'S', 'J', 'D'], 2));

      expect(tester.getSize(stack()).width, 72);
      expect(tester.getRect(_face('+3')).right, tester.getRect(stack()).right);
    });

    testWidgets('2 faces and no more: 40 wide', (tester) async {
      await tester.pumpWidget(sized(350, const ['M', 'S'], 0));

      expect(tester.getSize(stack()).width, 40);
    });

    testWidgets('only +5: one bubble, 24 wide', (tester) async {
      await tester.pumpWidget(sized(350, const [], 5));

      // One bubble only: the box is as wide as the bubble itself (24).
      expect(stack(), findsNothing);
      expect(tester.getSize(_face('+5')), const Size(24, 24));
    });
  });

  group('faces on a narrow phone', () {
    Widget narrow(
      double width, {
      List<String> initials = const ['M', 'S', 'J', 'D'],
      int more = 2,
    }) {
      return MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: EditorHeaderCard(
                title: 'Late Night Synthesis',
                isPublic: true,
                curatorName: 'Maya',
                tracksText: '28 tracks',
                durationText: '1 hr 54 min',
                cover: _pixel,
                initials: initials,
                moreCount: more,
                membersText: '5 Members',
              ),
            ),
          ),
        ),
      );
    }

    testWidgets(
      'a card of 320 (a phone of 360): two faces and +4, no overflow',
      (tester) async {
        await tester.pumpWidget(narrow(320));

        expect(tester.takeException(), isNull);
        expect(find.text('M'), findsOneWidget);
        expect(find.text('S'), findsOneWidget);
        expect(find.text('J'), findsNothing);
        expect(find.text('D'), findsNothing);
        // Everybody who is hidden is counted: 2 faces and the 2 more.
        expect(find.text('+4'), findsOneWidget);
        expect(find.text('5 Members'), findsOneWidget);
        expect(tester.getSize(find.byType(EditorHeaderCard)).height, 128);
      },
    );

    testWidgets(
      'a card of 280 (a phone of 320): no face, only +6, no overflow',
      (tester) async {
        await tester.pumpWidget(narrow(280));

        expect(tester.takeException(), isNull);
        for (final letter in ['M', 'S', 'J', 'D']) {
          expect(find.text(letter), findsNothing, reason: letter);
        }
        expect(find.text('+6'), findsOneWidget);
        expect(tester.getRect(find.text('+6')).left, greaterThanOrEqualTo(128));
      },
    );

    testWidgets(
      'a card of 310: the gap of 8 before the button counts (2 faces and +4)',
      (tester) async {
        await tester.pumpWidget(narrow(310));

        expect(tester.takeException(), isNull);
        expect(find.text('M'), findsOneWidget);
        expect(find.text('S'), findsOneWidget);
        expect(find.text('J'), findsNothing);
        expect(find.text('+4'), findsOneWidget);
      },
    );

    testWidgets('a card where 4 bubbles fit but 5 are wanted: 3 faces and +3', (
      tester,
    ) async {
      await tester.pumpWidget(narrow(330.6));

      expect(tester.takeException(), isNull);
      for (final letter in ['M', 'S', 'J']) {
        expect(find.text(letter), findsOneWidget, reason: letter);
      }
      expect(find.text('D'), findsNothing);
      expect(find.text('+3'), findsOneWidget);
    });

    testWidgets('a card with room for exactly one bubble: only +6', (
      tester,
    ) async {
      await tester.pumpWidget(narrow(276));

      expect(tester.takeException(), isNull);
      expect(find.text('M'), findsNothing);
      expect(find.text('+6'), findsOneWidget);
    });

    testWidgets('a card with room for no bubble: nothing is drawn', (
      tester,
    ) async {
      await tester.pumpWidget(narrow(270));

      expect(find.text('M'), findsNothing);
      expect(find.textContaining('+'), findsNothing);
    });

    testWidgets(
      'a card with room for 7 bubbles but 5 to draw: all of them, and no face '
      'that is not there',
      (tester) async {
        await tester.pumpWidget(narrow(376));

        expect(tester.takeException(), isNull);
        for (final text in ['M', 'S', 'J', 'D', '+2']) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
      },
    );

    testWidgets(
      'a wide card: all the faces and +2, and no face that is not there',
      (tester) async {
        await tester.pumpWidget(narrow(450));

        expect(tester.takeException(), isNull);
        for (final text in ['M', 'S', 'J', 'D', '+2']) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
      },
    );

    testWidgets(
      'when everything fits the stack is the one of Figma (4 faces and +2)',
      (tester) async {
        await tester.pumpWidget(narrow(350));

        expect(tester.takeException(), isNull);
        for (final text in ['M', 'S', 'J', 'D', '+2']) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
      },
    );

    testWidgets(
      'only the faces and no more: they are all drawn when they fit, and '
      'no bubble is made with +0',
      (tester) async {
        await tester.pumpWidget(
          narrow(350, initials: const ['M', 'S'], more: 0),
        );

        expect(find.text('M'), findsOneWidget);
        expect(find.text('S'), findsOneWidget);
        expect(find.textContaining('+'), findsNothing);
      },
    );

    testWidgets(
      'a narrow card with only the +N bubble (no names): +N is kept when it '
      'fits',
      (tester) async {
        await tester.pumpWidget(narrow(350, initials: const [], more: 5));

        expect(find.text('+5'), findsOneWidget);
      },
    );
  });

  group('the button of the members', () {
    testWidgets('is a pill of 20 high at the right end, 2 under the faces', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      final button = find.ancestor(
        of: find.text('5 Members'),
        matching: find.byType(Material),
      );
      final rect = tester.getRect(button.first);
      expect(rect.right, 334);
      expect(rect.top, 92);
      expect(rect.height, 20);
      expect(rect.width, closeTo(98.57, 2));
      final material = tester.widget<Material>(button.first);
      expect(material.color, AppColors.surfaceChip);
      expect(material.borderRadius, BorderRadius.circular(999));
    });

    testWidgets(
      'the words are cyan, Inter Medium 12 with a line of 16, and the '
      'icon is 4 after them',
      (tester) async {
        await tester.pumpWidget(_card());

        final style = styleOf(tester, '5 Members');
        expect(style.color, AppColors.actionPrimary);
        expect(style.fontSize, 12);
        expect(style.fontWeight, FontWeight.w500);
        expect(style.height, closeTo(16 / 12, 0.0001));
        expect(style.letterSpacing, 0.24);
        expectSize(tester, iconNamed('members_12.svg'), 11.5792, 9.91667);
        expect(
          tester.getRect(iconNamed('members_12.svg')).left -
              tester.getRect(find.text('5 Members')).right,
          closeTo(3.99, 0.01),
        );
        expect(
          iconColor(tester, 'members_12.svg'),
          const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
        );
      },
    );
  });

  group('the taps and the screen reader', () {
    testWidgets(
      'each button calls its own function; with none they do nothing',
      (tester) async {
        final taps = <String>[];
        await tester.pumpWidget(
          _card(
            onSettings: () => taps.add('settings'),
            onMembers: () => taps.add('members'),
          ),
        );

        await tester.tap(iconNamed('sliders_14.svg'));
        await tester.tap(find.text('5 Members'));
        expect(taps, ['settings', 'members']);

        await tester.pumpWidget(_card());
        await tester.tap(iconNamed('sliders_14.svg'));
        await tester.tap(find.text('5 Members'));
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a screen reader hears two buttons with their names and taps', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_card(onSettings: () {}, onMembers: () {}));

      for (final label in ['Playlist settings', '5 Members']) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(
            label: label,
            isButton: true,
            hasTapAction: true,
            hasEnabledState: true,
            isEnabled: true,
          ),
          reason: label,
        );
      }
      handle.dispose();
    });
  });
}
