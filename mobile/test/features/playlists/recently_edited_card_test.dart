import 'dart:convert';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/playlists/playlist_collage.dart';
import 'package:app/features/playlists/recently_edited_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The big card of the playlist that was edited last (mini phase 5.4): Figma `1:2133`
// (the *Active Sync Card*), 350 x 228. 16 inside, 16 between the parts: the collage (80)
// with the words, the bar of 36, and the two buttons of 44.

final _pixel = MemoryImage(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
    '60e6kgAAAABJRU5ErkJggg==',
  ),
);

Widget _card({
  bool isOpen = true,
  String? editedText = 'Edited 2m ago',
  VoidCallback? onEdit,
  VoidCallback? onPlay,
  String title = 'Late Night Synthesis',
}) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: RecentlyEditedCard(
        covers: [_pixel, _pixel, _pixel, _pixel],
        title: title,
        isOpen: isOpen,
        subtitle: 'Collaborative crate · 5 members',
        tracksText: '28 tracks',
        durationText: '1 hr 42 min',
        editedText: editedText,
        onEdit: onEdit,
        onPlay: onPlay,
      ),
    ),
  );
}

/// A card with long words in every place (and no `isOpen`: it is false by default).
Widget _longCard({bool isOpen = true}) {
  final long = 'long ' * 40;
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: RecentlyEditedCard(
        covers: [_pixel, _pixel, _pixel, _pixel],
        title: 'T' * 200,
        isOpen: isOpen,
        subtitle: 'S' * 200,
        tracksText: '28 tracks',
        durationText: long,
        editedText: 'Edited 2m ago',
      ),
    ),
  );
}

