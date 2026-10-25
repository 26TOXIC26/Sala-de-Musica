import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/room_identity_section.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The first block of the Create Room form (mini phase 4.7). The numbers come from the
// Figma frame "Music Room — Create Room" (`1:1098`), block `1:1111`; the block of the
// covers (`1:1130`, 192 high) is not drawn, so the description follows the title.

Future<(TextEditingController, TextEditingController)> _open(
  WidgetTester tester, {
  VoidCallback? onChanged,
  String? titleProblem,
}) async {
  final title = TextEditingController();
  final description = TextEditingController();
  addTearDown(title.dispose);
  addTearDown(description.dispose);
  await tester.pumpWidget(
    cardPage(
      RoomIdentitySection(
        titleController: title,
        descriptionController: description,
        onChanged: onChanged,
        titleProblem: titleProblem,
      ),
    ),
  );
  return (title, description);
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the heading is 24 high: a cyan waveform of 15 x 16.7, 8, then '
      '"Room Identity"', (tester) async {
    await _open(tester);

    final icon = iconNamed('waveform_17.svg');
    expect(tester.getRect(icon).left, 0);
    expectSize(tester, icon, 15, 16.6667);
    expect(tester.getCenter(icon).dy, 12);
    expect(
      iconColor(tester, 'waveform_17.svg'),
      const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
    );
    final text = tester.getRect(find.text('Room Identity'));
    expect(text.left, closeTo(23, 0.001));
    expect(text.top, 0);
    expect(text.height, 24);
  });

  testWidgets('the heading is Plus Jakarta SemiBold 18 — 24 with a tracking of '
      '-0.45', (tester) async {
    await _open(tester);

    final style = tester.widget<Text>(find.text('Room Identity')).style!;
    expect(style.fontFamily, AppText.titleFont);
    expect(style.fontWeight, FontWeight.w600);
    expect(style.fontSize, 18);
    expect(style.height, closeTo(24 / 18, 0.001));
    expect(style.letterSpacing, -0.45);
    expect(style.color, AppColors.textPrimary);
  });

  testWidgets('the title: a label 16 under the heading, then the box of 48 '
      'at y 62', (tester) async {
    await _open(tester);

    final label = tester.getRect(find.text('Session Title'));
    expect(label.left, 2);
    expect(label.top, 40);
    expect(label.height, 16);
    final field = find.byType(AppTextField).first;
    expect(tester.getRect(field), const Rect.fromLTWH(0, 40, 350, 70));
    final box = tester.getRect(
      find.descendant(of: field, matching: find.byType(EditableText)),
    );
    expect(box.center.dy, 40 + 16 + 6 + 24);
  });

  testWidgets('the title box has the pencil on its right', (tester) async {
    await _open(tester);

    final pencil = iconNamed('pencil_14.svg');
    expect(pencil, findsOneWidget);
    expect(350 - tester.getRect(pencil).right, 14);
    // 15 from the top of the box.
    expect(tester.getRect(pencil).top, 40 + 16 + 6 + 15);
  });

  testWidgets('the description: 16 under the title, a label, then a box of 72 '
      '(two lines, 14 around)', (tester) async {
    await _open(tester);

    final label = tester.getRect(find.text('Atmosphere & Queue Etiquette'));
    expect(label.left, 2);
    // 40 + 70 + 16.
    expect(label.top, 126);
    expect(label.height, 16);
    final field = tester.getRect(find.byType(AppTextField).last);
    expect(field, const Rect.fromLTWH(0, 126, 350, 16 + 6 + 72));
  });

  testWidgets(
    'the section is 220 + 16 high without the covers: heading 24, 16, '
    'title 70, 16, description 94',
    (tester) async {
      await _open(tester);

      expect(
        tester.getSize(find.byType(RoomIdentitySection)).height,
        24 + 16 + 70 + 16 + 94,
      );
    },
  );

  testWidgets('the covers of Figma are not drawn: the backend has no picture '
      'for an event', (tester) async {
    await _open(tester);

    expect(find.text('Visual Persona & Sleeve'), findsNothing);
    expect(find.text('Upload Custom'), findsNothing);
    expect(find.text('Soul & Rhodes'), findsNothing);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('typing changes the controllers and calls onChanged', (
    tester,
  ) async {
    var changes = 0;
    final (title, description) = await _open(
      tester,
      onChanged: () => changes++,
    );

    await tester.enterText(find.byType(EditableText).first, 'Midnight Grooves');
    await tester.enterText(find.byType(EditableText).last, 'Soul all night');

    expect(title.text, 'Midnight Grooves');
    expect(description.text, 'Soul all night');
    expect(changes, 2);
  });

  testWidgets(
    'the title takes 200 letters at most (the limit of the backend)',
    (tester) async {
      final (title, _) = await _open(tester);

      await tester.enterText(find.byType(EditableText).first, 'x' * 250);

      expect(title.text.length, 200);
      expect(RoomIdentitySection.maxTitleLength, 200);
    },
  );

  testWidgets(
    'the description has no limit of letters and grows up to 6 lines',
    (tester) async {
      final (_, description) = await _open(tester);

      await tester.enterText(
        find.byType(EditableText).last,
        List.filled(12, 'a line').join('\n'),
      );
      await tester.pump();

      expect(description.text.split('\n'), hasLength(12));
      // 6 lines of 22 and 14 above and under.
      expect(
        tester.getRect(find.byType(AppTextField).last).height,
        16 + 6 + 6 * 22 + 28,
      );
    },
  );

  testWidgets('the hints say what to write', (tester) async {
    await _open(tester);

    expect(find.text('Name your room'), findsOneWidget);
    expect(
      find.text('The vibe of the night and the rules of the queue'),
      findsOneWidget,
    );
  });

  testWidgets('a screen reader hears the two labels', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester);

    expect(find.bySemanticsLabel('Session Title'), findsWidgets);
    expect(find.bySemanticsLabel('Atmosphere & Queue Etiquette'), findsWidgets);
    handle.dispose();
  });

  group('the problem of the title (4.10)', () {
    testWidgets('no problem: no message under the title', (tester) async {
      await _open(tester);

      final field = tester.widget<AppTextField>(
        find.byType(AppTextField).first,
      );
      expect(field.errorText, isNull);
      expect(find.text('Give your room a name.'), findsNothing);
    });

    testWidgets('a problem shows under the title box, in the error color, and '
        'only for the title', (tester) async {
      await _open(tester, titleProblem: 'Give your room a name.');

      final fields = tester
          .widgetList<AppTextField>(find.byType(AppTextField))
          .toList();
      expect(fields[0].errorText, 'Give your room a name.');
      expect(fields[1].errorText, isNull);
      expect(
        styleOf(tester, 'Give your room a name.').color,
        AppColors.textError,
      );
    });
  });
}
