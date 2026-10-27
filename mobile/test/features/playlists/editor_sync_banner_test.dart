import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/core/realtime/socket_link.dart';
import 'package:app/features/playlists/editor_sync_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The bar *Real-time sync active* (mini phase 5.8): Figma `1:57`, 350 x 40: 8 inside, a
// box of 24 with a green pulse, 8, the words, and *Live* with a cyan dot on the right.

Widget _banner({String? text}) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: text == null
          ? const EditorSyncBanner()
          : EditorSyncBanner(text: text),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('EditorSyncBanner', () {
    testWidgets('is 350 x 40', (tester) async {
      await tester.pumpWidget(_banner());

      expect(
        tester.getRect(find.byType(EditorSyncBanner)),
        const Rect.fromLTWH(0, 0, 350, 40),
      );
    });

    testWidgets(
      'has the text field color, corners of 8 and a very light shadow',
      (tester) async {
        await tester.pumpWidget(_banner());

        final decoration = decorationAround(tester, find.text('Live'));
        expect(decoration.color, AppColors.surfaceTextField);
        expect(decoration.borderRadius, BorderRadius.circular(8));
        expect(decoration.boxShadow, AppShadows.subtle);
      },
    );

    testWidgets('the words of Figma, green, 32 from the left edge', (
      tester,
    ) async {
      await tester.pumpWidget(_banner());

      final words = tester.getRect(find.text('Real-time sync active'));
      expect(words.left, 40);
      expect(words.height, 18);
      final style = styleOf(tester, 'Real-time sync active');
      expect(style.color, AppColors.statusSuccess);
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.letterSpacing, 0.12);
    });

    testWidgets(
      'the pulse: a dot of 8 with a ring of 12 at 75 percent, in a box of '
      '24',
      (tester) async {
        await tester.pumpWidget(_banner());

        final dots = find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.statusSuccess,
        );
        expect(dots, findsNWidgets(2));
        final ring = tester.getRect(dots.at(0));
        final dot = tester.getRect(dots.at(1));
        expect(ring.size, const Size(12, 12));
        expect(dot.size, const Size(8, 8));
        expect(ring.center, dot.center);
        expect(dot.center, const Offset(8 + 12, 20));
        expect(
          tester
              .widget<Opacity>(
                find.ancestor(of: dots.at(0), matching: find.byType(Opacity)),
              )
              .opacity,
          0.75,
        );
      },
    );

    testWidgets('Live: a cyan dot of 8, 6 before the word, at the right edge', (
      tester,
    ) async {
      await tester.pumpWidget(_banner());

      final live = tester.getRect(find.text('Live'));
      expect(live.right, 342);
      expect(live.height, 16);
      final dot = tester.getRect(
        find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.actionPrimary,
        ),
      );
      expect(dot.size, const Size(8, 8));
      expect(live.left - dot.right, 6);
      final style = styleOf(tester, 'Live');
      expect(style.color, AppColors.textSoft);
      expect(style.height, closeTo(16 / 12, 0.0001));
      expect(style.letterSpacing, 0.24);
    });

    testWidgets('other words can be given, and a long text is cut', (
      tester,
    ) async {
      await tester.pumpWidget(_banner(text: 'Reconnecting… ' * 20));

      expect(tester.takeException(), isNull);
      final words = find.text('Reconnecting… ' * 20);
      expect(tester.widget<Text>(words).overflow, TextOverflow.ellipsis);
      expect(tester.getSize(words).height, 18);
      expect(tester.getRect(find.text('Live')).right, 342);
      // 8 between the words and the dot of Live.
      final dot = tester.getRect(
        find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.actionPrimary,
        ),
      );
      expect(dot.left - tester.getRect(words).right, 8);
    });

    testWidgets('the dots are round', (tester) async {
      await tester.pumpWidget(_banner());

      final shapes = tester
          .widgetList<DecoratedBox>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is DecoratedBox &&
                  (widget.decoration as BoxDecoration).shape == BoxShape.circle,
            ),
          )
          .length;
      expect(shapes, 3);
    });
  });

  group('the state of the live link (mini phase 5.13)', () {
    Widget bannerFor(RoomLinkStatus status) => cardPage(
      Align(
        alignment: Alignment.topLeft,
        child: EditorSyncBanner(status: status),
      ),
    );

    testWidgets('live is the state of Figma: green words and the Live badge', (
      tester,
    ) async {
      await tester.pumpWidget(bannerFor(RoomLinkStatus.live));

      expect(find.text('Real-time sync active'), findsOneWidget);
      expect(find.text('Live'), findsOneWidget);
      expect(
        styleOf(tester, 'Real-time sync active').color,
        AppColors.statusSuccess,
      );
    });

    testWidgets(
      'connecting: Connecting…, in the warning color, no Live badge',
      (tester) async {
        await tester.pumpWidget(bannerFor(RoomLinkStatus.connecting));

        expect(find.text('Connecting…'), findsOneWidget);
        expect(find.text('Real-time sync active'), findsNothing);
        expect(find.text('Live'), findsNothing);
        expect(styleOf(tester, 'Connecting…').color, AppColors.statusWarning);
      },
    );

    testWidgets(
      'reconnecting: Reconnecting…, in the warning color, no Live badge',
      (tester) async {
        await tester.pumpWidget(bannerFor(RoomLinkStatus.reconnecting));

        expect(find.text('Reconnecting…'), findsOneWidget);
        expect(find.text('Live'), findsNothing);
        expect(styleOf(tester, 'Reconnecting…').color, AppColors.statusWarning);
      },
    );

    testWidgets('the bar has the same size and place in every state', (
      tester,
    ) async {
      for (final status in RoomLinkStatus.values) {
        await tester.pumpWidget(bannerFor(status));

        expect(
          tester.getRect(find.byType(EditorSyncBanner)),
          const Rect.fromLTWH(0, 0, 350, 40),
          reason: '$status',
        );
        expect(
          tester.getRect(find.byType(Text).first).left,
          40,
          reason: '$status',
        );
      }
    });

    testWidgets('the pulse has the color of the words, in every state', (
      tester,
    ) async {
      for (final (status, color) in [
        (RoomLinkStatus.live, AppColors.statusSuccess),
        (RoomLinkStatus.connecting, AppColors.statusWarning),
        (RoomLinkStatus.reconnecting, AppColors.statusWarning),
      ]) {
        await tester.pumpWidget(bannerFor(status));

        final dots = tester
            .widgetList<DecoratedBox>(
              find.descendant(
                of: find.byType(EditorSyncBanner),
                matching: find.byType(DecoratedBox),
              ),
            )
            .map((box) => box.decoration)
            .whereType<BoxDecoration>()
            .where((d) => d.shape == BoxShape.circle)
            .map((d) => d.color)
            .toList();
        expect(dots.first, color, reason: '$status');
        expect(dots[1], color, reason: '$status');
      }
    });

    testWidgets('the bar is a node of its own for a screen reader (350 x 40)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(bannerFor(RoomLinkStatus.live));

      final node = tester.getSemantics(find.text('Real-time sync active'));
      expect(node.rect.size, const Size(350, 40));
      handle.dispose();
    });

    testWidgets('a parent with its own words does not swallow the bar', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        cardPage(
          SizedBox(
            width: 350,
            height: 200,
            child: Semantics(
              label: 'The page',
              child: const Column(
                children: [EditorSyncBanner(), SizedBox(height: 100)],
              ),
            ),
          ),
        ),
      );

      final node = tester.getSemantics(find.text('Real-time sync active'));
      expect(node.rect.size, const Size(350, 40));
      handle.dispose();
    });

    testWidgets('a screen reader is told when the state changes', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(bannerFor(RoomLinkStatus.live));

      final node = tester.getSemantics(find.text('Real-time sync active'));
      expect(node.flagsCollection.isLiveRegion, isTrue);
      handle.dispose();
    });

    testWidgets('given words win over the words of the state', (tester) async {
      await tester.pumpWidget(
        cardPage(
          const Align(
            alignment: Alignment.topLeft,
            child: EditorSyncBanner(
              status: RoomLinkStatus.connecting,
              text: 'Other words',
            ),
          ),
        ),
      );

      expect(find.text('Other words'), findsOneWidget);
      expect(find.text('Connecting…'), findsNothing);
    });
  });
}
