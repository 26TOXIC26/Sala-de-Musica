import 'dart:convert';
import 'dart:typed_data';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/features/playlists/playlist_collage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The picture of a playlist (mini phase 5.4): Figma `1:2136`, the *Collage Artwork Slot*,
// 80 x 80: the card color, corners of 8, a very light shadow, 2 inside and 2 between the
// 4 tiles (37 each, corners of 2), and the page color at 10 percent over the pictures.

/// A picture of 1 pixel (a real PNG), so that the tests need no network or file.
final _pixel = MemoryImage(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
    '60e6kgAAAABJRU5ErkJggg==',
  ),
);

Widget _collage(List<ImageProvider?> covers) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: PlaylistCollage(covers: covers),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('PlaylistCollage', () {
    testWidgets('is 80 x 80', (tester) async {
      await tester.pumpWidget(_collage([_pixel, _pixel, _pixel, _pixel]));

      expect(
        tester.getRect(find.byType(PlaylistCollage)),
        const Rect.fromLTWH(0, 0, 80, 80),
      );
    });

    testWidgets('4 tiles of 37, 2 from the edge and 2 apart', (tester) async {
      await tester.pumpWidget(_collage([_pixel, _pixel, _pixel, _pixel]));
      // Checked at once, while the pictures are still loading: a tile must not wait for
      // its picture to have a size.

      final tiles = tester.widgetList(find.byType(Image)).length;
      expect(tiles, 4);
      final rects = [
        for (var i = 0; i < 4; i++) tester.getRect(find.byType(Image).at(i)),
      ];
      expect(rects[0], const Rect.fromLTWH(2, 2, 37, 37));
      expect(rects[1], const Rect.fromLTWH(41, 2, 37, 37));
      expect(rects[2], const Rect.fromLTWH(2, 41, 37, 37));
      expect(rects[3], const Rect.fromLTWH(41, 41, 37, 37));
    });

    testWidgets('the tiles are in order: the first cover is at the top left', (
      tester,
    ) async {
      final covers = [
        MemoryImage(Uint8List(0), scale: 1),
        MemoryImage(Uint8List(0), scale: 2),
        MemoryImage(Uint8List(0), scale: 3),
        MemoryImage(Uint8List(0), scale: 4),
      ];
      await tester.pumpWidget(_collage(covers));

      for (var i = 0; i < 4; i++) {
        final image = tester.widget<Image>(find.byType(Image).at(i));
        expect(image.image, covers[i], reason: 'tile $i');
        expect(image.fit, BoxFit.cover);
      }
    });

    testWidgets('has the card color, corners of 8 and the light shadow', (
      tester,
    ) async {
      await tester.pumpWidget(_collage([_pixel, _pixel, _pixel, _pixel]));

      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(PlaylistCollage),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(8));
      expect(decoration.boxShadow, AppShadows.subtle);
    });

    testWidgets('the tiles have corners of 2', (tester) async {
      await tester.pumpWidget(_collage([_pixel, _pixel, _pixel, _pixel]));

      final clips = tester
          .widgetList<ClipRRect>(
            find.descendant(
              of: find.byType(PlaylistCollage),
              matching: find.byType(ClipRRect),
            ),
          )
          .map((clip) => clip.borderRadius)
          .toList();
      // The collage itself (8), then the 4 tiles (2).
      expect(clips, [
        BorderRadius.circular(8),
        for (var i = 0; i < 4; i++) BorderRadius.circular(2),
      ]);
    });

    testWidgets('the page color lies over the pictures at 10 percent', (
      tester,
    ) async {
      await tester.pumpWidget(_collage([_pixel, _pixel, _pixel, _pixel]));

      final overlay = tester.widget<ColoredBox>(
        find
            .descendant(
              of: find.byType(PlaylistCollage),
              matching: find.byType(ColoredBox),
            )
            .last,
      );
      expect(overlay.color, AppColors.backgroundPage.withValues(alpha: 0.10));
      expect(
        tester.getRect(
          find
              .descendant(
                of: find.byType(PlaylistCollage),
                matching: find.byType(ColoredBox),
              )
              .last,
        ),
        const Rect.fromLTWH(0, 0, 80, 80),
      );
    });

    testWidgets('a tile with no cover shows the music note', (tester) async {
      await tester.pumpWidget(_collage([_pixel, null, _pixel]));

      // The second and the fourth tiles have no cover.
      expect(find.byType(Image), findsNWidgets(2));
      expect(find.byType(EventCoverPlaceholder), findsNWidgets(2));
      expect(
        tester.getRect(find.byType(EventCoverPlaceholder).first),
        const Rect.fromLTWH(41, 2, 37, 37),
      );
      // The note is 15 high (and 10 wide) on a tile of 37.
      expectSize(tester, iconNamed('music_note_13.svg').first, 10, 15);
    });

    testWidgets('no cover at all: 4 music notes', (tester) async {
      await tester.pumpWidget(_collage(const []));

      expect(find.byType(EventCoverPlaceholder), findsNWidgets(4));
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('only the first 4 covers are drawn', (tester) async {
      await tester.pumpWidget(_collage(List.filled(9, _pixel)));

      expect(find.byType(Image), findsNWidgets(4));
    });

    testWidgets('a cover that cannot be loaded is a music note', (
      tester,
    ) async {
      // Three bytes that are not a picture: the decoder refuses them.
      await tester.pumpWidget(_collage([MemoryImage(Uint8List(3))]));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      // The picture is still there, but it draws the note (and the 3 empty tiles too).
      expect(find.byType(EventCoverPlaceholder), findsNWidgets(4));
      expect(
        tester.getRect(find.byType(EventCoverPlaceholder).first),
        const Rect.fromLTWH(2, 2, 37, 37),
      );
      expectSize(tester, iconNamed('music_note_13.svg').first, 10, 15);
    });
  });
}
