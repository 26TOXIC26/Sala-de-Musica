import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/player/room_context_bar.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The bar of the room under the header of the Now Playing page (Figma `1:1909`): 350 x
// 42, 4 inside; the dot of 12, the name, *Live Sync • 8 listeners*, and the faces (24
// round, 16 apart). The bar starts at (20, 20) here.

const _figmaRoom = NowPlayingRoom(
  name: 'Sunday Rooftop Session',
  status: 'Live Sync',
  listeners: 8,
  faces: ['AP', 'EZ', 'ML'],
  moreFaces: 5,
);

Future<void> _open(WidgetTester tester, NowPlayingRoom room) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 350, child: RoomContextBar(room: room)),
          ),
        ),
      ),
    ),
  );
}

/// The round faces, left to right.
List<DecoratedBox> _faces(WidgetTester tester) {
  final boxes = tester
      .widgetList<DecoratedBox>(find.byType(DecoratedBox))
      .where((box) {
        final decoration = box.decoration;
        return decoration is BoxDecoration &&
            decoration.shape == BoxShape.circle &&
            listEquals(decoration.boxShadow, AppShadows.faceRing);
      })
      .toList();
  return boxes;
}

Color _color(DecoratedBox box) => (box.decoration as BoxDecoration).color!;

void main() {
  setUpAll(loadAppFonts);

  group('the bar (Figma 1:1909)', () {
    testWidgets(
      '350 x 42, the text field color, corners of 12, a light shadow',
      (tester) async {
        await _open(tester, _figmaRoom);

        expect(
          tester.getRect(find.byType(RoomContextBar)),
          const Rect.fromLTWH(20, 20, 350, 42),
        );
        final bar = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(RoomContextBar),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final decoration = bar.decoration as BoxDecoration;
        expect(decoration.color, AppColors.surfaceTextField);
        expect(decoration.borderRadius, BorderRadius.circular(12));
        expect(decoration.boxShadow, AppShadows.subtle);
      },
    );

    testWidgets('the green dot is 12, 4 from the left, in the middle', (
      tester,
    ) async {
      await _open(tester, _figmaRoom);

      final dot = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color ==
                AppColors.statusSuccess,
      );
      expect(tester.getRect(dot), const Rect.fromLTWH(24, 35, 12, 12));
      expect(
        ((tester.widget<DecoratedBox>(dot).decoration) as BoxDecoration).shape,
        BoxShape.circle,
      );
    });

    testWidgets('the name: Inter Medium 12, a line of 16, 8 after the dot', (
      tester,
    ) async {
      await _open(tester, _figmaRoom);

      final rect = tester.getRect(find.text('Sunday Rooftop Session'));
      expect(rect.left, 44);
      expect(rect.height, 16);
      final style = tester
          .widget<Text>(find.text('Sunday Rooftop Session'))
          .style!;
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.letterSpacing, 0.24);
      expect(style.color, AppColors.textPrimary);
    });

    testWidgets('under it: Live Sync, a dot of 4, 8 listeners (soft, a line of '
        '18)', (tester) async {
      await _open(tester, _figmaRoom);

      final status = tester.getRect(find.text('Live Sync'));
      final listeners = tester.getRect(find.text('8 listeners'));
      // The line starts under the name (16 + 18 = 34, in the middle of 34).
      expect(status.left, 44);
      expect(status.height, 18);
      expect(
        status.top,
        tester.getRect(find.text('Sunday Rooftop Session')).bottom,
      );
      // 4 + dot of 4 + 4 between the two texts.
      expect(listeners.left - status.right, 12);
      for (final label in ['Live Sync', '8 listeners']) {
        final style = tester.widget<Text>(find.text(label)).style!;
        expect(style.fontSize, 12, reason: label);
        expect(style.fontWeight, FontWeight.w400, reason: label);
        expect(style.color, AppColors.textSoft, reason: label);
        expect(style.letterSpacing, 0.12, reason: label);
      }
      final dot = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color ==
                AppColors.surfaceRaised &&
            (widget.decoration as BoxDecoration).shape == BoxShape.circle &&
            (widget.decoration as BoxDecoration).boxShadow == null,
      );
      expect(tester.getSize(dot), const Size(4, 4));
      expect(tester.getRect(dot).center.dy, closeTo(status.center.dy, 0.01));
    });

    testWidgets('the 4 faces: 24 round, 16 apart, at the right with 4 of room, '
        'the last one says +5', (tester) async {
      await _open(tester, _figmaRoom);

      final faces = _faces(tester);
      expect(faces, hasLength(4));
      final rects = [
        for (final face in faces) tester.getRect(find.byWidget(face)),
      ];
      // Figma: x 4, 20, 36, 52 in a block of 76 that ends 4 before the edge.
      expect(rects.first.left, 20 + 350 - 4 - 72 - 0);
      for (var i = 0; i < 4; i++) {
        expect(rects[i].size, const Size(24, 24), reason: 'face $i');
        expect(rects[i].left - rects[0].left, i * 16.0, reason: 'face $i');
        expect(rects[i].top, 29, reason: 'face $i');
      }
      expect(rects.last.right, 20 + 350 - 4);
    });

    testWidgets('the colors and the letters of the faces', (tester) async {
      await _open(tester, _figmaRoom);

      final faces = _faces(tester);
      expect(
        [for (final face in faces) _color(face)],
        [
          AppColors.surfaceRaised,
          AppColors.statusWarning,
          AppColors.actionPrimary,
          AppColors.surfaceCard,
        ],
      );
      final letters = {
        'AP': AppColors.textPrimary,
        'EZ': AppColors.textOnPrimary,
        'ML': AppColors.textOnPrimary,
        '+5': AppColors.textSoft,
      };
      for (final entry in letters.entries) {
        final style = tester.widget<Text>(find.text(entry.key)).style!;
        expect(style.fontSize, 10, reason: entry.key);
        expect(style.color, entry.value, reason: entry.key);
      }
      // Each face has the ring that cuts it from the one under it.
      for (final face in faces) {
        expect(
          (face.decoration as BoxDecoration).boxShadow,
          AppShadows.faceRing,
        );
      }
    });
  });

  group('what is given', () {
    testWidgets('one listener says "1 listener"', (tester) async {
      await _open(
        tester,
        const NowPlayingRoom(name: 'Solo', status: 'Live Sync', listeners: 1),
      );

      expect(find.text('1 listener'), findsOneWidget);
      expect(find.text('1 listeners'), findsNothing);
    });

    testWidgets('no faces: no faces drawn, and no +N without a number', (
      tester,
    ) async {
      await _open(
        tester,
        const NowPlayingRoom(name: 'Solo', status: 'Live Sync', listeners: 2),
      );

      expect(_faces(tester), isEmpty);
      // The texts have all the room: down to the 4 inside the bar (no place kept for
      // faces).
      expect(
        tester
            .getRect(
              find.descendant(
                of: find.byType(RoomContextBar),
                matching: find.byType(Expanded),
              ),
            )
            .right,
        20 + 350 - 4,
      );
    });

    testWidgets('two faces and nobody more: 2 faces, no +N', (tester) async {
      await _open(
        tester,
        const NowPlayingRoom(
          name: 'Duo',
          status: 'Live Sync',
          listeners: 2,
          faces: ['AP', 'EZ'],
        ),
      );

      expect(_faces(tester), hasLength(2));
      expect(find.textContaining('+'), findsNothing);
    });

    testWidgets('only the first 3 faces are drawn', (tester) async {
      await _open(
        tester,
        const NowPlayingRoom(
          name: 'Crowd',
          status: 'Live Sync',
          listeners: 9,
          faces: ['AA', 'BB', 'CC', 'DD', 'EE'],
          moreFaces: 6,
        ),
      );

      expect(_faces(tester), hasLength(4));
      expect(find.text('DD'), findsNothing);
      expect(find.text('+6'), findsOneWidget);
    });

    testWidgets('a long name ends with "..." and the bar keeps its height', (
      tester,
    ) async {
      await _open(
        tester,
        const NowPlayingRoom(
          name: 'A very very very long name for a room of friends',
          status: 'Live Sync',
          listeners: 8,
          faces: ['AP', 'EZ', 'ML'],
          moreFaces: 5,
        ),
      );

      expect(tester.getSize(find.byType(RoomContextBar)), const Size(350, 42));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a screen reader hears one sentence, not the letters', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _open(tester, _figmaRoom);

    expect(
      find.bySemanticsLabel('Sunday Rooftop Session, Live Sync, 8 listeners'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('AP'), findsNothing);
    handle.dispose();
  });
}