/// The part of a button that has the color (the button with the word [label]).
Material _buttonMaterial(WidgetTester tester, String label) {
  return tester.widget<Material>(
    find.ancestor(of: find.text(label), matching: find.byType(Material)).first,
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('RecentlyEditedCard', () {
    testWidgets('is 350 x 228', (tester) async {
      await tester.pumpWidget(_card());

      expect(
        tester.getRect(find.byType(RecentlyEditedCard)),
        const Rect.fromLTWH(0, 0, 350, 228),
      );
    });

    testWidgets('has the chip color, corners of 12 and a floating shadow', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: find.byType(RecentlyEditedCard),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(decoration.color, AppColors.surfaceChip);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.boxShadow, AppShadows.floating);
    });

    testWidgets('the collage is 80 x 80, 16 from the top left', (tester) async {
      await tester.pumpWidget(_card());

      expect(
        tester.getRect(find.byType(PlaylistCollage)),
        const Rect.fromLTWH(16, 16, 80, 80),
      );
    });

    testWidgets('the title: 24 high, 16 after the collage; the line under it '
        '2 below', (tester) async {
      await tester.pumpWidget(_card());

      final title = tester.getRect(find.text('Late Night Synthesis'));
      expect(title.left, 112);
      expect(title.top, 16);
      expect(title.height, 24);
      final style = styleOf(tester, 'Late Night Synthesis');
      expect(style.fontFamily, AppText.title18.fontFamily);
      expect(style.fontSize, 18);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.height, closeTo(24 / 18, 0.0001));
      expect(style.letterSpacing, -0.09);

      final line = tester.getRect(find.text('Collaborative crate · 5 members'));
      expect(line.left, 112);
      expect(line.top, 42);
      expect(line.height, 18);
      final lineStyle = styleOf(tester, 'Collaborative crate · 5 members');
      expect(lineStyle.fontSize, 12);
      expect(lineStyle.color, AppColors.textSoft);
      expect(lineStyle.letterSpacing, 0.12);
    });

    testWidgets('the open padlock is at the right end of the title row', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      final lock = tester.getRect(iconNamed('lock_open_14.svg'));
      expect(lock.right, 334);
      expect(lock.width, closeTo(10.6667, 0.001));
      expect(lock.height, closeTo(14, 0.001));
      expect(lock.center.dy, closeTo(28, 0.001));
      expect(
        iconColor(tester, 'lock_open_14.svg'),
        const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
      );
    });

    testWidgets('a playlist is closed by default: no padlock', (tester) async {
      await tester.pumpWidget(
        cardPage(
          const Align(
            alignment: Alignment.topLeft,
            child: RecentlyEditedCard(
              covers: [],
              title: 'Closed',
              subtitle: 'Private crate',
              tracksText: '1 track',
              durationText: '3 min',
            ),
          ),
        ),
      );

      expect(iconNamed('lock_open_14.svg'), findsNothing);
      // No bar either: the card is 52 shorter.
      expect(tester.getSize(find.byType(RecentlyEditedCard)).height, 228 - 52);
    });

    testWidgets('no length: only the count, no dot and no second number', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(
          const Align(
            alignment: Alignment.topLeft,
            child: RecentlyEditedCard(
              covers: [],
              title: 'No length',
              subtitle: 'Solo crate',
              tracksText: '1 track',
            ),
          ),
        ),
      );

      expect(find.text('1 track'), findsOneWidget);
      expect(find.text('·'), findsNothing);
      expect(find.textContaining('min'), findsNothing);
      expect(tester.getSize(find.byType(RecentlyEditedCard)).height, 228 - 52);
    });

    testWidgets('a closed playlist has no padlock', (tester) async {
      await tester.pumpWidget(_card(isOpen: false));

      expect(iconNamed('lock_open_14.svg'), findsNothing);
      // The title may use the space.
      expect(tester.getRect(find.text('Late Night Synthesis')).left, 112);
    });

    testWidgets('the numbers: 6 under the line, 16 high, with a muted dot', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      final tracks = tester.getRect(find.text('28 tracks'));
      expect(tracks.left, 112);
      expect(tracks.top, 66);
      expect(tracks.height, 16);
      final dot = tester.getRect(find.text('·').first);
      final minutes = tester.getRect(find.text('1 hr 42 min'));
      expect(dot.left - tracks.right, closeTo(4, 0.001));
      expect(minutes.left - dot.right, closeTo(4, 0.001));

      final style = styleOf(tester, '28 tracks');
      expect(style.fontSize, 14);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.color, AppColors.textSoft);
      expect(style.height, closeTo(16 / 14, 0.0001));
      expect(style.letterSpacing, 0.28);
      expect(styleOf(tester, '1 hr 42 min').color, AppColors.textSoft);
      // The line of the card has one more dot ("Collaborative crate · 5 members").
      expect(
        tester.widget<Text>(find.text('·').first).style!.color,
        AppColors.textMuted,
      );
    });

    testWidgets('the bar is 36 high, 16 under the collage, with the text '
        'field color and corners of 8', (tester) async {
      await tester.pumpWidget(_card());

      final bar = find.ancestor(
        of: find.text('Edited 2m ago'),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.surfaceTextField,
        ),
      );
      expect(tester.getRect(bar), const Rect.fromLTWH(16, 112, 318, 36));
      expect(
        (tester.widget<DecoratedBox>(bar).decoration as BoxDecoration)
            .borderRadius,
        BorderRadius.circular(8),
      );
    });

    testWidgets('in the bar: the cloud and the words, at the right, in the '
        'success color', (tester) async {
      await tester.pumpWidget(_card());

      final words = tester.getRect(find.text('Edited 2m ago'));
      final cloud = tester.getRect(iconNamed('cloud_check_13.svg'));
      expect(words.right, 326);
      expect(words.height, 16);
      // The content is 24 high (4 above, 8 under) in the bar of 36 at y 112.
      expect(words.center.dy, closeTo(128, 0.001));
      expect(cloud.center.dy, closeTo(128, 0.001));
      expect(words.left - cloud.right, closeTo(4, 0.001));
      expect(cloud.width, closeTo(12.8333, 0.001));
      expect(cloud.height, closeTo(9.3333, 0.001));
      expect(
        iconColor(tester, 'cloud_check_13.svg'),
        const ColorFilter.mode(AppColors.statusSuccess, BlendMode.srcIn),
      );
      final style = styleOf(tester, 'Edited 2m ago');
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.color, AppColors.statusSuccess);
      expect(style.height, closeTo(16 / 12, 0.0001));
      expect(style.letterSpacing, 0.24);
    });

    testWidgets('with no editedText the bar is gone and the card is 52 '
        'shorter', (tester) async {
      await tester.pumpWidget(_card(editedText: null));

      expect(find.byIcon(Icons.cloud), findsNothing);
      expect(iconNamed('cloud_check_13.svg'), findsNothing);
      expect(tester.getSize(find.byType(RecentlyEditedCard)).height, 228 - 52);
    });

    testWidgets('the two buttons: 44 high, 8 apart, 155 wide, 168 from the '
        'top', (tester) async {
      await tester.pumpWidget(_card());

      final edit = tester.getRect(find.text('Edit Tracks'));
      final play = tester.getRect(find.text('Play Crate'));
      final editButton = tester.getRect(
        find.ancestor(
          of: find.text('Edit Tracks'),
          matching: find.byType(InkWell),
        ),
      );
      final playButton = tester.getRect(
        find.ancestor(
          of: find.text('Play Crate'),
          matching: find.byType(InkWell),
        ),
      );
      expect(editButton, const Rect.fromLTWH(16, 168, 155, 44));
      expect(playButton, const Rect.fromLTWH(179, 168, 155, 44));
      expect(edit.height, 20);
      expect(play.height, 20);
      expect(edit.center.dy, 190);
      expect(play.center.dy, 190);
    });

    testWidgets('Edit Tracks: the card color, white words, a cyan list', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      final material = _buttonMaterial(tester, 'Edit Tracks');
      expect(material.color, AppColors.surfaceCard);
      expect(material.borderRadius, BorderRadius.circular(8));
      final style = styleOf(tester, 'Edit Tracks');
      expect(style.color, AppColors.textPrimary);
      expect(style.fontSize, 14);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.height, closeTo(20 / 14, 0.0001));
      expect(style.letterSpacing, 0.14);
      expectSize(tester, iconNamed('list_edit_14.svg'), 13.5, 12);
      expect(
        iconColor(tester, 'list_edit_14.svg'),
        const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
      );
      // The icon, 4, and the words, in the middle of the button.
      final icon = tester.getRect(iconNamed('list_edit_14.svg'));
      final words = tester.getRect(find.text('Edit Tracks'));
      expect(words.left - icon.right, closeTo(4, 0.001));
      expect(
        (icon.left + words.right) / 2,
        closeTo(16 + 155 / 2, 0.01),
        reason: 'the icon and the words are centered together',
      );
    });

    testWidgets('Play Crate: cyan, dark words and play, a cyan glow', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      final material = _buttonMaterial(tester, 'Play Crate');
      expect(material.color, AppColors.actionPrimary);
      expect(material.borderRadius, BorderRadius.circular(8));
      expect(styleOf(tester, 'Play Crate').color, AppColors.textOnPrimary);
      expectSize(tester, iconNamed('play_11.svg'), 8.25, 10.5);
      expect(
        iconColor(tester, 'play_11.svg'),
        const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
      );
      expect(
        decorationAround(tester, find.text('Play Crate')).boxShadow,
        AppShadows.createButtonGlow,
      );
      // Edit Tracks has no glow.
      expect(
        decorationAround(tester, find.text('Edit Tracks')).boxShadow,
        isNull,
      );
    });

    testWidgets('the buttons call onEdit and onPlay; with none they do '
        'nothing', (tester) async {
      var edits = 0;
      var plays = 0;
      await tester.pumpWidget(
        _card(onEdit: () => edits++, onPlay: () => plays++),
      );

      await tester.tap(find.text('Edit Tracks'));
      await tester.tap(find.text('Play Crate'));
      await tester.tap(find.text('Play Crate'));
      expect([edits, plays], [1, 2]);

      await tester.pumpWidget(_card());
      await tester.tap(find.text('Edit Tracks'));
      await tester.tap(find.text('Play Crate'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect([edits, plays], [1, 2]);
    });

    testWidgets('a screen reader hears the two buttons by their names', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_card(onEdit: () {}, onPlay: () {}));

      for (final label in ['Edit Tracks', 'Play Crate']) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(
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

    testWidgets('a long title is cut and nothing overflows', (tester) async {
      await tester.pumpWidget(_card(title: 'A very long name ' * 20));

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(RecentlyEditedCard)).height, 228);
      expect(iconNamed('lock_open_14.svg'), findsOneWidget);
      expect(tester.getRect(iconNamed('lock_open_14.svg')).right, 334);
    });

    testWidgets('long words in every place: one line each, cut with …, the '
        'card keeps its height, the padlock stays 8 after the title', (
      tester,
    ) async {
      await tester.pumpWidget(_longCard());

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(RecentlyEditedCard)).height, 228);
      for (final text in ['T' * 200, 'S' * 200, 'long ' * 40]) {
        expect(
          tester.widget<Text>(find.text(text)).overflow,
          TextOverflow.ellipsis,
          reason: text.substring(0, 5),
        );
        expect(tester.getSize(find.text(text)).height, lessThanOrEqualTo(24));
      }
      final title = tester.getRect(find.text('T' * 200));
      final lock = tester.getRect(iconNamed('lock_open_14.svg'));
      expect(lock.left - title.right, closeTo(8, 0.001));
    });
  });
}
