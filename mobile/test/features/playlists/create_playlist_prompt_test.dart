import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/playlists/create_playlist_prompt.dart';
import 'package:app/features/playlists/library_cyan_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The card that asks the user to make a playlist (mini phase 5.5): Figma `1:2280`, 350 x 236.
// 24 inside, 16 between the parts, everything in the middle: the round picture of 56, the
// title, two lines, and the button of 302 x 36.

Widget _prompt({VoidCallback? onCreate}) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: CreatePlaylistPrompt(onCreate: onCreate),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('CreatePlaylistPrompt', () {
    testWidgets('is 350 x 236', (tester) async {
      await tester.pumpWidget(_prompt());

      expect(
        tester.getRect(find.byType(CreatePlaylistPrompt)),
        const Rect.fromLTWH(0, 0, 350, 236),
      );
    });

    testWidgets('has the text field color, corners of 12 and a very light '
        'shadow', (tester) async {
      await tester.pumpWidget(_prompt());

      final decoration = decorationAround(
        tester,
        find.text('Start a collaborative crate'),
      );
      expect(decoration.color, AppColors.surfaceTextField);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.boxShadow, AppShadows.subtle);
    });

    testWidgets('the round picture: a disc of 56, in the middle, 24 from the '
        'top, with a list of music of 19 x 14', (tester) async {
      await tester.pumpWidget(_prompt());

      final disc = find.ancestor(
        of: iconNamed('list_music_19.svg'),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.surfaceRaised,
        ),
      );
      expect(tester.getRect(disc), const Rect.fromLTWH(147, 24, 56, 56));
      expect(
        (tester.widget<DecoratedBox>(disc).decoration as BoxDecoration).shape,
        BoxShape.circle,
      );
      expectSize(tester, iconNamed('list_music_19.svg'), 19, 14);
      final center = tester.getRect(iconNamed('list_music_19.svg')).center;
      expect(center.dx, closeTo(175, 0.001));
      expect(center.dy, closeTo(52, 0.001));
      expect(
        iconColor(tester, 'list_music_19.svg'),
        const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
      );
    });

    testWidgets('the small cyan disc of 20 is on the bottom right corner, 4 '
        'outside, with a dark plus of 7', (tester) async {
      await tester.pumpWidget(_prompt());

      final badge = find.ancestor(
        of: iconNamed('plus_7.svg'),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.actionPrimary,
        ),
      );
      expect(tester.getRect(badge), const Rect.fromLTWH(187, 64, 20, 20));
      expect(
        (tester.widget<DecoratedBox>(badge).decoration as BoxDecoration).shape,
        BoxShape.circle,
      );
      expectSize(tester, iconNamed('plus_7.svg'), 7, 7);
      expect(
        tester.getRect(iconNamed('plus_7.svg')).center,
        const Offset(197, 74),
      );
      expect(
        iconColor(tester, 'plus_7.svg'),
        const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
      );
    });

    testWidgets('the small disc sticks out of the big one: nothing clips it', (
      tester,
    ) async {
      await tester.pumpWidget(_prompt());

      final stack = tester.widget<Stack>(
        find
            .ancestor(of: iconNamed('plus_7.svg'), matching: find.byType(Stack))
            .first,
      );
      expect(stack.clipBehavior, Clip.none);
      // Its right edge (207) is 4 after the right edge of the big disc (203).
      expect(
        tester.getRect(iconNamed('plus_7.svg')).center.dx + 10,
        closeTo(207, 0.001),
      );
    });

    testWidgets('the title is in the middle, 16 under the picture, 24 high', (
      tester,
    ) async {
      await tester.pumpWidget(_prompt());

      final title = tester.getRect(find.text('Start a collaborative crate'));
      expect(title.center.dx, closeTo(175, 0.01));
      expect(title.top, 96);
      expect(title.height, 24);
      final style = styleOf(tester, 'Start a collaborative crate');
      expect(style.fontFamily, AppText.title18.fontFamily);
      expect(style.fontSize, 18);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.height, closeTo(24 / 18, 0.0001));
      expect(style.letterSpacing, -0.09);
      expect(
        tester.widget<Text>(find.text('Start a collaborative crate')).textAlign,
        TextAlign.center,
      );
    });

    testWidgets('the two lines: 4 under the title, 2 x 18 high, in the '
        'middle, at most 280 wide', (tester) async {
      await tester.pumpWidget(_prompt());

      final message = find.textContaining('Invite friends');
      final rect = tester.getRect(message);
      expect(rect.top, 124);
      expect(rect.height, 36);
      expect(rect.width, lessThanOrEqualTo(280));
      expect(rect.center.dx, closeTo(175, 0.01));
      final style = tester.widget<Text>(message).style!;
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w400);
      expect(style.color, AppColors.textSoft);
      expect(style.letterSpacing, 0.12);
      expect(tester.widget<Text>(message).textAlign, TextAlign.center);
    });

    testWidgets('says what Figma says', (tester) async {
      await tester.pumpWidget(_prompt());

      expect(
        find.text(
          'Invite friends to co-curate in real time, cast live voting rights, '
          'and sync across nearby speakers.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the button is 302 x 36, 16 under the words, 24 from the '
        'sides, with the icon of 18 x 12', (tester) async {
      await tester.pumpWidget(_prompt());

      expect(
        tester.getRect(find.byType(LibraryCyanButton)),
        const Rect.fromLTWH(24, 176, 302, 36),
      );
      expect(find.text('Create Playlist'), findsOneWidget);
      expectSize(tester, iconNamed('user_plus_18.svg'), 18, 12);
      // The icon and the words are in the middle of the button: Figma has the icon at x 90.
      expect(
        tester.getRect(iconNamed('user_plus_18.svg')).left - 24,
        closeTo(90, 1),
      );
    });

    testWidgets('the button calls onCreate; with none it does nothing', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(_prompt(onCreate: () => taps++));
      await tester.tap(find.text('Create Playlist'));
      expect(taps, 1);

      await tester.pumpWidget(_prompt());
      await tester.tap(find.text('Create Playlist'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(taps, 1);
    });

    testWidgets('the words can be changed', (tester) async {
      await tester.pumpWidget(
        cardPage(
          const Align(
            alignment: Alignment.topLeft,
            child: CreatePlaylistPrompt(
              title: 'Your first crate',
              message: 'Hi.',
            ),
          ),
        ),
      );

      expect(find.text('Your first crate'), findsOneWidget);
      expect(find.text('Hi.'), findsOneWidget);
      expect(find.text('Start a collaborative crate'), findsNothing);
    });
  });
}
