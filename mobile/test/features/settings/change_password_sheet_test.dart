import 'package:app/app/router/app_routes.dart';
import 'package:app/features/settings/change_password_sheet.dart';
import 'package:app/shared/widgets/app_bottom_sheet.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

Finder get _sheet => find.byType(ChangePasswordSheet);

Finder _inSheet(Finder finder) => find.descendant(of: _sheet, matching: finder);

Finder _box(int index) => _inSheet(find.byType(TextField)).at(index);
Finder _field(int index) => _inSheet(find.byType(AppTextField)).at(index);

PrimaryButton _button(WidgetTester tester) {
  return tester.widget<PrimaryButton>(_inSheet(find.byType(PrimaryButton)));
}

Future<void> _openSheet(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await pumpApp(tester, location: AppRoutes.settings, signedIn: true);
  await tester.tap(find.text('Change password'));
  await tester.pumpAndSettle();
}

Future<void> _fill(
  WidgetTester tester, {
  String current = 'OldSecret123',
  String password = 'NewSecret456',
  String? confirm,
}) async {
  await tester.enterText(_box(0), current);
  await tester.enterText(_box(1), password);
  await tester.enterText(_box(2), confirm ?? password);
  await tester.pump();
}

Future<void> _leave(WidgetTester tester, int index) async {
  await tester.tap(_box(index));
  await tester.pump();
  await tester.tap(_box((index + 1) % 3));
  await tester.pump();
}

