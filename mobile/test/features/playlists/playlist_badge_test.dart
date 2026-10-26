import 'dart:ui' show ImageFilter;

import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/playlists/playlist_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The pill on the corner of a cover (mini phase 5.5): Figma `1:2199` (*Private*, 57 x 19)
// and `1:2220` (*Public*, 55 x 19): the page color at 80 percent over a blur of 2, all round,
// 6 at the sides and 2 above and under, the icon, 4, the words (Inter 10, a line of 15).

Widget _badge({required bool isPublic}) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: PlaylistBadge(isPublic: isPublic),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('PlaylistBadge', () {
    testWidgets('Private: a lock of 8 x 10.5, then the word; 57 x 19', (
      tester,
    ) async {
      await tester.pumpWidget(_badge(isPublic: false));

      expect(find.text('Private'), findsOneWidget);
      expect(find.text('Public'), findsNothing);
      expect(iconNamed('globe_10.svg'), findsNothing);
      final size = tester.getSize(find.byType(PlaylistBadge));
      expect(size.height, 19);
      expect(size.width, closeTo(57, 1.5));
      final lock = tester.getRect(iconNamed('lock_closed_11.svg'));
      expect(lock.left, 6);
      expect(lock.height, closeTo(10.5, 0.001));
      expect(lock.width, closeTo(8, 0.001));
      expect(
        tester.getRect(find.text('Private')).left - lock.right,
        closeTo(4, 0.001),
      );
      expect(
        iconColor(tester, 'lock_closed_11.svg'),
        const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
      );
    });

    testWidgets('Public: a globe of 10 x 10, then the word; 55 x 19', (
      tester,
    ) async {
      await tester.pumpWidget(_badge(isPublic: true));

      expect(find.text('Public'), findsOneWidget);
      expect(iconNamed('lock_closed_11.svg'), findsNothing);
      final size = tester.getSize(find.byType(PlaylistBadge));
      expect(size.height, 19);
      expect(size.width, closeTo(55, 1.5));
      final globe = tester.getRect(iconNamed('globe_10.svg'));
      expect(globe.left, 6);
      expectSize(tester, iconNamed('globe_10.svg'), 10, 10);
      expect(
        tester.getRect(find.text('Public')).left - globe.right,
        closeTo(4, 0.001),
      );
      expect(
        iconColor(tester, 'globe_10.svg'),
        const ColorFilter.mode(AppColors.statusWarning, BlendMode.srcIn),
      );
    });

    testWidgets('the words are Inter Regular 10 with a line of 15', (
      tester,
    ) async {
      await tester.pumpWidget(_badge(isPublic: false));

      final style = styleOf(tester, 'Private');
      expect(style.fontSize, 10);
      expect(style.fontWeight, FontWeight.w400);
      expect(style.height, closeTo(1.5, 0.0001));
      expect(style.color, AppColors.textPrimary);
      expect(tester.getSize(find.text('Private')).height, 15);
    });

    testWidgets(
      'is the page color at 80 percent, over a blur of 2, all round',
      (tester) async {
        await tester.pumpWidget(_badge(isPublic: false));

        final color = tester.widget<ColoredBox>(
          find.descendant(
            of: find.byType(PlaylistBadge),
            matching: find.byType(ColoredBox),
          ),
        );
        expect(color.color, AppColors.backgroundPage.withValues(alpha: 0.80));
        expect(
          tester.widget<BackdropFilter>(find.byType(BackdropFilter)).filter,
          ImageFilter.blur(sigmaX: 2, sigmaY: 2),
        );
        expect(
          tester
              .widget<ClipRRect>(
                find.descendant(
                  of: find.byType(PlaylistBadge),
                  matching: find.byType(ClipRRect),
                ),
              )
              .borderRadius,
          BorderRadius.circular(999),
        );
      },
    );
  });
}
