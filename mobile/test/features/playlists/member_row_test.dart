import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/data/playlist.dart';
import 'package:app/features/playlists/member_row.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// One person on the Members page (mini phase 5.15). Figma *List row* (`17:52472`): a card with
// 16 inside, a round picture of 44, the name, a pill, and (for the owner, on the others) a
// round button of 32 with three dots; the menu (`17:50084`) under the row, 236 wide.

Widget _row({
  String name = 'Sara Chen',
  PlaylistRole role = PlaylistRole.editor,
  VoidCallback? onMore,
  bool menuOpen = false,
  VoidCallback? onChangeRole,
  VoidCallback? onRemove,
}) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: MemberRow(
        name: name,
        role: role,
        onMore: onMore,
        menuOpen: menuOpen,
        onChangeRole: onChangeRole,
        onRemove: onRemove,
      ),
    ),
  );
}

Finder get _card => find
    .descendant(of: find.byType(MemberRow), matching: find.byType(DecoratedBox))
    .first;

/// [child] inside a parent that has words of its own: a part without `container: true`
/// would be swallowed by it.
Widget _underParent(Widget child) => cardPage(
  SizedBox(
    width: 350,
    height: 300,
    child: Semantics(
      label: 'The page',
      child: Align(alignment: Alignment.topLeft, child: child),
    ),
  ),
);

int _childrenOf(SemanticsNode node) {
  var count = 0;
  node.visitChildren((child) {
    count++;
    return true;
  });
  return count;
}

