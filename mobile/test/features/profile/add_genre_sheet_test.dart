import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/profile/add_genre_sheet.dart';
import 'package:app/shared/widgets/app_bottom_sheet.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The *Add genre* sheet of the Edit profile page (mini phase 2.10). Figma has no
// sheet for it, so the sheet uses the frame and the look of the Change password
// sheet: a field, 28 under it a big button. A user who writes a genre that is not
// in the suggestions uses it.

/// What the sheet gave back: `null` when it was closed, or the name.
String? _result;

/// `true` once the sheet is closed (so that `null` can be told from "still
/// open").
bool _closed = false;

/// Opens the sheet from a page with a button, in the window of Figma (390 x
/// 844).
Future<void> _open(
  WidgetTester tester, {
  List<String> existing = const ['Soul', 'Neo-Psychedelia'],
}) async {
  _result = null;
  _closed = false;
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () async {
                _result = await showAddGenreSheet(context, existing: existing);
                _closed = true;
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Finder get _sheet => find.byType(AddGenreSheet);
Finder get _box =>
    find.descendant(of: _sheet, matching: find.byType(TextField));
Finder get _button =>
    find.descendant(of: _sheet, matching: find.byType(PrimaryButton));

PrimaryButton _buttonWidget(WidgetTester tester) =>
    tester.widget<PrimaryButton>(_button);

/// The message under the field, or `null`.
String? _message(WidgetTester tester) {
  return tester
      .widget<AppTextField>(
        find.descendant(of: _sheet, matching: find.byType(AppTextField)),
      )
      .errorText;
}

void main() {
  setUpAll(loadAppFonts);

  group('opening', () {
    testWidgets('the sheet has the title Add genre, one field, and the big '
        'button', (tester) async {
      await _open(tester);

      expect(_sheet, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppBottomSheet),
          matching: find.text('Add genre'),
        ),
        findsNWidgets(2),
        reason: 'the title and the button',
      );
      expect(find.text('Genre name'), findsOneWidget);
      expect(_button, findsOneWidget);
      expect(find.widgetWithText(PrimaryButton, 'Add genre'), findsOneWidget);
    });

    testWidgets('the field has the hint Deep House, and the cursor is in it '
        '(the keyboard opens)', (tester) async {
      await _open(tester);

      final field = tester.widget<TextField>(_box);
      expect(field.decoration!.hintText, 'Deep House');
      expect(field.focusNode!.hasFocus, isTrue);
    });

    testWidgets('the sheet is 330 high at least, with 28 between the field '
        'and the button', (tester) async {
      await _open(tester);

      expect(tester.getSize(find.byType(AppBottomSheet)).height, 330);
      final field = tester.getRect(
        find.descendant(of: _sheet, matching: find.byType(AppTextField)),
      );
      final button = tester.getRect(_button);
      expect(button.top - field.bottom, 28);
      expect(button.height, 52);
    });

    testWidgets('the button is pale until there is a good name, and no message '
        'is shown for an empty field', (tester) async {
      await _open(tester);

      expect(_buttonWidget(tester).onPressed, isNull);
      expect(_message(tester), isNull);
    });
  });

  group('the name', () {
    testWidgets('a good name makes the button active', (tester) async {
      await _open(tester);

      await tester.enterText(_box, 'Deep House');
      await tester.pump();

      expect(_buttonWidget(tester).onPressed, isNotNull);
      expect(_message(tester), isNull);
    });

    testWidgets('only spaces: a message, and the button stays pale', (
      tester,
    ) async {
      await _open(tester);

      await tester.enterText(_box, '   ');
      await tester.pump();

      expect(_message(tester), 'Write a genre name.');
      expect(_buttonWidget(tester).onPressed, isNull);
    });

    testWidgets('31 characters: a message, and 30 are fine', (tester) async {
      await _open(tester);

      await tester.enterText(_box, 'x' * 31);
      await tester.pump();
      expect(_message(tester), 'Use 30 characters or fewer.');
      expect(_buttonWidget(tester).onPressed, isNull);

      await tester.enterText(_box, 'x' * 30);
      await tester.pump();
      expect(_message(tester), isNull);
      expect(_buttonWidget(tester).onPressed, isNotNull);
    });

    testWidgets('a genre that the user has: a message at once, whatever the '
        'case', (tester) async {
      await _open(tester);

      await tester.enterText(_box, 'soul');
      await tester.pump();

      expect(_message(tester), 'You already have this genre.');
      expect(_buttonWidget(tester).onPressed, isNull);

      await tester.enterText(_box, 'Souls');
      await tester.pump();
      expect(_message(tester), isNull);
    });

    testWidgets('the message goes away when the name is fixed', (tester) async {
      await _open(tester);
      await tester.enterText(_box, 'Soul');
      await tester.pump();
      expect(_message(tester), isNotNull);

      await tester.enterText(_box, 'Soul Jazz');
      await tester.pump();

      expect(_message(tester), isNull);
    });
  });

  group('closing', () {
    testWidgets('the button gives back the name without the spaces around it '
        'and closes the sheet', (tester) async {
      await _open(tester);
      await tester.enterText(_box, '  Deep House ');
      await tester.pump();

      await tester.tap(_button);
      await tester.pumpAndSettle();

      expect(_closed, isTrue);
      expect(_result, 'Deep House');
      expect(_sheet, findsNothing);
    });

    testWidgets('the done key does the same when the name is good', (
      tester,
    ) async {
      await _open(tester);
      await tester.enterText(_box, 'Trip Hop');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(_closed, isTrue);
      expect(_result, 'Trip Hop');
    });

    testWidgets('the done key with a name that is not good does nothing', (
      tester,
    ) async {
      await _open(tester);
      await tester.enterText(_box, 'Soul');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(_closed, isFalse);
      expect(_sheet, findsOneWidget);
    });

    testWidgets('the done key with nothing written does nothing', (
      tester,
    ) async {
      await _open(tester);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(_closed, isFalse);
    });

    testWidgets('the arrow that goes down closes the sheet with nothing', (
      tester,
    ) async {
      await _open(tester);
      await tester.enterText(_box, 'Deep House');
      await tester.pump();

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(_closed, isTrue);
      expect(_result, isNull);
    });

    testWidgets('a tap on the dimmed page closes the sheet with nothing', (
      tester,
    ) async {
      await _open(tester);

      await tester.tapAt(const Offset(195, 40));
      await tester.pumpAndSettle();

      expect(_closed, isTrue);
      expect(_result, isNull);
    });
  });

  group('the look', () {
    testWidgets('the sheet has the card color, like the other sheet', (
      tester,
    ) async {
      await _open(tester);

      final material = tester.widget<Material>(
        find
            .ancestor(
              of: find.byType(AppBottomSheet),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.color, AppColors.surfaceCard);
    });
  });
}
