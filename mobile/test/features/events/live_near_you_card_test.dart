import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/features/events/live_near_you_card.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The big card of *Live Near You* (mini phase 4.5). The numbers come from the Figma
// frame "Music Room — Events Discovery" (`1:502`), card `1:551`: 350 wide, the photo
// 176 high, the content from y 160 with 16 around it and 16 between its blocks. The
// card of Figma is 382 high; ours is 380 because the second line of the track
// (*Playing on Proximity Rig 02*, no API) is left out and the row is 52 high, not 54.

const _cover = AssetImage('assets/images/event_cover_live.jpg');
const _host = AssetImage('assets/images/event_host_1.jpg');

LiveNearYouCard _card({
  ImageProvider? hostAvatar = _host,
  String? nowPlaying = 'Daylight — Harry Styles',
  VoidCallback? onJoin,
  VoidCallback? onPreview,
  String title = 'Sunday Rooftop Session',
}) {
  return LiveNearYouCard(
    cover: _cover,
    distance: '120 m',
    title: title,
    hostName: 'Maya Lin',
    hostAvatar: hostAvatar,
    nowPlaying: nowPlaying,
    onJoin: onJoin,
    onPreview: onPreview,
  );
}

Future<void> _open(WidgetTester tester, LiveNearYouCard card) async {
  await tester.pumpWidget(cardPage(card));
}