void main() {
  setUpAll(loadAppFonts);

  group('opening', () {
    testWidgets('the row Change password of the Security card opens the sheet '
        'over the Settings page', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await pumpApp(tester, location: AppRoutes.settings, signedIn: true);
      expect(_sheet, findsNothing);

      await tester.tap(find.text('Change password'));
      await tester.pumpAndSettle();

      expect(_sheet, findsOneWidget);
      expect(find.text('Server address'), findsOneWidget);
    });

    testWidgets('the arrow closes the sheet, and the Settings page is back '
        'with no message', (tester) async {
      await _openSheet(tester);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(_sheet, findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a new opening starts with empty fields', (tester) async {
      await _openSheet(tester);
      await _fill(tester);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Change password'));
      await tester.pumpAndSettle();

      expect(tester.widget<TextField>(_box(0)).controller!.text, isEmpty);
      expect(tester.widget<TextField>(_box(1)).controller!.text, isEmpty);
      expect(tester.widget<TextField>(_box(2)).controller!.text, isEmpty);
    });
  });

  group('the look', () {
    testWidgets('the sheet is 644 high and starts 200 from the top', (
      tester,
    ) async {
      await _openSheet(tester);

      expect(
        tester.getRect(find.byType(AppBottomSheet)),
        const Rect.fromLTWH(0, 200, 390, 644),
      );
    });

    testWidgets('the top bar says Change password, with the arrow that goes '
        'down on the left and the profile button on the right', (tester) async {
      await _openSheet(tester);

      final bar = find.descendant(of: _sheet, matching: find.byType(AppTopBar));
      expect(tester.getRect(bar), const Rect.fromLTWH(0, 222, 390, 64));
      expect(
        find.descendant(of: bar, matching: find.text('Change password')),
        findsOneWidget,
      );
      expect(find.byTooltip('Close'), findsOneWidget);
      expect(
        tester.getRect(
          find.descendant(of: bar, matching: find.byTooltip('Profile')),
        ),
        const Rect.fromLTWH(326, 232, 44, 44),
      );
    });

    testWidgets('the 3 fields are 72, 96 and 72 high, 20 apart, with the '
        'labels and hints of Figma', (tester) async {
      await _openSheet(tester);

      expect(tester.getRect(_field(0)), const Rect.fromLTWH(20, 316, 350, 72));
      expect(tester.getRect(_field(1)), const Rect.fromLTWH(20, 408, 350, 96));
      expect(tester.getRect(_field(2)), const Rect.fromLTWH(20, 524, 350, 72));

      for (final text in const [
        'Current password',
        'New password',
        'Confirm new password',
        'Enter current password',
        'Create a password',
        'Re-enter new password',
        'At least 8 characters',
      ]) {
        expect(
          find.descendant(of: _sheet, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
      expect(
        tester.getTopLeft(_inSheet(find.text('Current password'))),
        const Offset(20, 316),
      );
      expect(
        tester.getTopLeft(_inSheet(find.text('At least 8 characters'))).dy,
        408 + 78,
      );
    });

    testWidgets('the 3 fields hide what is typed (each has the eye)', (
      tester,
    ) async {
      await _openSheet(tester);

      for (var i = 0; i < 3; i++) {
        expect(tester.widget<TextField>(_box(i)).obscureText, isTrue);
      }
      expect(find.bySemanticsLabel('Show password'), findsNWidgets(3));
    });

    testWidgets('the button Update password is 350 x 52, 28 under the last '
        'field', (tester) async {
      await _openSheet(tester);

      expect(
        tester.getRect(_inSheet(find.byType(PrimaryButton))),
        const Rect.fromLTWH(20, 624, 350, 52),
      );
      expect(_inSheet(find.text('Update password')), findsOneWidget);
    });

    testWidgets(
      'a message under a field pushes the fields below it down by 24, '
      'and the sheet keeps its height (there is room under the button)',
      (tester) async {
        await _openSheet(tester);

        await _leave(tester, 0);
        await tester.pump();

        expect(
          find.descendant(
            of: _sheet,
            matching: find.text('Write your current password.'),
          ),
          findsOneWidget,
        );
        expect(
          tester.getRect(find.byType(AppBottomSheet)),
          const Rect.fromLTWH(0, 200, 390, 644),
        );
        expect(tester.getTopLeft(_field(1)).dy, 408 + 24);
      },
    );
  });

  group('the checks', () {
    testWidgets('the button is pale at the start', (tester) async {
      await _openSheet(tester);

      expect(_button(tester).onPressed, isNull);
    });

    testWidgets(
      'it stays pale until the 3 values are fine, then it is active',
      (tester) async {
        await _openSheet(tester);

        await tester.enterText(_box(0), 'OldSecret123');
        await tester.pump();
        expect(
          _button(tester).onPressed,
          isNull,
          reason: 'only the current one',
        );

        await tester.enterText(_box(1), 'short');
        await tester.enterText(_box(2), 'short');
        await tester.pump();
        expect(
          _button(tester).onPressed,
          isNull,
          reason: 'the new password has 5 characters',
        );

        await tester.enterText(_box(1), 'NewSecret456');
        await tester.pump();
        expect(
          _button(tester).onPressed,
          isNull,
          reason: 'the second one is not the same',
        );

        await tester.enterText(_box(2), 'NewSecret456');
        await tester.pump();
        expect(_button(tester).onPressed, isNotNull);

        await tester.enterText(_box(0), '   ');
        await tester.pump();
        expect(
          _button(tester).onPressed,
          isNull,
          reason: 'the current one is only spaces',
        );
      },
    );

    testWidgets('8 characters are enough, 7 are not', (tester) async {
      await _openSheet(tester);

      await _fill(tester, password: '1234567');
      expect(_button(tester).onPressed, isNull);

      await _fill(tester, password: '12345678');
      expect(_button(tester).onPressed, isNotNull);
    });

    testWidgets('a field shows its message only after the user left it', (
      tester,
    ) async {
      await _openSheet(tester);
      Finder message(String text) =>
          find.descendant(of: _sheet, matching: find.text(text));

      expect(message('Write your current password.'), findsNothing);
      expect(message('Use at least 8 characters.'), findsNothing);
      expect(message('The passwords do not match.'), findsNothing);

      await tester.tap(_box(0));
      await tester.pump();
      expect(message('Write your current password.'), findsNothing);

      await _leave(tester, 0);
      expect(message('Write your current password.'), findsOneWidget);

      await tester.enterText(_box(1), 'short');
      await _leave(tester, 1);
      expect(message('Use at least 8 characters.'), findsOneWidget);
      expect(message('At least 8 characters'), findsNothing);

      await tester.enterText(_box(2), 'other');
      await _leave(tester, 2);
      expect(message('The passwords do not match.'), findsOneWidget);
    });

    testWidgets('a message goes away when the text is fixed', (tester) async {
      await _openSheet(tester);
      await tester.enterText(_box(1), 'short');
      await _leave(tester, 1);
      expect(
        find.descendant(
          of: _sheet,
          matching: find.text('Use at least 8 characters.'),
        ),
        findsOneWidget,
      );

      await tester.enterText(_box(1), 'long enough now');
      await tester.pump();

      expect(
        find.descendant(
          of: _sheet,
          matching: find.text('Use at least 8 characters.'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: _sheet,
          matching: find.text('At least 8 characters'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the second new password is compared with the first one as it '
        'is now (a change of the first one makes the second one wrong)', (
      tester,
    ) async {
      await _openSheet(tester);
      await _fill(tester);
      expect(_button(tester).onPressed, isNotNull);

      await tester.enterText(_box(1), 'NewSecret4567');
      await tester.pump();

      expect(_button(tester).onPressed, isNull);
    });
  });
}
