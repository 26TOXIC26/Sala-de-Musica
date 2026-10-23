import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/profile/friends_only_card.dart';
import 'package:app/features/profile/profile_layer_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The numbers come from "Section - LEVEL 2: Friends-Only Information" of Figma
// (`1:1681`): 350 wide, the title row of 56 (the line under the title takes two
// lines), then the box. Figma has the recent rooms and the radar switch in the
// box: the app has no data for them, so its box holds the text of the layer.

const _bio = 'Crate-digging at my place on Sundays. Bring a record to swap.';

Widget _page({String bio = _bio}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 350, child: FriendsOnlyCard(bio: bio)),
      ),
    ),
  );
}

Finder get _card => find.byType(FriendsOnlyCard);

void main() {
  setUpAll(loadAppFonts);

  testWidgets('is 350 wide, with the title row of 56 and the text box at y 80 '
      '(16 + 56 + 8, like Figma)', (tester) async {
    await tester.pumpWidget(_page());

    expect(tester.getSize(_card).width, 350);
    final box = tester.getRect(find.byType(ProfileTextBox));
    expect(box.left, 16);
    expect(box.top, 80);
    expect(box.width, 318);
    expect(tester.getSize(_card).height, closeTo(80 + box.height + 16, 0.01));
  });

  testWidgets('the icon: users, soft green on a deep green square of 22.39 x '
      '28, in the middle of the row', (tester) async {
    await tester.pumpWidget(_page());

    final icon = tester.widget<SvgPicture>(
      find.descendant(of: _card, matching: find.byType(SvgPicture)).first,
    );
    expect(icon.bytesLoader.toString(), contains('users.svg'));
    expect(
      icon.colorFilter,
      const ColorFilter.mode(AppColors.textSuccessSoft, BlendMode.srcIn),
    );
    final square = tester.getRect(
      find
          .ancestor(of: find.byWidget(icon), matching: find.byType(SizedBox))
          .first,
    );
    // 16 + 14: a square of 28 in a row of 56.
    expect(square, const Rect.fromLTWH(16, 30, 22.39, 28));
    final decoration =
        tester
                .widget<DecoratedBox>(
                  find
                      .ancestor(
                        of: find.byWidget(icon),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration;
    expect(decoration.color, AppColors.surfaceSuccessDeep);
    expect(decoration.borderRadius, BorderRadius.circular(8));
  });

  testWidgets('the title, and its line on 2 lines: "Shared with confirmed '
      'mutual" and "connections"', (tester) async {
    await tester.pumpWidget(_page());

    final title = tester.getRect(find.text('Friends-Only Circle'));
    final line = tester.getRect(
      find.text('Shared with confirmed mutual connections'),
    );
    expect(title.left, closeTo(16 + 22.39 + 4, 0.01));
    expect(title.top, 16);
    expect(title.height, 20);
    expect(line.top, 36);
    // Two lines of 18.
    expect(line.height, 36);
    expect(line.left, title.left);
  });

  testWidgets('the pill Friends Only: deep green, a lock, soft green text, a '
      'light shadow, about 107 wide, at the right', (tester) async {
    await tester.pumpWidget(_page());

    final pill = tester.getRect(find.byType(LayerPill));
    expect(pill.right, 334);
    expect(pill.height, 20);
    expect(pill.width, closeTo(107, 2));
    // The middle of the title row (16 + 28).
    expect(pill.center.dy, 16 + 28);
    final decoration =
        tester
                .widget<DecoratedBox>(
                  find.descendant(
                    of: find.byType(LayerPill),
                    matching: find.byType(DecoratedBox),
                  ),
                )
                .decoration
            as BoxDecoration;
    expect(decoration.color, AppColors.surfaceSuccessDeep);
    expect(decoration.boxShadow, AppShadows.subtle);
    expect(find.text('Friends Only'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('Friends Only')).style!.color,
      AppColors.textSuccessSoft,
    );
    final lock = tester.widget<SvgPicture>(
      find.descendant(
        of: find.byType(LayerPill),
        matching: find.byType(SvgPicture),
      ),
    );
    expect(lock.bytesLoader.toString(), contains('lock_small.svg'));
  });

  testWidgets('the box holds the text of the layer', (tester) async {
    await tester.pumpWidget(_page());

    expect(
      find.descendant(
        of: find.byType(ProfileTextBox),
        matching: find.text(_bio),
      ),
      findsOneWidget,
    );
  });

  testWidgets('has no list of rooms and no radar switch: the app has no data '
      'for them', (tester) async {
    await tester.pumpWidget(_page());

    for (final text in const [
      'Recent Listening Rooms Attended',
      'Live Synced',
      'Nearby Proximity Radar',
      'Sunday Rooftop Session',
    ]) {
      expect(find.text(text), findsNothing, reason: text);
    }
    expect(find.byType(Switch), findsNothing);
  });

  testWidgets('a long text makes the box taller (nothing is cut)', (
    tester,
  ) async {
    await tester.pumpWidget(_page(bio: '$_bio $_bio $_bio $_bio'));

    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.byType(ProfileTextBox)).height,
      greaterThan(100),
    );
  });

  group('the row Friends (the way to the Friends page)', () {
    Widget withRow({VoidCallback? onOpen}) {
      return MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 350,
              child: FriendsOnlyCard(bio: _bio, onOpenFriends: onOpen),
            ),
          ),
        ),
      );
    }

    Finder row() =>
        find.ancestor(of: find.text('Friends'), matching: find.byType(InkWell));

    testWidgets('there is no row without a way to open the page', (
      tester,
    ) async {
      await tester.pumpWidget(withRow());

      expect(find.text('Friends'), findsNothing);
      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('the row has the name, a line that says what is behind it, '
        'the icon and an arrow', (tester) async {
      await tester.pumpWidget(withRow(onOpen: () {}));

      expect(find.text('Friends'), findsOneWidget);
      expect(
        find.text('Your friends, requests and people to add'),
        findsOneWidget,
      );
      final icons = tester
          .widgetList<SvgPicture>(
            find.descendant(of: row(), matching: find.byType(SvgPicture)),
          )
          .map((icon) => icon.bytesLoader.toString())
          .toList();
      expect(icons.first, contains('assets/icons/users_20.svg'));
      expect(icons.last, contains('assets/icons/chevron_right.svg'));
    });

    testWidgets('the row is the dark box of the other rows, 16 under the text '
        'box, with the same 8 inside', (tester) async {
      await tester.pumpWidget(withRow(onOpen: () {}));

      final text = tester.getRect(find.byType(ProfileTextBox));
      final box = tester.getRect(
        find.ancestor(of: row(), matching: find.byType(DecoratedBox)).first,
      );
      expect(box.left, 16);
      expect(box.width, 318);
      expect(box.top, text.bottom + 8);
      // 8 + the two lines of 16 + 8.
      expect(box.height, 48);
      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find
                        .ancestor(
                          of: row(),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(decoration.color, AppColors.surfaceTextField);
      expect(decoration.borderRadius, BorderRadius.circular(8));
      // The card ends 16 under the row.
      expect(tester.getSize(_card).height, closeTo(box.bottom + 16, 0.01));
    });

    testWidgets('a tap anywhere on the row opens the page', (tester) async {
      var taps = 0;
      await tester.pumpWidget(withRow(onOpen: () => taps++));

      await tester.tap(find.text('Friends'));
      await tester.tap(find.text('Your friends, requests and people to add'));
      await tester.tapAt(
        tester.getRect(row()).centerRight - const Offset(10, 0),
      );

      expect(taps, 3);
    });

    testWidgets('a screen reader finds one button that says what it opens', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(withRow(onOpen: () {}));

      expect(
        find.bySemanticsLabel(
          'Friends. Your friends, requests and people to add.',
        ),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(
          find.bySemanticsLabel(
            'Friends. Your friends, requests and people to add.',
          ),
        ),
        isSemantics(isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });
  });
}
