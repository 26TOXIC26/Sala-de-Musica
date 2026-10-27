import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/features/playlists/editor_command_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The two big buttons (mini phase 5.8): Figma `1:209`, 350 x 48: *Collaborator Settings*
// (172.23 wide) and *Add Track* (169.77 wide), 8 apart, corners of 12.

Widget _bar({
  VoidCallback? onCollaborators,
  VoidCallback? onAddTrack,
  bool showAddTrack = true,
}) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: EditorCommandBar(
        onCollaborators: onCollaborators,
        onAddTrack: onAddTrack,
        showAddTrack: showAddTrack,
      ),
    ),
  );
}

Rect _button(WidgetTester tester, String label) {
  return tester.getRect(
    find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first,
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('EditorCommandBar', () {
    testWidgets('is 350 x 48', (tester) async {
      await tester.pumpWidget(_bar());

      expect(
        tester.getRect(find.byType(EditorCommandBar)),
        const Rect.fromLTWH(0, 0, 350, 48),
      );
    });

    testWidgets('the two buttons have the widths of Figma, 8 apart', (
      tester,
    ) async {
      await tester.pumpWidget(_bar());

      final left = _button(tester, 'Collaborator Settings');
      final right = _button(tester, 'Add Track');
      expect(left.left, 0);
      expect(left.width, closeTo(172.23, 0.01));
      expect(left.height, 48);
      expect(right.left - left.right, 8);
      expect(right.width, closeTo(169.77, 0.01));
      expect(right.right, 350);
    });

    testWidgets(
      'Collaborator Settings: the card color, the floating shadow, a group '
      'of 20 and white words',
      (tester) async {
        await tester.pumpWidget(_bar());

        final button = find
            .ancestor(
              of: find.text('Collaborator Settings'),
              matching: find.byType(Material),
            )
            .first;
        final material = tester.widget<Material>(button);
        expect(material.color, AppColors.surfaceCard);
        expect(material.borderRadius, BorderRadius.circular(12));
        expect(
          decorationAround(
            tester,
            find.text('Collaborator Settings'),
          ).boxShadow,
          AppShadows.floating,
        );
        expectSize(tester, iconNamed('group_20.svg'), 20, 20);
        final style = styleOf(tester, 'Collaborator Settings');
        expect(style.color, AppColors.textPrimary);
        expect(style.fontSize, 14);
        expect(style.fontWeight, FontWeight.w500);
        expect(style.height, closeTo(20 / 14, 0.0001));
        expect(style.letterSpacing, 0.14);
      },
    );

    testWidgets(
      'the content of the first button is in the middle, the icon 8 before '
      'the words',
      (tester) async {
        await tester.pumpWidget(_bar());

        final icon = tester.getRect(iconNamed('group_20.svg'));
        final words = tester.getRect(find.text('Collaborator Settings'));
        expect(words.left - icon.right, closeTo(8, 0.5));
        expect(icon.center.dy, closeTo(24, 0.01));
        expect((icon.left + words.right) / 2, closeTo(172.23 / 2, 1.5));
      },
    );

    testWidgets('Add Track: cyan, the glow, a plus of 11.7, dark words', (
      tester,
    ) async {
      await tester.pumpWidget(_bar());

      final material = tester.widget<Material>(
        find
            .ancestor(
              of: find.text('Add Track'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.color, AppColors.actionPrimary);
      expect(material.borderRadius, BorderRadius.circular(12));
      expect(
        decorationAround(tester, find.text('Add Track')).boxShadow,
        AppShadows.addTrackGlow,
      );
      expectSize(tester, iconNamed('plus_12.svg'), 11.6667, 11.6667);
      expect(
        iconColor(tester, 'plus_12.svg'),
        const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
      );
      final style = styleOf(tester, 'Add Track');
      expect(style.color, AppColors.textOnPrimary);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.height, closeTo(20 / 14, 0.0001));
      expect(style.letterSpacing, 0.14);
      // Figma: the plus at x 39.55 of the button, the words at x 59.22 (8 after it).
      final icon = tester.getRect(iconNamed('plus_12.svg'));
      final words = tester.getRect(find.text('Add Track'));
      expect(words.left - icon.right, closeTo(8, 0.01));
      expect(
        (icon.left + words.right) / 2,
        closeTo(_button(tester, 'Add Track').center.dx, 0.5),
      );
    });

    testWidgets('a narrow bar does not overflow: the content gets smaller', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(200, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(10),
              child: EditorCommandBar(
                onCollaborators: () {},
                onAddTrack: () {},
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Collaborator Settings'), findsOneWidget);
    });

    testWidgets('each button calls its own function; with none, a tap does '
        'nothing', (tester) async {
      final taps = <String>[];
      await tester.pumpWidget(
        _bar(
          onCollaborators: () => taps.add('collaborators'),
          onAddTrack: () => taps.add('add'),
        ),
      );

      await tester.tap(find.text('Collaborator Settings'));
      await tester.tap(find.text('Add Track'));
      expect(taps, ['collaborators', 'add']);

      await tester.pumpWidget(_bar());
      await tester.tap(find.text('Add Track'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('a bar made with no options has both buttons', (tester) async {
      await tester.pumpWidget(
        cardPage(
          const Align(alignment: Alignment.topLeft, child: EditorCommandBar()),
        ),
      );

      expect(find.text('Collaborator Settings'), findsOneWidget);
      expect(find.text('Add Track'), findsOneWidget);
    });

    testWidgets(
      'with showAddTrack off, Collaborator Settings has the whole row',
      (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          _bar(showAddTrack: false, onCollaborators: () => taps++),
        );

        expect(find.text('Add Track'), findsNothing);
        expect(iconNamed('plus_12.svg'), findsNothing);
        expect(
          _button(tester, 'Collaborator Settings'),
          const Rect.fromLTWH(0, 0, 350, 48),
        );
        expect(
          tester.getRect(find.byType(EditorCommandBar)),
          const Rect.fromLTWH(0, 0, 350, 48),
        );
        await tester.tap(find.text('Collaborator Settings'));
        expect(taps, 1);
      },
    );

    testWidgets('a screen reader hears two buttons with their names and taps', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_bar(onCollaborators: () {}, onAddTrack: () {}));

      for (final label in ['Collaborator Settings', 'Add Track']) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(
            label: label,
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
  });
}
