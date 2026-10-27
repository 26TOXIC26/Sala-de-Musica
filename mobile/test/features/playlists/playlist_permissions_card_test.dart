import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/playlists/playlist_permissions_card.dart';
import 'package:app/shared/widgets/app_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The box of the two switches (mini phase 5.7): Figma `17:53530`, 350 wide: 16 inside, 20
// between the parts, a line of 1 between the two rows.

Widget _card({
  bool isPublic = true,
  bool onlyInvited = false,
  ValueChanged<bool>? onPublic,
  ValueChanged<bool>? onInvited,
}) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: PlaylistPermissionsCard(
        isPublic: isPublic,
        onlyInvitedCanEdit: onlyInvited,
        onPublicChanged: onPublic,
        onOnlyInvitedChanged: onInvited,
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('PlaylistPermissionsCard', () {
    testWidgets('is 350 x 161', (tester) async {
      await tester.pumpWidget(_card());

      expect(
        tester.getRect(find.byType(PlaylistPermissionsCard)),
        const Rect.fromLTWH(0, 0, 350, 161),
      );
    });

    testWidgets('has the text field color and corners of 12', (tester) async {
      await tester.pumpWidget(_card());

      final decoration = decorationAround(tester, find.text('Public playlist'));
      expect(decoration.color, AppColors.surfaceTextField);
      expect(decoration.borderRadius, BorderRadius.circular(12));
    });

    testWidgets('the two rows: 16 from the edges, 20 around the line', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      final first = tester.getRect(find.text('Public playlist'));
      final second = tester.getRect(find.text('Only invited people can edit'));
      expect(first.topLeft, const Offset(16, 16));
      // The first row is 44 high: 16 + 44 + 20 + 1 + 20 = 101.
      expect(second.topLeft, const Offset(16, 101));
      final switches = find.byType(AppSwitch);
      expect(
        tester.getRect(switches.at(0)),
        const Rect.fromLTWH(290, 26, 44, 24),
      );
      expect(
        tester.getRect(switches.at(1)),
        const Rect.fromLTWH(290, 111, 44, 24),
      );
    });

    testWidgets(
      'the line between the rows is 1 high, the raised color, 318 wide',
      (tester) async {
        await tester.pumpWidget(_card());

        final line = find.byWidgetPredicate(
          (widget) =>
              widget is ColoredBox && widget.color == AppColors.surfaceRaised,
        );
        expect(tester.getRect(line), const Rect.fromLTWH(16, 80, 318, 1));
      },
    );

    testWidgets('the words of Figma', (tester) async {
      await tester.pumpWidget(_card());

      expect(find.text('Public playlist'), findsOneWidget);
      expect(find.text('Everyone can find and listen.'), findsOneWidget);
      expect(find.text('Only invited people can edit'), findsOneWidget);
      expect(find.text('Everyone else can only listen.'), findsOneWidget);
    });

    testWidgets('each switch shows its own value', (tester) async {
      await tester.pumpWidget(_card(isPublic: true, onlyInvited: false));
      await tester.pumpAndSettle();

      Color track(int index) =>
          (tester
                      .widget<AnimatedContainer>(
                        find.descendant(
                          of: find.byType(AppSwitch).at(index),
                          matching: find.byType(AnimatedContainer),
                        ),
                      )
                      .decoration!
                  as BoxDecoration)
              .color!;
      expect(track(0), AppColors.actionPrimary);
      expect(track(1), AppColors.surfaceRaised);

      await tester.pumpWidget(_card(isPublic: false, onlyInvited: true));
      await tester.pumpAndSettle();
      expect(track(0), AppColors.surfaceRaised);
      expect(track(1), AppColors.actionPrimary);
    });

    testWidgets('a tap on a row tells which switch changed, and to what', (
      tester,
    ) async {
      final publics = <bool>[];
      final invited = <bool>[];
      await tester.pumpWidget(
        _card(
          isPublic: true,
          onlyInvited: false,
          onPublic: publics.add,
          onInvited: invited.add,
        ),
      );

      await tester.tap(find.text('Public playlist'));
      await tester.tap(find.text('Only invited people can edit'));

      expect(publics, [false]);
      expect(invited, [true]);
    });

    testWidgets('with no callback the rows do nothing', (tester) async {
      await tester.pumpWidget(_card());

      await tester.tap(find.text('Public playlist'));
      await tester.tap(find.text('Only invited people can edit'));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });
}
