import 'dart:convert';
import 'dart:typed_data';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/features/playlists/playlist_badge.dart';
import 'package:app/features/playlists/playlist_grid_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// A playlist of the grid *Your Playlists* (mini phase 5.5): Figma `1:2196` (239 high, a title
// of one line) and `1:2217` (259 high, a title of two lines), 171 wide. 8 inside and 8
// between the parts, a cover of 155 x 155, the badge 8 from the top left, the play button
// of 32 at 8 from the bottom right.

final _pixel = MemoryImage(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
    '60e6kgAAAABJRU5ErkJggg==',
  ),
);

Widget _card({
  String title = 'Morning Pour Over',
  String? subtitle = 'Acoustic · Solo',
  String metrics = '42 tracks · 2h 10m',
  bool isPublic = false,
  ImageProvider? cover,
  VoidCallback? onTap,
  VoidCallback? onPlay,
}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        // A slot of the grid: (350 - 8) / 2.
        child: SizedBox(
          width: 171,
          child: PlaylistGridCard(
            title: title,
            subtitle: subtitle,
            metricsText: metrics,
            isPublic: isPublic,
            cover: cover ?? _pixel,
            onTap: onTap,
            onPlay: onPlay,
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('PlaylistGridCard', () {
    testWidgets('a title of one line: 171 x 239', (tester) async {
      await tester.pumpWidget(_card());

      expect(
        tester.getRect(find.byType(PlaylistGridCard)),
        const Rect.fromLTWH(0, 0, 171, 239),
      );
    });

    testWidgets('a title of two lines: 171 x 259', (tester) async {
      await tester.pumpWidget(
        _card(title: 'Deep Focus & Minimal Synths', isPublic: true),
      );

      expect(
        tester.getRect(find.byType(PlaylistGridCard)),
        const Rect.fromLTWH(0, 0, 171, 259),
      );
      expect(
        tester.getSize(find.text('Deep Focus & Minimal Synths')).height,
        40,
      );
    });

    testWidgets('has the chip color, corners of 12 and a very light shadow', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      final decoration = decorationAround(tester, find.byType(AspectRatio));
      expect(decoration.color, AppColors.surfaceChip);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.boxShadow, AppShadows.subtle);
    });

    testWidgets(
      'the cover is a square of 155, 8 from the edges, corners of 8',
      (tester) async {
        await tester.pumpWidget(_card());

        expect(
          tester.getRect(find.byType(AspectRatio)),
          const Rect.fromLTWH(8, 8, 155, 155),
        );
        final clip = tester.widget<ClipRRect>(
          find
              .descendant(
                of: find.byType(AspectRatio),
                matching: find.byType(ClipRRect),
              )
              .first,
        );
        expect(clip.borderRadius, BorderRadius.circular(8));
        expect(
          tester
              .widget<ColoredBox>(
                find
                    .descendant(
                      of: find.byType(AspectRatio),
                      matching: find.byType(ColoredBox),
                    )
                    .first,
              )
              .color,
          AppColors.surfaceRaised,
        );
      },
    );

    testWidgets('the picture fills the cover', (tester) async {
      await tester.pumpWidget(_card());

      final image = find.descendant(
        of: find.byType(AspectRatio),
        matching: find.byType(Image),
      );
      expect(tester.getRect(image), const Rect.fromLTWH(8, 8, 155, 155));
      expect(tester.widget<Image>(image).fit, BoxFit.cover);
    });

    testWidgets('the badge is 8 from the top left of the cover', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      expect(
        tester.getTopLeft(find.byType(PlaylistBadge)),
        const Offset(16, 16),
      );
      expect(find.text('Private'), findsOneWidget);
    });

    testWidgets('isPublic shows the Public badge', (tester) async {
      await tester.pumpWidget(_card(isPublic: true));

      expect(find.text('Public'), findsOneWidget);
      expect(find.text('Private'), findsNothing);
    });

    testWidgets('the play button is 32, 8 from the bottom right of the cover, '
        'cyan, with the floating shadow', (tester) async {
      await tester.pumpWidget(_card());

      final play = find.ancestor(
        of: iconNamed('play_9.svg'),
        matching: find.byType(SizedBox),
      );
      expect(tester.getRect(play.first), const Rect.fromLTWH(123, 123, 32, 32));
      final material = tester.widget<Material>(
        find
            .ancestor(
              of: iconNamed('play_9.svg'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.color, AppColors.actionPrimary);
      expect(material.shape, const CircleBorder());
      final decoration = decorationAround(tester, iconNamed('play_9.svg'));
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.boxShadow, AppShadows.floating);
      expectSize(tester, iconNamed('play_9.svg'), 7.33333, 9.33333);
      expect(
        tester.getRect(iconNamed('play_9.svg')).center,
        const Offset(139, 139),
      );
      expect(
        iconColor(tester, 'play_9.svg'),
        const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
      );
    });

    testWidgets('the title: 8 under the cover, 20 high; the line 2 under it, '
        '18 high; the numbers 4 under that, 16 high', (tester) async {
      await tester.pumpWidget(_card());

      final title = tester.getRect(find.text('Morning Pour Over'));
      final line = tester.getRect(find.text('Acoustic · Solo'));
      final numbers = tester.getRect(find.text('42 tracks · 2h 10m'));
      expect(title, Rect.fromLTWH(8, 171, 155, 20));
      expect(line, Rect.fromLTWH(8, 193, 155, 18));
      expect(numbers, Rect.fromLTWH(8, 215, 155, 16));
    });

    testWidgets('the styles of the three texts', (tester) async {
      await tester.pumpWidget(_card());

      final title = styleOf(tester, 'Morning Pour Over');
      expect(title.fontSize, 14);
      expect(title.fontWeight, FontWeight.w600);
      expect(title.height, closeTo(20 / 14, 0.0001));
      expect(title.letterSpacing, 0.14);
      expect(title.color, AppColors.textPrimary);

      final line = styleOf(tester, 'Acoustic · Solo');
      expect(line.fontSize, 12);
      expect(line.fontWeight, FontWeight.w400);
      expect(line.color, AppColors.textSoft);
      expect(line.letterSpacing, 0.12);

      final numbers = styleOf(tester, '42 tracks · 2h 10m');
      expect(numbers.fontSize, 14);
      expect(numbers.fontWeight, FontWeight.w600);
      expect(numbers.color, AppColors.textSoft);
      expect(numbers.height, closeTo(16 / 14, 0.0001));
      expect(numbers.letterSpacing, 0.28);
    });

    testWidgets('no line: the numbers come 4 under the title (20 less in '
        'all: the line of 18 and its 2)', (tester) async {
      await tester.pumpWidget(_card(subtitle: null));

      expect(tester.getRect(find.text('42 tracks · 2h 10m')).top, 195);
      expect(tester.getSize(find.byType(PlaylistGridCard)).height, 219);

      await tester.pumpWidget(_card(subtitle: ''));
      expect(tester.getSize(find.byType(PlaylistGridCard)).height, 219);
    });

    testWidgets('a long title is cut after 2 lines, the numbers after 1', (
      tester,
    ) async {
      await tester.pumpWidget(
        _card(title: 'Long ' * 40, metrics: '12345 tracks · ' * 10),
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.text('Long ' * 40)).height, 40);
      expect(
        tester.widget<Text>(find.text('Long ' * 40)).overflow,
        TextOverflow.ellipsis,
      );
      expect(tester.getSize(find.text('12345 tracks · ' * 10)).height, 16);
      expect(
        tester.widget<Text>(find.text('12345 tracks · ' * 10)).overflow,
        TextOverflow.ellipsis,
      );
    });

    testWidgets('a long line is cut after 1 line', (tester) async {
      await tester.pumpWidget(_card(subtitle: 'Line ' * 40));

      expect(tester.getSize(find.text('Line ' * 40)).height, 18);
      expect(
        tester.widget<Text>(find.text('Line ' * 40)).overflow,
        TextOverflow.ellipsis,
      );
    });
  });

  group('the picture', () {
    testWidgets('no cover: the music note, 40 high', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 171,
                child: PlaylistGridCard(
                  title: 'T',
                  metricsText: 'M',
                  isPublic: true,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(Image), findsNothing);
      expect(find.byType(EventCoverPlaceholder), findsOneWidget);
      expect(
        tester.getRect(find.byType(EventCoverPlaceholder)),
        const Rect.fromLTWH(8, 8, 155, 155),
      );
      expectSize(tester, iconNamed('music_note_13.svg'), 26.6667, 40);
    });

    testWidgets('a cover that cannot be loaded is the music note', (
      tester,
    ) async {
      await tester.pumpWidget(_card(cover: MemoryImage(Uint8List(3))));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(EventCoverPlaceholder), findsOneWidget);
    });
  });

  group('the taps', () {
    testWidgets('a tap on the title calls onTap, not onPlay', (tester) async {
      var taps = 0;
      var plays = 0;
      await tester.pumpWidget(
        _card(onTap: () => taps++, onPlay: () => plays++),
      );

      await tester.tap(find.text('Morning Pour Over'));
      expect([taps, plays], [1, 0]);
    });

    testWidgets('a tap on the round button calls onPlay, not onTap', (
      tester,
    ) async {
      var taps = 0;
      var plays = 0;
      await tester.pumpWidget(
        _card(onTap: () => taps++, onPlay: () => plays++),
      );

      await tester.tap(iconNamed('play_9.svg'));
      expect([taps, plays], [0, 1]);
    });

    testWidgets(
      'a play button that does nothing yet takes its tap: the card does not '
      'hear it',
      (tester) async {
        var taps = 0;
        await tester.pumpWidget(_card(onTap: () => taps++));

        await tester.tap(iconNamed('play_9.svg'));
        await tester.pump();

        expect(taps, 0);
      },
    );

    testWidgets('the ripple of a tap has the corners of the card (12)', (
      tester,
    ) async {
      await tester.pumpWidget(_card(onTap: () {}));

      final inkWell = tester.widget<InkWell>(
        find.ancestor(
          of: find.text('Morning Pour Over'),
          matching: find.byType(InkWell),
        ),
      );
      expect(inkWell.borderRadius, BorderRadius.circular(12));
    });

    testWidgets('with nothing given, a tap does nothing', (tester) async {
      await tester.pumpWidget(_card());

      await tester.tap(find.text('Morning Pour Over'));
      await tester.tap(iconNamed('play_9.svg'));
      await tester.pump();

      expect(tester.takeException(), isNull);
      // The card is not a button when it has no onTap.
      expect(
        find.ancestor(
          of: find.text('Morning Pour Over'),
          matching: find.byType(InkWell),
        ),
        findsNothing,
      );
    });

    testWidgets('a screen reader hears the card as a button with its texts, '
        'and the play button apart', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_card(onTap: () {}, onPlay: () {}));

      final play = tester.getSemantics(
        find.bySemanticsLabel('Play Morning Pour Over'),
      );
      expect(
        play,
        isSemantics(
          label: 'Play Morning Pour Over',
          isButton: true,
          hasTapAction: true,
          hasEnabledState: true,
          isEnabled: true,
        ),
      );
      final card = tester.getSemantics(
        find.bySemanticsLabel(
          RegExp('Morning Pour Over.*42 tracks', dotAll: true),
        ),
      );
      expect(card.flagsCollection.isButton, isTrue);
      expect(card.label, contains('Acoustic · Solo'));
      expect(card.label, isNot(contains('Play Morning')));
      handle.dispose();
    });
  });
}