void main() {
  setUpAll(loadAppFonts);

  group('the card', () {
    testWidgets('is 350 x 380: the photo 160, then 16, the blocks, 16', (
      tester,
    ) async {
      await _open(tester, _card());

      expect(
        tester.getRect(find.byType(LiveNearYouCard)),
        const Rect.fromLTWH(0, 0, 350, 380),
      );
    });

    testWidgets('without the track it is 52 + 16 lower: 312', (tester) async {
      await _open(tester, _card(nowPlaying: null));

      expect(tester.getSize(find.byType(LiveNearYouCard)).height, 312);
      expect(find.text('Daylight — Harry Styles'), findsNothing);
    });

    testWidgets('has the card color, corners of 16 and the shadow of a raised '
        'card; the photo is cut by the corners', (tester) async {
      await _open(tester, _card());

      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(LiveNearYouCard),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(16));
      expect(decoration.boxShadow, AppShadows.miniPlayer);
      final clip = tester.widget<ClipRRect>(
        find.descendant(
          of: find.byType(LiveNearYouCard),
          matching: find.byType(ClipRRect),
        ),
      );
      expect(clip.borderRadius, BorderRadius.circular(16));
    });
  });

  group('the photo and the badge', () {
    testWidgets('the photo is 350 x 176 at the top and fills it', (
      tester,
    ) async {
      await _open(tester, _card());

      final photo = find.byWidgetPredicate(
        (widget) => widget is Image && widget.image == _cover,
      );
      expect(tester.getRect(photo), const Rect.fromLTWH(0, 0, 350, 176));
      expect(tester.widget<Image>(photo).fit, BoxFit.cover);
    });

    testWidgets('a fade goes from the card color at the bottom, over 60 % in '
        'the middle, to nothing at the top', (tester) async {
      await _open(tester, _card());

      final fade = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).gradient != null,
      );
      final gradient =
          (tester.widget<DecoratedBox>(fade).decoration as BoxDecoration)
                  .gradient!
              as LinearGradient;
      expect(gradient.begin, Alignment.bottomCenter);
      expect(gradient.end, Alignment.topCenter);
      expect(gradient.colors, [
        AppColors.surfaceCard,
        AppColors.surfaceCard.withValues(alpha: 0.6),
        AppColors.surfaceCard.withValues(alpha: 0),
      ]);
      expect(gradient.stops, [0, 0.5, 1]);
      expect(tester.getRect(fade), const Rect.fromLTWH(0, 0, 350, 176));
    });

    testWidgets('the badge is 12 from the left and the top, 24 high, in the '
        'page color and fully round', (tester) async {
      await _open(tester, _card());

      final badge = find
          .ancestor(
            of: find.text('Live now · 120 m away'),
            matching: find.byType(DecoratedBox),
          )
          .first;
      final rect = tester.getRect(badge);
      expect(rect.left, 12);
      expect(rect.top, 12);
      expect(rect.height, 24);
      final decoration = decorationAround(
        tester,
        find.text('Live now · 120 m away'),
      );
      expect(decoration.color, AppColors.backgroundPage);
      expect(decoration.borderRadius, BorderRadius.circular(999));
      expect(decoration.boxShadow, AppShadows.subtle);
    });

    testWidgets('inside the badge: 10, a green dot of 8, 6, the text, 6, a '
        'green signal of 13.7', (tester) async {
      await _open(tester, _card());

      final badge = tester.getRect(
        find
            .ancestor(
              of: find.text('Live now · 120 m away'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final text = tester.getRect(find.text('Live now · 120 m away'));
      // 12 + 10 + the dot 8 + 6.
      expect(text.left, 36);
      expect(text.top, 16);
      expect(text.height, 16);
      final signal = tester.getRect(iconNamed('signal_14.svg'));
      expect(signal.left - text.right, closeTo(6, 0.01));
      expect(signal.width, closeTo(13.6667, 0.001));
      expect(signal.height, closeTo(10.0625, 0.001));
      expect(badge.right - signal.right, closeTo(10, 0.01));
      expect(
        iconColor(tester, 'signal_14.svg'),
        const ColorFilter.mode(AppColors.statusSuccess, BlendMode.srcIn),
      );
      // The dot.
      final dot = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).shape == BoxShape.circle &&
            (widget.decoration as BoxDecoration).color ==
                AppColors.statusSuccess,
      );
      expect(tester.getRect(dot), const Rect.fromLTWH(22, 20, 8, 8));
    });

    testWidgets(
      'the text of the badge is Inter Medium 12 — 16, tracking 0.24',
      (tester) async {
        await _open(tester, _card());

        final style = styleOf(tester, 'Live now · 120 m away');
        expect(style.fontFamily, AppText.bodyFont);
        expect(style.fontWeight, FontWeight.w500);
        expect(style.fontSize, 12);
        expect(style.height, closeTo(16 / 12, 0.001));
        expect(style.letterSpacing, 0.24);
        expect(style.color, AppColors.textPrimary);
      },
    );

    testWidgets('there is no Lossless badge and no number of listeners', (
      tester,
    ) async {
      await _open(tester, _card());

      expect(find.text('Lossless'), findsNothing);
      expect(find.text('34'), findsNothing);
      expect(iconNamed('users_12.svg'), findsNothing);
    });
  });

  group('the name and the host', () {
    testWidgets('the name is at y 176, 24 high, from x 16', (tester) async {
      await _open(tester, _card());

      final name = tester.getRect(find.text('Sunday Rooftop Session'));
      expect(name.left, 16);
      expect(name.top, 176);
      expect(name.height, 24);
    });

    testWidgets('the name is Plus Jakarta SemiBold 18 — 24, tracking -0.09', (
      tester,
    ) async {
      await _open(tester, _card());

      final style = styleOf(tester, 'Sunday Rooftop Session');
      expect(style.fontFamily, AppText.titleFont);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.fontSize, 18);
      expect(style.height, closeTo(24 / 18, 0.001));
      expect(style.letterSpacing, -0.09);
    });

    testWidgets('a long name stays on one line, with three dots', (
      tester,
    ) async {
      await _open(
        tester,
        _card(
          title: 'A very long name for a Sunday rooftop session of friends',
        ),
      );

      final text = tester.widget<Text>(find.textContaining('A very long name'));
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(
        tester.getSize(find.textContaining('A very long name')).height,
        24,
      );
    });

    testWidgets('the host: a photo of 24 at y 204, then 8, then "Maya Lin '
        'hosting" (soft, Inter 12, 18, tracking 0.12)', (tester) async {
      await _open(tester, _card());

      expect(
        tester.getRect(find.byType(AppAvatar)),
        const Rect.fromLTWH(16, 204, 24, 24),
      );
      expect(tester.widget<AppAvatar>(find.byType(AppAvatar)).image, _host);
      final text = tester.getRect(find.text('Maya Lin hosting'));
      expect(text.left, 48);
      expect(text.top, 207);
      expect(text.height, 18);
      final style = styleOf(tester, 'Maya Lin hosting');
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w400);
      expect(style.color, AppColors.textSoft);
      expect(style.letterSpacing, 0.12);
    });

    testWidgets('the photo of the host has a very light shadow', (
      tester,
    ) async {
      await _open(tester, _card());

      final shadow = decorationAround(tester, find.byType(AppAvatar));
      expect(shadow.boxShadow, AppShadows.subtle);
      // The shadow is round like the photo.
      expect(shadow.shape, BoxShape.circle);
    });

    testWidgets('a host with no photo shows the person on a dark disc', (
      tester,
    ) async {
      await _open(tester, _card(hostAvatar: null));

      expect(tester.widget<AppAvatar>(find.byType(AppAvatar)).image, isNull);
      expect(iconNamed('user_round.svg'), findsOneWidget);
    });

    testWidgets('there is no second host', (tester) async {
      await _open(tester, _card());

      expect(find.byType(AppAvatar), findsOneWidget);
      expect(find.textContaining('&'), findsNothing);
    });
  });

  group('the track that plays', () {
    testWidgets('the row is the chip color, corners of 12, 52 high, at y 244', (
      tester,
    ) async {
      await _open(tester, _card());

      final row = find
          .ancestor(
            of: find.text('Daylight — Harry Styles'),
            matching: find.byType(DecoratedBox),
          )
          .first;
      expect(tester.getRect(row), const Rect.fromLTWH(16, 244, 318, 52));
      final decoration =
          tester.widget<DecoratedBox>(row).decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceChip);
      expect(decoration.borderRadius, BorderRadius.circular(12));
    });

    testWidgets('a cyan note in a tile of 32 (cyan glow, corners of 8), 10 '
        'inside the row', (tester) async {
      await _open(tester, _card());

      final note = iconNamed('music_note_13.svg');
      final tile = find
          .ancestor(of: note, matching: find.byType(DecoratedBox))
          .first;
      expect(tester.getRect(tile), const Rect.fromLTWH(26, 254, 32, 32));
      final decoration =
          tester.widget<DecoratedBox>(tile).decoration as BoxDecoration;
      expect(decoration.color, AppColors.effectTealGlow);
      expect(decoration.borderRadius, BorderRadius.circular(8));
      expectSize(tester, note, 9, 13.5);
      expect(tester.getCenter(note), tester.getCenter(tile));
      expect(
        iconColor(tester, 'music_note_13.svg'),
        const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
      );
    });

    testWidgets('the name of the track is 10 after the tile, in the middle of '
        'it, Inter Medium 12 — 16, tracking 0.24', (tester) async {
      await _open(tester, _card());

      final text = tester.getRect(find.text('Daylight — Harry Styles'));
      expect(text.left, 68);
      expect(text.top, 262);
      expect(text.height, 16);
      final style = styleOf(tester, 'Daylight — Harry Styles');
      expect(style.fontWeight, FontWeight.w500);
      expect(style.fontSize, 12);
      expect(style.height, closeTo(16 / 12, 0.001));
      expect(style.letterSpacing, 0.24);
      expect(style.color, AppColors.textPrimary);
    });

    testWidgets('a long name of a track stays on one line', (tester) async {
      await _open(
        tester,
        _card(
          nowPlaying:
              'A very long name of a track — By an artist with a long name',
        ),
      );

      final text = tester.widget<Text>(find.textContaining('A very long name'));
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(
        tester.getSize(find.textContaining('A very long name')).height,
        16,
      );
    });

    testWidgets('three cyan bars (12, 16 and 8 high, 4 wide, 2 apart), '
        'bottom aligned, at the right with 4 and 10 inside', (tester) async {
      await _open(tester, _card());

      final bars = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color ==
                AppColors.actionPrimary &&
            (widget.decoration as BoxDecoration).borderRadius ==
                BorderRadius.circular(999),
      );
      expect(bars, findsNWidgets(3));
      final rects = [
        for (final bar in bars.evaluate())
          tester.getRect(find.byWidget(bar.widget)),
      ];
      rects.sort((a, b) => a.left.compareTo(b.left));
      expect(rects.map((rect) => rect.width), [4, 4, 4]);
      expect(rects.map((rect) => rect.height), [12, 16, 8]);
      // The same bottom, which is the bottom of a box of 16 in the middle of the row
      // (the row is at y 244 and 52 high: its middle is 270).
      expect(rects.map((rect) => rect.bottom).toSet(), {278});
      expect(rects[1].left - rects[0].right, 2);
      expect(rects[2].left - rects[1].right, 2);
      // 16 + 318 - 10 - 4.
      expect(rects.last.right, 320);
    });

    testWidgets('there is no line "Playing on Proximity Rig 02"', (
      tester,
    ) async {
      await _open(tester, _card());

      expect(find.textContaining('Proximity'), findsNothing);
    });
  });

  group('the buttons', () {
    testWidgets('Join Room is 262 x 48 at (16, 316): cyan, corners of 12, the '
        'shadow of a raised card', (tester) async {
      await _open(tester, _card());

      final material = tester.widget<Material>(
        find
            .ancestor(
              of: find.text('Join Room'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.color, AppColors.actionPrimary);
      expect(material.borderRadius, BorderRadius.circular(12));
      expect(
        tester.getRect(
          find
              .ancestor(
                of: find.text('Join Room'),
                matching: find.byType(InkWell),
              )
              .first,
        ),
        const Rect.fromLTWH(16, 316, 262, 48),
      );
      expect(
        decorationAround(tester, find.text('Join Room')).boxShadow,
        AppShadows.floating,
      );
    });

    testWidgets('Join Room: an icon of 16.7 x 10, 8, then Inter SemiBold 14 — '
        '20, tracking 0.14, dark', (tester) async {
      await _open(tester, _card());

      final icon = iconNamed('join_room_17.svg');
      final text = find.text('Join Room');
      expectSize(tester, icon, 16.6667, 10);
      expect(
        tester.getRect(text).left - tester.getRect(icon).right,
        closeTo(8, 0.01),
      );
      // Together they are in the middle of the button.
      final both = tester.getRect(icon).expandToInclude(tester.getRect(text));
      expect(both.center.dx, closeTo(16 + 262 / 2, 0.01));
      final style = styleOf(tester, 'Join Room');
      expect(style.fontWeight, FontWeight.w600);
      expect(style.fontSize, 14);
      expect(style.height, closeTo(20 / 14, 0.001));
      expect(style.letterSpacing, 0.14);
      expect(style.color, AppColors.textOnPrimary);
      expect(
        iconColor(tester, 'join_room_17.svg'),
        const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
      );
    });

    testWidgets('the speaker button is 48 x 48, 8 after Join Room, the chip '
        'color, corners of 12', (tester) async {
      await _open(tester, _card());

      final speaker = iconNamed('speaker_15.svg');
      final button = find.ancestor(of: speaker, matching: find.byType(InkWell));
      expect(tester.getRect(button), const Rect.fromLTWH(286, 316, 48, 48));
      final material = tester.widget<Material>(
        find.ancestor(of: speaker, matching: find.byType(Material)).first,
      );
      expect(material.color, AppColors.surfaceChip);
      expect(material.borderRadius, BorderRadius.circular(12));
      expectSize(tester, speaker, 15, 14.5833);
      expect(tester.getCenter(speaker), tester.getCenter(button));
      expect(
        iconColor(tester, 'speaker_15.svg'),
        const ColorFilter.mode(AppColors.textPrimary, BlendMode.srcIn),
      );
    });

    testWidgets('a tap calls onJoin and onPreview; with none, nothing fails', (
      tester,
    ) async {
      var joins = 0;
      var previews = 0;
      await _open(
        tester,
        _card(onJoin: () => joins++, onPreview: () => previews++),
      );
      await tester.tap(find.text('Join Room'));
      await tester.tap(iconNamed('speaker_15.svg'));
      await tester.tap(iconNamed('speaker_15.svg'));
      expect(joins, 1);
      expect(previews, 2);

      await _open(tester, _card());
      await tester.tap(find.text('Join Room'));
      await tester.tap(iconNamed('speaker_15.svg'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('both are buttons with a name for a screen reader', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester, _card());

      for (final label in ['Join Room', 'Preview track']) {
        final node = tester.getSemantics(find.bySemanticsLabel(label));
        expect(node.flagsCollection.isButton, isTrue, reason: label);
      }
      handle.dispose();
    });
  });

  testWidgets('the card draws only SVG icons of the app', (tester) async {
    await _open(tester, _card());

    // The signal, the note, Join Room, the speaker, and the person (no photo of the
    // host is an SVG only when it is missing).
    expect(find.byType(SvgPicture), findsNWidgets(4));
  });

  testWidgets('the texts of the card stay on one line, with three dots', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_card()));

    for (final text in [
      'Sunday Rooftop Session',
      'Maya Lin hosting',
      'Daylight — Harry Styles',
    ]) {
      final widget = tester.widget<Text>(find.text(text));
      expect(widget.maxLines, 1, reason: text);
      expect(widget.overflow, TextOverflow.ellipsis, reason: text);
    }
  });

  testWidgets(
    'the speaker button is enabled, a button, and has its own label',
    (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(cardPage(_card()));

      final node = tester.getSemantics(find.bySemanticsLabel('Preview track'));
      expect(node.label, 'Preview track');
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.flagsCollection.isEnabled.toBoolOrNull(), isTrue);
      handle.dispose();
    },
  );

  group('with no photo and no distance (what the backend gives today)', () {
    testWidgets('the photo is the dark tile with a muted note in the middle', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(
          const LiveNearYouCard(
            title: 'Sunday Rooftop Session',
            hostName: 'Maya Lin',
          ),
        ),
      );

      final tile = find.byType(EventCoverPlaceholder);
      expect(tester.getRect(tile), const Rect.fromLTWH(0, 0, 350, 176));
      expect(find.byType(Image), findsNothing);
      final note = iconNamed('music_note_13.svg');
      expect(tester.getCenter(note), tester.getCenter(tile));
      expectSize(tester, note, 40, 60);
      // The fade and the badge are on it like on a photo.
      expect(find.text('Live now'), findsOneWidget);
    });

    testWidgets('no distance: the badge says only "Live now"', (tester) async {
      await tester.pumpWidget(
        cardPage(const LiveNearYouCard(title: 'Title', hostName: 'Host')),
      );

      expect(find.text('Live now'), findsOneWidget);
      expect(find.textContaining('away'), findsNothing);
      final badge = tester.getRect(
        find
            .ancestor(
              of: find.text('Live now'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(badge.left, 12);
      expect(badge.top, 12);
      expect(badge.height, 24);
      // The signal is still 6 after the text.
      expect(
        tester.getRect(iconNamed('signal_14.svg')).left -
            tester.getRect(find.text('Live now')).right,
        closeTo(6, 0.01),
      );
    });

    testWidgets('no track and no photo: 160 + 16 + 52 + 16 + 52 + 16 = 312 '
        'high', (tester) async {
      await tester.pumpWidget(
        cardPage(const LiveNearYouCard(title: 'Title', hostName: 'Host')),
      );

      expect(tester.getSize(find.byType(LiveNearYouCard)).height, 312);
    });
  });
}
