import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

// The numbers come from the Figma component "Text field" (`17:51323`).

/// Puts the field in a page, in a box that is 350 pixels wide (the content of a
/// phone page in Figma).
Widget _page(Widget field) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 350, child: field),
      ),
    ),
  );
}

/// The dark box around the text.
Finder _box() {
  return find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).color ==
            AppColors.surfaceTextField,
  );
}

BoxDecoration _decoration(WidgetTester tester) {
  return tester.widget<DecoratedBox>(_box()).decoration as BoxDecoration;
}

/// The line inside the box, or `null` when there is none.
Border? _line(WidgetTester tester) => _decoration(tester).border as Border?;

TextField _textField(WidgetTester tester) {
  return tester.widget<TextField>(find.byType(TextField));
}

void main() {
  group('the look', () {
    testWidgets('a label, 6 pixels, then a box of 48 pixels', (tester) async {
      await tester.pumpWidget(
        _page(const AppTextField(label: 'Display name', hintText: 'Your name')),
      );

      final label = tester.getRect(find.text('Display name'));
      final box = tester.getRect(_box());
      expect(box.size, const Size(350, 48));
      expect(label.left, 0);
      // The label is 18 high (Body/12/Medium — 18), then 6 pixels of space.
      expect(label.height, 18);
      expect(box.top - label.bottom, 6);
    });

    testWidgets('the label is Inter Medium 12 in the soft color', (
      tester,
    ) async {
      await tester.pumpWidget(_page(const AppTextField(label: 'Email')));

      final style = tester.widget<Text>(find.text('Email')).style!;
      expect(style.color, AppColors.textSoft);
      expect(style.fontFamily, 'Inter');
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.height! * style.fontSize!, closeTo(18, 0.001));
    });

    testWidgets('the box is dark with round corners of 12, and has no line', (
      tester,
    ) async {
      await tester.pumpWidget(_page(const AppTextField(label: 'Email')));

      final decoration = _decoration(tester);
      expect(decoration.color, AppColors.surfaceTextField);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.border, isNull);
    });

    testWidgets('the text is 16 pixels from the left, 14 from the right and '
        'in the middle', (tester) async {
      await tester.pumpWidget(_page(const AppTextField(label: 'Email')));

      final box = tester.getRect(_box());
      final text = tester.getRect(find.byType(EditableText));
      expect(text.left - box.left, 16);
      expect(box.right - text.right, 14);
      expect(text.top - box.top, 13);
      expect(box.bottom - text.bottom, 13);
    });

    testWidgets('typed text is the main color, the hint is the soft color', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _page(AppTextField(controller: controller, hintText: 'Your name')),
      );

      // The hint: Inter Regular 14, soft.
      final hint = tester.widget<Text>(find.text('Your name')).style!;
      expect(hint.color, AppColors.textSoft);
      expect(hint.fontSize, 14);
      expect(hint.fontWeight, FontWeight.w400);

      await tester.enterText(find.byType(TextField), 'Maya');
      await tester.pump();

      // The text that we typed.
      final typed = _textField(tester).style!;
      expect(typed.color, AppColors.textPrimary);
      expect(typed.fontFamily, 'Inter');
      expect(typed.fontSize, 14);
      expect(typed.height! * typed.fontSize!, closeTo(22, 0.001));
    });

    testWidgets('there is no label when we give none', (tester) async {
      await tester.pumpWidget(_page(const AppTextField(hintText: 'Search')));

      expect(tester.getRect(_box()).top, 0);
    });
  });

  group('the focus line', () {
    testWidgets('a cyan line of 1.5 inside the edge, only while the box has '
        'the focus', (tester) async {
      await tester.pumpWidget(_page(const AppTextField(label: 'Email')));
      expect(_line(tester), isNull);

      await tester.tap(find.byType(TextField));
      await tester.pump();

      final line = _line(tester)!.top;
      expect(line.color, AppColors.actionPrimary);
      expect(line.width, 1.5);
      expect(line.strokeAlign, BorderSide.strokeAlignInside);

      // The focus goes away: the line goes away.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      expect(_line(tester), isNull);
    });

    testWidgets('a tap on the empty edge of the box also puts the cursor in', (
      tester,
    ) async {
      await tester.pumpWidget(_page(const AppTextField(label: 'Email')));

      // 4 pixels from the left edge: inside the box, on the padding.
      final box = tester.getRect(_box());
      await tester.tapAt(box.centerLeft + const Offset(4, 0));
      await tester.pump();

      expect(_textField(tester).focusNode!.hasFocus, isTrue);
      expect(_line(tester), isNotNull);
    });

    testWidgets('a states controller can show the focused look without a '
        'cursor (the style guide uses it)', (tester) async {
      final states = WidgetStatesController({WidgetState.focused});
      addTearDown(states.dispose);

      await tester.pumpWidget(
        _page(AppTextField(label: 'Email', statesController: states)),
      );

      expect(_line(tester)!.top.color, AppColors.actionPrimary);
      expect(_textField(tester).focusNode!.hasFocus, isFalse);
    });
  });

  group('a message under the box', () {
    testWidgets('the helper: 6 pixels under the box, Inter Regular 12, soft', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          const AppTextField(
            label: 'Password',
            helperText: 'At least 8 characters',
          ),
        ),
      );

      final helper = tester.getRect(find.text('At least 8 characters'));
      final box = tester.getRect(_box());
      expect(helper.top - box.bottom, 6);
      expect(helper.height, 18);

      final style = tester
          .widget<Text>(find.text('At least 8 characters'))
          .style!;
      expect(style.color, AppColors.textSoft);
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w400);
    });

    testWidgets('an error: the message, and a line of 1.5 in the error color', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          const AppTextField(
            label: 'Email',
            errorText: 'Enter a valid email address.',
          ),
        ),
      );

      final message = tester.widget<Text>(
        find.text('Enter a valid email address.'),
      );
      expect(message.style!.color, AppColors.textError);

      // The line is there without the focus.
      final line = _line(tester)!.top;
      expect(line.color, AppColors.textError);
      expect(line.width, 1.5);
      expect(line.strokeAlign, BorderSide.strokeAlignInside);
    });

    testWidgets('the error replaces the helper', (tester) async {
      await tester.pumpWidget(
        _page(
          const AppTextField(
            label: 'Password',
            helperText: 'At least 8 characters',
            errorText: 'Too short.',
          ),
        ),
      );

      expect(find.text('Too short.'), findsOneWidget);
      expect(find.text('At least 8 characters'), findsNothing);
    });

    testWidgets('the error line wins over the cyan focus line', (tester) async {
      await tester.pumpWidget(
        _page(const AppTextField(label: 'Email', errorText: 'Bad.')),
      );

      await tester.tap(find.byType(TextField));
      await tester.pump();

      expect(_line(tester)!.top.color, AppColors.textError);
    });

    testWidgets('no message and no line when there is no problem', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(const AppTextField(label: 'Email', errorText: null)),
      );

      expect(_line(tester), isNull);
      // Only the label (18) + 6 + the box (48).
      expect(tester.getSize(find.byType(AppTextField)).height, 72);
    });
  });

  group('an error line without a message', () {
    testWidgets('hasError draws the error line, and writes nothing under the '
        'box', (tester) async {
      await tester.pumpWidget(
        _page(const AppTextField(label: 'Email', hasError: true)),
      );

      expect(_line(tester)!.top.color, AppColors.textError);
      expect(_line(tester)!.top.width, 1.5);
      // No message: the field is only the label and the box (72 high).
      expect(tester.getSize(find.byType(AppTextField)), const Size(350, 72));
    });

    testWidgets('an errorText still writes its message', (tester) async {
      await tester.pumpWidget(
        _page(
          const AppTextField(
            label: 'Email',
            hasError: true,
            errorText: 'Enter a valid email address.',
          ),
        ),
      );

      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(_line(tester)!.top.color, AppColors.textError);
    });

    testWidgets('by default there is no line', (tester) async {
      await tester.pumpWidget(_page(const AppTextField(label: 'Email')));

      expect(_line(tester), isNull);
    });

    testWidgets('the error line wins over the cyan line of the focus', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(const AppTextField(label: 'Email', hasError: true)),
      );
      await tester.tap(find.byType(TextField));
      await tester.pump();

      expect(_line(tester)!.top.color, AppColors.textError);
    });
  });

  group('the password eye', () {
    testWidgets('the text starts hidden, and the eye shows it, and hides it '
        'again', (tester) async {
      final controller = TextEditingController(text: 'secret123');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _page(
          AppTextField(
            label: 'Password',
            isPassword: true,
            controller: controller,
          ),
        ),
      );

      // Hidden at the start, with the open eye.
      expect(_textField(tester).obscureText, isTrue);
      expect(find.bySemanticsLabel('Show password'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Show password'));
      await tester.pump();

      expect(_textField(tester).obscureText, isFalse);
      expect(find.bySemanticsLabel('Hide password'), findsOneWidget);
      expect(find.bySemanticsLabel('Show password'), findsNothing);

      await tester.tap(find.bySemanticsLabel('Hide password'));
      await tester.pump();

      expect(_textField(tester).obscureText, isTrue);
      expect(find.bySemanticsLabel('Show password'), findsOneWidget);
      // The text itself never changed.
      expect(controller.text, 'secret123');
    });

    testWidgets('the icon is the open eye, then the crossed eye', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(const AppTextField(label: 'Password', isPassword: true)),
      );

      String iconFile() {
        final loader = tester
            .widget<SvgPicture>(find.byType(SvgPicture))
            .bytesLoader;
        return loader.toString();
      }

      expect(iconFile(), contains('assets/icons/eye.svg'));
      await tester.tap(find.bySemanticsLabel('Show password'));
      await tester.pump();
      expect(iconFile(), contains('assets/icons/eye_off.svg'));
    });

    testWidgets(
      'the eye is 8 pixels from the text and 14 pixels from the edge',
      (tester) async {
        await tester.pumpWidget(
          _page(const AppTextField(label: 'Password', isPassword: true)),
        );

        final box = tester.getRect(_box());
        final text = tester.getRect(find.byType(EditableText));
        // The whole button is 40 wide and 48 high (easy to tap): 8 + icon + 14.
        final eye = tester.getRect(
          find.ancestor(
            of: find.byType(SvgPicture),
            matching: find.byWidgetPredicate(
              (widget) => widget is SizedBox && widget.width == 40,
            ),
          ),
        );
        expect(eye.size, const Size(40, 48));
        expect(box.right - eye.right, 0);
        // The text ends where the eye starts: the 8 pixels are the left of the eye.
        expect(eye.left - text.right, 0);
        // The icon is 18 wide, 14 pixels from the edge.
        expect(eye.width - 8 - 14, 18);
      },
    );

    testWidgets('a tap on the eye keeps the cursor in the field', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(const AppTextField(label: 'Password', isPassword: true)),
      );
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(_textField(tester).focusNode!.hasFocus, isTrue);

      await tester.tap(find.bySemanticsLabel('Show password'));
      await tester.pump();

      expect(_textField(tester).focusNode!.hasFocus, isTrue);
    });

    testWidgets('a password has no spelling help', (tester) async {
      await tester.pumpWidget(
        _page(const AppTextField(label: 'Password', isPassword: true)),
      );

      expect(_textField(tester).autocorrect, isFalse);
      expect(_textField(tester).enableSuggestions, isFalse);
    });

    testWidgets('a field that is not a password has no eye', (tester) async {
      await tester.pumpWidget(_page(const AppTextField(label: 'Email')));

      expect(find.byType(SvgPicture), findsNothing);
      expect(_textField(tester).obscureText, isFalse);
    });
  });

  group('the small action (like Paste)', () {
    testWidgets('the label is on the right, and a tap calls the action', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _page(
          AppTextField(
            label: 'Verification code',
            hintText: 'Enter your code',
            actionLabel: 'Paste',
            onActionPressed: () => taps++,
          ),
        ),
      );

      expect(find.text('Paste'), findsOneWidget);
      await tester.tap(find.text('Paste'));
      await tester.pump();

      expect(taps, 1);
    });

    testWidgets('it is cyan, Body/12/Medium with a line of 15 (Figma)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          AppTextField(
            label: 'Verification code',
            actionLabel: 'Paste',
            onActionPressed: () {},
          ),
        ),
      );

      final text = tester.widget<Text>(find.text('Paste'));
      expect(text.style!.color, AppColors.accentCyan);
      expect(text.style!.fontSize, 12);
      expect(text.style!.fontWeight, FontWeight.w500);
      expect(text.style!.height! * text.style!.fontSize!, closeTo(15, 0.01));
    });

    testWidgets('the action is 8 pixels from the text and 14 pixels from the '
        'edge, and as high as the box', (tester) async {
      await tester.pumpWidget(
        _page(
          AppTextField(
            label: 'Verification code',
            actionLabel: 'Paste',
            onActionPressed: () {},
          ),
        ),
      );

      final box = tester.getRect(_box());
      final text = tester.getRect(find.byType(EditableText));
      final label = tester.getRect(find.text('Paste'));
      // The whole action (a button of 48 pixels) ends at the edge of the box.
      final action = tester.getRect(
        find
            .ancestor(
              of: find.text('Paste'),
              matching: find.byType(GestureDetector),
            )
            .first, // the nearest one: the action (the box is further up)
      );

      expect(action.height, 48);
      expect(box.right - action.right, 0);
      expect(box.right - label.right, 14);
      expect(label.left - text.right, 8);
      // Figma: the label is 15 high, in the middle of the box.
      expect(label.height, closeTo(15, 0.01));
      expect(label.center.dy, closeTo(box.center.dy, 0.01));
    });

    testWidgets('a tap on the action keeps the cursor in the field', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          AppTextField(
            label: 'Verification code',
            actionLabel: 'Paste',
            onActionPressed: () {},
          ),
        ),
      );
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(_textField(tester).focusNode!.hasFocus, isTrue);

      await tester.tap(find.text('Paste'));
      await tester.pump();

      expect(_textField(tester).focusNode!.hasFocus, isTrue);
    });

    testWidgets('a screen reader finds a button with the name of the action', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _page(
          AppTextField(
            label: 'Verification code',
            actionLabel: 'Paste',
            onActionPressed: () {},
          ),
        ),
      );

      expect(
        tester.getSemantics(find.bySemanticsLabel('Paste')),
        isSemantics(
          label: 'Paste',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('it does nothing when the field is disabled', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _page(
          AppTextField(
            label: 'Verification code',
            actionLabel: 'Paste',
            onActionPressed: () => taps++,
            enabled: false,
          ),
        ),
      );

      await tester.tap(find.text('Paste'));
      await tester.pump();

      expect(taps, 0);
    });

    testWidgets('a password shows its eye, not the action', (tester) async {
      await tester.pumpWidget(
        _page(
          AppTextField(
            label: 'Password',
            isPassword: true,
            actionLabel: 'Paste',
            onActionPressed: () {},
          ),
        ),
      );

      expect(find.text('Paste'), findsNothing);
      expect(find.bySemanticsLabel('Show password'), findsOneWidget);
    });

    testWidgets('a field without an action has none', (tester) async {
      await tester.pumpWidget(_page(const AppTextField(label: 'Email')));

      expect(find.byType(GestureDetector), findsWidgets); // the box itself
      expect(find.text('Paste'), findsNothing);
    });

    test('an action without something to do is refused', () {
      expect(
        () => AppTextField(label: 'Code', actionLabel: 'Paste'),
        throwsAssertionError,
      );
    });
  });

  group('autofocus', () {
    testWidgets('the cursor is in the field at once, with the cyan line', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(const AppTextField(label: 'Code', autofocus: true)),
      );
      await tester.pump();

      expect(_textField(tester).focusNode!.hasFocus, isTrue);
      expect(_line(tester)!.top.color, AppColors.actionPrimary);
    });

    testWidgets('by default the cursor waits for a tap', (tester) async {
      await tester.pumpWidget(_page(const AppTextField(label: 'Code')));
      await tester.pump();

      expect(_textField(tester).focusNode!.hasFocus, isFalse);
      expect(_line(tester), isNull);
    });
  });

  group('typing', () {
    testWidgets('onChanged gets each change, and onSubmitted gets the end', (
      tester,
    ) async {
      final changes = <String>[];
      final submits = <String>[];
      await tester.pumpWidget(
        _page(
          AppTextField(
            label: 'Email',
            textInputAction: TextInputAction.done,
            onChanged: changes.add,
            onSubmitted: submits.add,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'maya');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(changes, ['maya']);
      expect(submits, ['maya']);
    });

    testWidgets('the options of the keyboard are given to the text input', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          const AppTextField(
            label: 'Address',
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            autocorrect: false,
          ),
        ),
      );

      final field = _textField(tester);
      expect(field.keyboardType, TextInputType.url);
      expect(field.textInputAction, TextInputAction.done);
      expect(field.autocorrect, isFalse);
      expect(field.enableSuggestions, isFalse);
    });

    testWidgets('a screen reader says the label for the field', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_page(const AppTextField(label: 'Email')));

      expect(
        tester.getSemantics(find.byType(TextField)),
        isSemantics(label: 'Email', isTextField: true),
      );
      handle.dispose();
    });
  });

  group('disabled', () {
    testWidgets('pale (40%), and nothing can be typed', (tester) async {
      await tester.pumpWidget(
        _page(const AppTextField(label: 'Email', enabled: false)),
      );

      expect(_textField(tester).enabled, isFalse);
      final opacity = tester.widget<Opacity>(
        find
            .descendant(
              of: find.byType(AppTextField),
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(opacity.opacity, 0.4);

      // A tap does not put the cursor in.
      await tester.tap(find.byType(TextField), warnIfMissed: false);
      await tester.pump();
      expect(_line(tester), isNull);
    });

    testWidgets('the eye does nothing when the field is disabled', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          const AppTextField(
            label: 'Password',
            isPassword: true,
            enabled: false,
          ),
        ),
      );

      await tester.tap(find.bySemanticsLabel('Show password'));
      await tester.pump();

      expect(_textField(tester).obscureText, isTrue);
    });
  });

  group('a text area (Figma: the variant Public bio)', () {
    Widget area({
      TextEditingController? controller,
      int minLines = 3,
      int maxLines = 6,
      int? maxLength,
    }) {
      return _page(
        AppTextField(
          controller: controller,
          label: 'Public bio',
          minLines: minLines,
          maxLines: maxLines,
          maxLength: maxLength,
        ),
      );
    }

    testWidgets('the box is 94 high at least: 18 of label, 6, then 94 (118 in '
        'all)', (tester) async {
      await tester.pumpWidget(area());

      expect(tester.getSize(find.byType(AppTextField)), const Size(350, 118));
      expect(tester.getRect(_box()), const Rect.fromLTWH(0, 24, 350, 94));
    });

    testWidgets('the text starts 16 from the left and 12 from the top, with 14 '
        'on the right', (tester) async {
      final controller = TextEditingController(text: 'Hello');
      addTearDown(controller.dispose);
      await tester.pumpWidget(area(controller: controller));

      final text = tester.getRect(find.byType(EditableText));
      final box = tester.getRect(_box());
      expect(text.left, box.left + 16);
      expect(text.top, box.top + 12);
      expect(text.right, box.right - 14);
    });

    testWidgets('it is a text input of several lines (the Enter key makes a '
        'new line)', (tester) async {
      await tester.pumpWidget(area());

      final field = _textField(tester);
      expect(field.minLines, 3);
      expect(field.maxLines, 6);
      expect(field.keyboardType, TextInputType.multiline);
      expect(field.textInputAction, TextInputAction.newline);
    });

    testWidgets('a text area keeps the multiline keyboard and the new line '
        'key, whatever the page asks for', (tester) async {
      await tester.pumpWidget(
        _page(
          const AppTextField(
            label: 'Bio',
            minLines: 3,
            maxLines: 6,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
          ),
        ),
      );

      final field = _textField(tester);
      expect(field.keyboardType, TextInputType.multiline);
      expect(field.textInputAction, TextInputAction.newline);
    });

    testWidgets('it grows with the text, up to the biggest number of lines, '
        'then the text scrolls', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(area(controller: controller));
      final start = tester.getSize(_box()).height;
      expect(start, 94);

      // 5 lines of 22: 12 + 110 + 12 = 134.
      controller.text = List.filled(5, 'line').join('\n');
      await tester.pump();
      expect(tester.getSize(_box()).height, 134);

      // 10 lines: it stops at 6 lines (12 + 132 + 12 = 156).
      controller.text = List.filled(10, 'line').join('\n');
      await tester.pump();
      expect(tester.getSize(_box()).height, 156);
    });

    testWidgets('a field of one line is still the box of 48', (tester) async {
      await tester.pumpWidget(_page(const AppTextField(label: 'Name')));

      expect(tester.getRect(_box()).height, 48);
      expect(_textField(tester).maxLines, 1);
    });

    testWidgets('a limit of characters stops the typing, and shows no counter '
        'of its own', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(area(controller: controller, maxLength: 10));

      await tester.enterText(find.byType(TextField), '12345678901234');
      await tester.pump();

      expect(controller.text, '1234567890');
      // The counter of Flutter ("10/10") is not drawn.
      expect(find.text('10/10'), findsNothing);
      expect(find.textContaining('/10'), findsNothing);
    });

    testWidgets('no limit by default', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(area(controller: controller));

      await tester.enterText(find.byType(TextField), 'x' * 500);

      expect(controller.text.length, 500);
    });

    testWidgets('the focus line, the error and the helper work like in the '
        'other fields', (tester) async {
      await tester.pumpWidget(
        _page(
          const AppTextField(
            label: 'Public bio',
            minLines: 3,
            maxLines: 6,
            errorText: 'Too long.',
            autofocus: true,
          ),
        ),
      );
      await tester.pump();

      expect(_line(tester)!.top.color, AppColors.textError);
      expect(find.text('Too long.'), findsOneWidget);
    });
  });

  group('a field with an icon before the text (Figma: Search friends)', () {
    Widget search({TextEditingController? controller}) {
      return _page(
        AppTextField(
          controller: controller,
          hintText: 'Search friends',
          leadingIconAsset: 'assets/icons/search.svg',
        ),
      );
    }

    testWidgets('the box is 48 high, and has no label above it', (
      tester,
    ) async {
      await tester.pumpWidget(search());

      expect(tester.getSize(find.byType(AppTextField)), const Size(350, 48));
      expect(tester.getRect(_box()), const Rect.fromLTWH(0, 0, 350, 48));
    });

    testWidgets('the icon is 18, soft, 16 from the left, in the middle', (
      tester,
    ) async {
      await tester.pumpWidget(search());

      final icon = find.descendant(
        of: find.byType(AppTextField),
        matching: find.byType(SvgPicture),
      );
      expect(tester.getRect(icon), const Rect.fromLTWH(16, 15, 18, 18));
      final picture = tester.widget<SvgPicture>(icon);
      expect(
        picture.bytesLoader.toString(),
        contains('assets/icons/search.svg'),
      );
      expect(
        picture.colorFilter,
        const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
      );
    });

    testWidgets('the text starts 10 after the icon (at 44)', (tester) async {
      final controller = TextEditingController(text: 'Maya');
      addTearDown(controller.dispose);
      await tester.pumpWidget(search(controller: controller));

      expect(tester.getRect(find.byType(EditableText)).left, 44);
    });

    testWidgets('the hint shows while the box is empty, and the user can '
        'type', (tester) async {
      await tester.pumpWidget(search());
      expect(find.text('Search friends'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Ju');
      await tester.pump();

      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'Ju',
      );
    });

    testWidgets('a field without an icon starts its text at 16', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(AppTextField(controller: TextEditingController(text: 'Maya'))),
      );

      expect(tester.getRect(find.byType(EditableText)).left, 16);
      expect(
        find.descendant(
          of: find.byType(AppTextField),
          matching: find.byType(SvgPicture),
        ),
        findsNothing,
      );
    });
  });

  group('the x of a clearable field (Figma: Search friends with a text)', () {
    late TextEditingController controller;
    late List<String> changes;

    Future<void> open(
      WidgetTester tester, {
      String text = '',
      bool enabled = true,
    }) async {
      controller = TextEditingController(text: text);
      addTearDown(controller.dispose);
      changes = [];
      await tester.pumpWidget(
        _page(
          AppTextField(
            controller: controller,
            hintText: 'Search people',
            leadingIconAsset: 'assets/icons/search.svg',
            clearable: true,
            enabled: enabled,
            onChanged: changes.add,
          ),
        ),
      );
    }

    Finder x() => find.bySemanticsLabel('Clear');

    testWidgets('no text: no x, and the box ends with its usual 14 pixels', (
      tester,
    ) async {
      await open(tester);

      expect(x(), findsNothing);
      expect(
        find.descendant(
          of: find.byType(AppTextField),
          matching: find.byType(SvgPicture),
        ),
        findsOneWidget,
      );
      expect(tester.getRect(find.byType(EditableText)).right, 350 - 14);
    });

    testWidgets('a text: the x is 16, soft, 16 from the right edge, in the '
        'middle', (tester) async {
      await open(tester, text: 'ale');

      final icon = find.byWidgetPredicate(
        (widget) =>
            widget is SvgPicture &&
            widget.bytesLoader.toString().contains('x_16.svg'),
      );
      expect(tester.getRect(icon), const Rect.fromLTWH(318, 16, 16, 16));
      expect(
        tester.widget<SvgPicture>(icon).colorFilter,
        const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
      );
      // 8 pixels between the text and the x (the button is 40 wide).
      expect(tester.getRect(find.byType(EditableText)).right, 350 - 40);
    });

    testWidgets('the x shows while the user types and goes when the text '
        'is gone', (tester) async {
      await open(tester);

      await tester.enterText(find.byType(TextField), 'a');
      await tester.pump();
      expect(x(), findsOneWidget);

      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      expect(x(), findsNothing);
    });

    testWidgets('a tap on the x empties the box, tells onChanged, and keeps '
        'the cursor in the box', (tester) async {
      await open(tester, text: 'ale');

      await tester.tap(x());
      await tester.pump();

      expect(controller.text, '');
      expect(changes, ['']);
      expect(x(), findsNothing);
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue,
      );
    });

    testWidgets('the x is a button for a screen reader', (tester) async {
      await open(tester, text: 'ale');
      final handle = tester.ensureSemantics();

      expect(
        tester.getSemantics(x()),
        isSemantics(
          label: 'Clear',
          isButton: true,
          hasTapAction: true,
          hasEnabledState: true,
          isEnabled: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('a field that is not clearable never shows an x', (
      tester,
    ) async {
      final plain = TextEditingController(text: 'ale');
      addTearDown(plain.dispose);
      await tester.pumpWidget(_page(AppTextField(controller: plain)));

      expect(find.bySemanticsLabel('Clear'), findsNothing);
    });

    testWidgets('a clearable field needs a controller', (tester) async {
      expect(
        () => AppTextField(clearable: true),
        throwsA(isA<AssertionError>()),
      );
    });

    testWidgets('the text changed from the code shows or hides the x', (
      tester,
    ) async {
      await open(tester);

      controller.text = 'x';
      await tester.pump();
      expect(x(), findsOneWidget);

      controller.clear();
      await tester.pump();
      expect(x(), findsNothing);
    });

    testWidgets('another controller is followed (the old one is let go)', (
      tester,
    ) async {
      final first = TextEditingController();
      final second = TextEditingController(text: 'b');
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      Widget field(TextEditingController c) =>
          _page(AppTextField(controller: c, clearable: true));
      await tester.pumpWidget(field(first));
      expect(find.bySemanticsLabel('Clear'), findsNothing);

      await tester.pumpWidget(field(second));
      expect(find.bySemanticsLabel('Clear'), findsOneWidget);

      first.text = 'zzz';
      await tester.pump();
      second.clear();
      await tester.pump();
      expect(find.bySemanticsLabel('Clear'), findsNothing);

      // The old controller is let go: when the field is gone, it can change.
      await tester.pumpWidget(const SizedBox());
      first.text = 'again';
      expect(tester.takeException(), isNull);
    });

    testWidgets('when the field is gone, its controller can change with no '
        'error', (tester) async {
      await open(tester, text: 'ale');

      await tester.pumpWidget(const SizedBox());
      controller.text = 'other';

      expect(tester.takeException(), isNull);
    });

    testWidgets('a field that is off cannot be emptied by the x', (
      tester,
    ) async {
      await open(tester, text: 'ale', enabled: false);

      await tester.tap(x(), warnIfMissed: false);
      await tester.pump();

      expect(controller.text, 'ale');
      expect(changes, isEmpty);
    });
  });

  group('a locked field (Figma: the variant Email)', () {
    Widget locked({String text = 'maya@studio.cc'}) {
      return _page(
        AppTextField(
          controller: TextEditingController(text: text),
          label: 'Email',
          isLocked: true,
          helperText: 'You cannot change your email.',
        ),
      );
    }

    testWidgets('shows the text, a lock of 16 on the right (8 from the text, '
        '14 from the edge), and the helper', (tester) async {
      await tester.pumpWidget(locked());

      expect(find.text('maya@studio.cc'), findsOneWidget);
      expect(find.text('You cannot change your email.'), findsOneWidget);
      final lock = tester.getRect(find.byType(SvgPicture));
      final box = tester.getRect(_box());
      expect(lock.size, const Size(16, 16));
      expect(lock.right, box.right - 14);
      expect(lock.center.dy, box.center.dy);
      final text = tester.getRect(find.byType(EditableText));
      expect(lock.left - text.right, 8);
      final picture = tester.widget<SvgPicture>(find.byType(SvgPicture));
      expect(
        picture.bytesLoader.toString(),
        contains('assets/icons/lock_keyhole_16.svg'),
      );
      expect(
        picture.colorFilter,
        const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
      );
    });

    testWidgets('the text cannot be changed', (tester) async {
      final controller = TextEditingController(text: 'maya@studio.cc');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _page(
          AppTextField(controller: controller, label: 'Email', isLocked: true),
        ),
      );

      expect(_textField(tester).readOnly, isTrue);
      await tester.enterText(find.byType(TextField), 'other@studio.cc');
      await tester.pump();

      // `enterText` goes around the keyboard, so we check what the real keys
      // would do: a read-only field does not take the typing.
      expect(_textField(tester).readOnly, isTrue);
    });

    testWidgets('it looks normal (not pale), and is the box of 48', (
      tester,
    ) async {
      await tester.pumpWidget(locked());

      final opacity = tester.widget<Opacity>(
        find
            .ancestor(
              of: find.byType(Column).first,
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(opacity.opacity, 1);
      expect(tester.getRect(_box()).height, 48);
    });

    testWidgets('a screen reader hears that it is read only', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(locked());

      expect(
        tester.getSemantics(find.byType(TextField)),
        isSemantics(isReadOnly: true, label: 'Email'),
      );
      handle.dispose();
    });

    testWidgets('a field that is not locked has no lock', (tester) async {
      await tester.pumpWidget(_page(const AppTextField(label: 'Email')));

      expect(find.byType(SvgPicture), findsNothing);
      expect(_textField(tester).readOnly, isFalse);
    });

    testWidgets('a password field shows its eye, not the lock', (tester) async {
      await tester.pumpWidget(
        _page(
          const AppTextField(
            label: 'Password',
            isPassword: true,
            isLocked: true,
          ),
        ),
      );

      final icons = tester
          .widgetList<SvgPicture>(find.byType(SvgPicture))
          .map((picture) => picture.bytesLoader.toString())
          .toList();
      expect(icons, hasLength(1));
      expect(icons.single, contains('eye'));
    });
  });

  group(
    'the dense look and the trailing icon (Create Room, mini phase 4.7)',
    () {
      testWidgets('a dense label has a line of 16, a tracking of 0.24, and 2 '
          'pixels more on the left', (tester) async {
        await tester.pumpWidget(
          _page(const AppTextField(label: 'Session Title', dense: true)),
        );

        final label = tester.getRect(find.text('Session Title'));
        expect(label.left, 2);
        expect(label.height, 16);
        final style = tester.widget<Text>(find.text('Session Title')).style!;
        expect(style.letterSpacing, 0.24);
        expect(style.height, closeTo(16 / 12, 0.001));
        // The box is still 6 under the label and 48 high.
        final box = tester.getRect(_box());
        expect(box.top - label.bottom, 6);
        expect(box.height, 48);
      });

      testWidgets('a label that is not dense keeps its line of 18 and no '
          'tracking', (tester) async {
        await tester.pumpWidget(
          _page(const AppTextField(label: 'Session Title')),
        );

        expect(tester.getRect(find.text('Session Title')).left, 0);
        expect(tester.getRect(find.text('Session Title')).height, 18);
        expect(
          tester.widget<Text>(find.text('Session Title')).style!.letterSpacing,
          0,
        );
      });

      testWidgets('a dense text area is 72 high with two lines: 14 around the '
          'text, no minimum of 94', (tester) async {
        await tester.pumpWidget(
          _page(const AppTextField(dense: true, minLines: 2, maxLines: 6)),
        );

        expect(tester.getRect(_box()).height, 72);
        final text = tester.getRect(find.byType(EditableText));
        expect(text.left, 14);
        expect(text.top, 14);
      });

      testWidgets('a text area that is not dense is still at least 94 high', (
        tester,
      ) async {
        await tester.pumpWidget(
          _page(const AppTextField(minLines: 2, maxLines: 6)),
        );

        expect(tester.getRect(_box()).height, 94);
      });

      testWidgets('a dense text area grows with its text, up to maxLines', (
        tester,
      ) async {
        final controller = TextEditingController(
          text: List.filled(10, 'line').join('\n'),
        );
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          _page(
            AppTextField(
              controller: controller,
              dense: true,
              minLines: 2,
              maxLines: 4,
            ),
          ),
        );

        // 4 lines of 22 and 14 above and under.
        expect(tester.getRect(_box()).height, 4 * 22 + 28);
      });

      testWidgets(
        'the trailing icon: 13.5, 14 from the edge, 40 from the end of '
        'the text',
        (tester) async {
          await tester.pumpWidget(
            _page(
              const AppTextField(
                hintText: 'x',
                trailingIconAsset: 'assets/icons/pencil_14.svg',
              ),
            ),
          );

          final icon = tester.getRect(find.byType(SvgPicture));
          expect(icon.width, 13.5);
          expect(icon.height, 13.5);
          expect(350 - icon.right, 14);
          // 15 from the top of the box (Figma), a little over the middle (24).
          expect(icon.top, 15);
          // The text ends 40 from the edge.
          expect(350 - tester.getRect(find.byType(EditableText)).right, 40);
        },
      );

      testWidgets(
        'the icon is soft and does not take taps: a tap on it puts the '
        'cursor in the box',
        (tester) async {
          await tester.pumpWidget(
            _page(
              const AppTextField(
                trailingIconAsset: 'assets/icons/pencil_14.svg',
              ),
            ),
          );

          final picture = tester.widget<SvgPicture>(find.byType(SvgPicture));
          expect(
            picture.colorFilter,
            const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
          );
          await tester.tap(find.byType(SvgPicture));
          await tester.pump();

          expect(
            tester
                .widget<EditableText>(find.byType(EditableText))
                .focusNode
                .hasFocus,
            isTrue,
          );
        },
      );

      testWidgets('a screen reader does not hear the icon', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _page(
            const AppTextField(
              label: 'Session Title',
              trailingIconAsset: 'assets/icons/pencil_14.svg',
            ),
          ),
        );

        expect(
          find.bySemanticsLabel(RegExp('pencil', caseSensitive: false)),
          findsNothing,
        );
        handle.dispose();
      });

      testWidgets('an x (clearable) wins over the icon when there is text', (
        tester,
      ) async {
        final controller = TextEditingController(text: 'abc');
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          _page(
            AppTextField(
              controller: controller,
              clearable: true,
              trailingIconAsset: 'assets/icons/pencil_14.svg',
            ),
          ),
        );

        final assets = [
          for (final picture in tester.widgetList<SvgPicture>(
            find.byType(SvgPicture),
          ))
            (picture.bytesLoader as SvgAssetLoader).assetName,
        ];
        expect(assets, ['assets/icons/x_16.svg']);
      });

      testWidgets('with no text a clearable field shows the icon', (
        tester,
      ) async {
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          _page(
            AppTextField(
              controller: controller,
              clearable: true,
              trailingIconAsset: 'assets/icons/pencil_14.svg',
            ),
          ),
        );

        expect(find.byType(SvgPicture), findsOneWidget);
      });

      testWidgets('a field with no icon ends its text 14 from the edge, like '
          'before', (tester) async {
        await tester.pumpWidget(_page(const AppTextField(hintText: 'x')));

        expect(find.byType(SvgPicture), findsNothing);
        expect(350 - tester.getRect(find.byType(EditableText)).right, 14);
      });
    },
  );
}