void main() {
  setUpAll(loadAppFonts);

  group('the card', () {
    testWidgets('is as wide as the space and 76 high (16, 44, 16)', (
      tester,
    ) async {
      await tester.pumpWidget(_row());

      expect(
        tester.getRect(find.byType(MemberRow)),
        const Rect.fromLTWH(0, 0, 350, 76),
      );
    });

    testWidgets('has the card color and corners of 12', (tester) async {
      await tester.pumpWidget(_row());

      final decoration =
          tester.widget<DecoratedBox>(_card).decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(12));
    });

    testWidgets('the picture: 44, 16 from the left, in the middle', (
      tester,
    ) async {
      await tester.pumpWidget(_row());

      expect(
        tester.getRect(find.byType(AppAvatar)),
        const Rect.fromLTWH(16, 16, 44, 44),
      );
    });

    testWidgets(
      'the name: 12 after the picture, a line of 22, Inter Semi Bold 14',
      (tester) async {
        await tester.pumpWidget(_row());

        final name = tester.getRect(find.text('Sara Chen'));
        expect(name.left, 72);
        expect(name.height, 22);
        expect(name.center.dy, 38);
        final style = styleOf(tester, 'Sara Chen');
        expect(style.fontSize, 14);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.color, AppColors.textPrimary);
      },
    );

    testWidgets('a long name is cut with … on one line', (tester) async {
      final long = 'Maximilian ' * 12;
      await tester.pumpWidget(_row(name: long, onMore: () {}));

      final text = tester.widget<Text>(find.text(long));
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a long name stops 12 before the pill', (tester) async {
      final long = 'Maximilian ' * 12;
      await tester.pumpWidget(_row(name: long));

      final pill = find.ancestor(
        of: find.text('Editor'),
        matching: find.byType(DecoratedBox),
      );
      expect(
        tester.getRect(pill.first).left - tester.getRect(find.text(long)).right,
        12,
      );
    });
  });

  group('the pill of the role', () {
    testWidgets('Owner: the warning tint and the warning words', (
      tester,
    ) async {
      await tester.pumpWidget(_row(role: PlaylistRole.owner));

      expect(find.text('Owner'), findsOneWidget);
      expect(styleOf(tester, 'Owner').color, AppColors.statusWarning);
      expect(
        decorationAround(tester, find.text('Owner')).color,
        AppColors.surfaceWarningTint,
      );
    });

    testWidgets('Editor: the teal tint and the cyan words', (tester) async {
      await tester.pumpWidget(_row(role: PlaylistRole.editor));

      expect(styleOf(tester, 'Editor').color, AppColors.actionPrimary);
      expect(
        decorationAround(tester, find.text('Editor')).color,
        AppColors.surfaceTealTint,
      );
    });

    testWidgets('Viewer: the chip color and the soft words', (tester) async {
      await tester.pumpWidget(_row(role: PlaylistRole.viewer));

      expect(styleOf(tester, 'Viewer').color, AppColors.textSoft);
      expect(
        decorationAround(tester, find.text('Viewer')).color,
        AppColors.surfaceChip,
      );
    });

    testWidgets(
      'the pill ends 16 before the right edge when there are no dots, 12 before the dots with them',
      (tester) async {
        await tester.pumpWidget(_row());
        final pill = find.ancestor(
          of: find.text('Editor'),
          matching: find.byType(DecoratedBox),
        );
        expect(tester.getRect(pill.first).right, 334);

        await tester.pumpWidget(_row(onMore: () {}));
        expect(tester.getRect(pill.first).right, 334 - 32 - 12);
      },
    );
  });

  group('the three dots', () {
    testWidgets('are not there without onMore', (tester) async {
      await tester.pumpWidget(_row());

      expect(iconNamed('ellipsis_16.svg'), findsNothing);
    });

    testWidgets(
      'a round button of 32 at the right end, the raised color, an icon of 16',
      (tester) async {
        await tester.pumpWidget(_row(onMore: () {}));

        final icon = tester.getRect(iconNamed('ellipsis_16.svg'));
        expectSize(tester, iconNamed('ellipsis_16.svg'), 16, 16);
        expect(icon.center, const Offset(334 - 16, 38));
        expect(
          iconColor(tester, 'ellipsis_16.svg'),
          const ColorFilter.mode(AppColors.textPrimary, BlendMode.srcIn),
        );
        final button = find
            .ancestor(
              of: iconNamed('ellipsis_16.svg'),
              matching: find.byType(Material),
            )
            .first;
        expect(tester.widget<Material>(button).color, AppColors.surfaceRaised);
        expect(tester.widget<Material>(button).shape, const CircleBorder());
        expect(
          tester.getSize(
            find
                .ancestor(
                  of: iconNamed('ellipsis_16.svg'),
                  matching: find.byType(InkWell),
                )
                .first,
          ),
          const Size(32, 32),
        );
      },
    );

    testWidgets('a tap calls onMore', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_row(onMore: () => taps++));

      await tester.tap(iconNamed('ellipsis_16.svg'));

      expect(taps, 1);
    });

    testWidgets(
      'a screen reader gets a node of its own for the dots (32 x 32, nothing inside), also under a parent with words',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _underParent(
            MemberRow(
              name: 'Sara Chen',
              role: PlaylistRole.editor,
              onMore: () {},
            ),
          ),
        );

        final node = tester.getSemantics(
          find.bySemanticsLabel('More options for Sara Chen'),
        );
        expect(node.rect.size, const Size(32, 32));
        expect(_childrenOf(node), 0);
        handle.dispose();
      },
    );

    testWidgets(
      'a screen reader hears More options for the name, a button with a tap',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(_row(onMore: () {}));

        expect(
          tester.getSemantics(
            find.bySemanticsLabel('More options for Sara Chen'),
          ),
          isSemantics(
            label: 'More options for Sara Chen',
            isButton: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      },
    );
  });

  group('the menu', () {
    testWidgets('is not there while it is closed', (tester) async {
      await tester.pumpWidget(_row(onMore: () {}));

      expect(find.text('Make viewer'), findsNothing);
      expect(find.text('Remove from playlist'), findsNothing);
    });

    testWidgets('is closed when nobody says that it is open', (tester) async {
      await tester.pumpWidget(
        cardPage(
          Align(
            alignment: Alignment.topLeft,
            child: MemberRow(
              name: 'Sara Chen',
              role: PlaylistRole.editor,
              onMore: () {},
              onChangeRole: () {},
              onRemove: () {},
            ),
          ),
        ),
      );

      expect(find.text('Make viewer'), findsNothing);
      expect(find.text('Remove from playlist'), findsNothing);
    });

    testWidgets('opens 8 under the row, 236 wide, at the right edge', (
      tester,
    ) async {
      await tester.pumpWidget(_row(onMore: () {}, menuOpen: true));

      final menu = find.byWidgetPredicate(
        (widget) => widget is SizedBox && widget.width == 236,
      );
      expect(tester.getRect(menu).left, 350 - 236);
      expect(tester.getRect(menu).right, 350);
      expect(tester.getRect(menu).top, 76 + 8);
      // 8 + (12 + 18 + 12) + (12 + 18 + 12) + 8.
      expect(tester.getRect(menu).height, 100);
    });

    testWidgets(
      'the menu has the raised color, corners of 12 and the shadow of a card',
      (tester) async {
        await tester.pumpWidget(_row(onMore: () {}, menuOpen: true));

        final decoration = decorationAround(tester, find.text('Make viewer'));
        expect(decoration.color, AppColors.surfaceRaised);
        expect(decoration.borderRadius, BorderRadius.circular(12));
        expect(decoration.boxShadow, AppShadows.card);
      },
    );

    testWidgets(
      'an editor is offered Make viewer; a viewer is offered Make editor',
      (tester) async {
        await tester.pumpWidget(_row(onMore: () {}, menuOpen: true));
        expect(find.text('Make viewer'), findsOneWidget);
        expect(find.text('Make editor'), findsNothing);
        expect(iconNamed('headphones_16.svg'), findsOneWidget);
        expect(iconNamed('pencil_14.svg'), findsNothing);

        await tester.pumpWidget(
          _row(role: PlaylistRole.viewer, onMore: () {}, menuOpen: true),
        );
        expect(find.text('Make editor'), findsOneWidget);
        expect(find.text('Make viewer'), findsNothing);
        expect(iconNamed('headphones_16.svg'), findsNothing);
        expect(iconNamed('pencil_14.svg'), findsOneWidget);
      },
    );

    testWidgets(
      'the two lines: an icon of 16, 12 apart from the words, 12 inside; Remove is in the error color',
      (tester) async {
        await tester.pumpWidget(_row(onMore: () {}, menuOpen: true));

        final first = tester.getRect(find.text('Make viewer'));
        final second = tester.getRect(find.text('Remove from playlist'));
        expect(
          first.left - tester.getRect(iconNamed('headphones_16.svg')).right,
          12,
        );
        expect(
          second.left -
              tester.getRect(iconNamed('user_round_minus_16.svg')).right,
          12,
        );
        expect(second.top - first.top, 42);
        expect(styleOf(tester, 'Make viewer').color, AppColors.textPrimary);
        expect(
          styleOf(tester, 'Remove from playlist').color,
          AppColors.textError,
        );
        expect(styleOf(tester, 'Make viewer').fontSize, 12);
        expect(styleOf(tester, 'Make viewer').fontWeight, FontWeight.w400);
        expect(
          iconColor(tester, 'user_round_minus_16.svg'),
          const ColorFilter.mode(AppColors.textError, BlendMode.srcIn),
        );
        expect(
          iconColor(tester, 'headphones_16.svg'),
          const ColorFilter.mode(AppColors.textPrimary, BlendMode.srcIn),
        );
      },
    );

    testWidgets('a line splashes inside corners of 8', (tester) async {
      await tester.pumpWidget(_row(onMore: () {}, menuOpen: true));

      final lines = tester.widgetList<InkWell>(
        find.descendant(
          of: find.byType(MemberRow),
          matching: find.byType(InkWell),
        ),
      );
      // The dots, then the two lines.
      expect(lines.map((line) => line.borderRadius), [
        null,
        BorderRadius.circular(8),
        BorderRadius.circular(8),
      ]);
    });

    testWidgets(
      'each line is a node of its own for a screen reader (220 x 42, nothing inside), also under a parent with words',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _underParent(
            MemberRow(
              name: 'Sara Chen',
              role: PlaylistRole.editor,
              onMore: () {},
              menuOpen: true,
              onChangeRole: () {},
              onRemove: () {},
            ),
          ),
        );

        for (final label in ['Make viewer', 'Remove from playlist']) {
          final node = tester.getSemantics(find.bySemanticsLabel(label));
          expect(node.rect.size, const Size(220, 42), reason: label);
          expect(_childrenOf(node), 0, reason: label);
        }
        handle.dispose();
      },
    );

    testWidgets(
      'a line with no function is a node of its own too, also under a parent with words',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _underParent(
            MemberRow(
              name: 'Sara Chen',
              role: PlaylistRole.editor,
              onMore: () {},
              menuOpen: true,
            ),
          ),
        );

        for (final label in ['Make viewer', 'Remove from playlist']) {
          final node = tester.getSemantics(find.bySemanticsLabel(label));
          expect(node.rect.size, const Size(220, 42), reason: label);
        }
        handle.dispose();
      },
    );

    testWidgets('each line calls its own function', (tester) async {
      final taps = <String>[];
      await tester.pumpWidget(
        _row(
          onMore: () {},
          menuOpen: true,
          onChangeRole: () => taps.add('role'),
          onRemove: () => taps.add('remove'),
        ),
      );

      await tester.tap(find.text('Make viewer'));
      await tester.tap(find.text('Remove from playlist'));

      expect(taps, ['role', 'remove']);
    });

    testWidgets('with no functions a tap does nothing and does not break', (
      tester,
    ) async {
      await tester.pumpWidget(_row(onMore: () {}, menuOpen: true));

      await tester.tap(find.text('Make viewer'));
      await tester.tap(find.text('Remove from playlist'));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    testWidgets('a screen reader hears the two lines as buttons', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _row(
          onMore: () {},
          menuOpen: true,
          onChangeRole: () {},
          onRemove: () {},
        ),
      );

      for (final label in ['Make viewer', 'Remove from playlist']) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(label: label, isButton: true, hasTapAction: true),
          reason: label,
        );
      }
      handle.dispose();
    });
  });
}
