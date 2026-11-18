import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_button.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/secondary_button.dart';
import 'package:app/shared/widgets/social_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Make = Widget Function({
  required VoidCallback? onPressed,
  bool isLoading,
  WidgetStatesController? statesController,
});

final _buttons = <String, _Make>{
  'PrimaryButton large':
      ({required onPressed, isLoading = false, statesController}) =>
          PrimaryButton(
            label: 'Save',
            onPressed: onPressed,
            isLoading: isLoading,
            statesController: statesController,
          ),
  'PrimaryButton small':
      ({required onPressed, isLoading = false, statesController}) =>
          PrimaryButton(
            label: 'Save',
            size: AppButtonSize.small,
            onPressed: onPressed,
            isLoading: isLoading,
            statesController: statesController,
          ),
  'SecondaryButton chip':
      ({required onPressed, isLoading = false, statesController}) =>
          SecondaryButton(
            label: 'Save',
            onPressed: onPressed,
            isLoading: isLoading,
            statesController: statesController,
          ),
  'SecondaryButton outline':
      ({required onPressed, isLoading = false, statesController}) =>
          SecondaryButton(
            kind: SecondaryButtonKind.outline,
            label: 'Save',
            onPressed: onPressed,
            isLoading: isLoading,
            statesController: statesController,
          ),
  'SecondaryButton danger':
      ({required onPressed, isLoading = false, statesController}) =>
          SecondaryButton(
            kind: SecondaryButtonKind.danger,
            label: 'Save',
            onPressed: onPressed,
            isLoading: isLoading,
            statesController: statesController,
          ),
  'SecondaryButton card':
      ({required onPressed, isLoading = false, statesController}) =>
          SecondaryButton(
            kind: SecondaryButtonKind.card,
            label: 'Save',
            onPressed: onPressed,
            isLoading: isLoading,
            statesController: statesController,
          ),
  'SocialButton': ({required onPressed, isLoading = false, statesController}) =>
      SocialButton(
        provider: SocialProvider.google,
        onPressed: onPressed,
        isLoading: isLoading,
        statesController: statesController,
      ),
};

Widget _page(Widget button) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 350),
          child: button,
        ),
      ),
    ),
  );
}

String _labelOf(String name) => name == 'SocialButton' ? 'Google' : 'Save';

Finder _flutterButton() => find.byType(FilledButton);

double _opacityOf(WidgetTester tester) {
  return tester
      .widgetList<Opacity>(
        find.descendant(
          of: find.byType(MaterialApp),
          matching: find.byType(Opacity),
        ),
      )
      .first
      .opacity;
}

void main() {
  for (final entry in _buttons.entries) {
    final name = entry.key;
    final make = entry.value;
    final label = _labelOf(name);

    group(name, () {
      testWidgets('a tap calls onPressed once', (tester) async {
        var taps = 0;
        await tester.pumpWidget(_page(make(onPressed: () => taps++)));

        await tester.tap(find.text(label));

        expect(taps, 1);
      });

      testWidgets('without onPressed it is disabled: pale, and a tap does '
          'nothing', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(_page(make(onPressed: null)));

        await tester.tap(find.text(label), warnIfMissed: false);

        expect(tester.widget<FilledButton>(_flutterButton()).onPressed, isNull);
        expect(_opacityOf(tester), 0.4);
        expect(
          tester.getSemantics(_flutterButton()),
          isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
        );
        handle.dispose();
      });

      testWidgets('loading: a spinner, the same size, and a tap does nothing', (
        tester,
      ) async {
        var taps = 0;
        await tester.pumpWidget(_page(make(onPressed: () => taps++)));
        final normalSize = tester.getSize(_flutterButton());

        await tester.pumpWidget(
          _page(make(onPressed: () => taps++, isLoading: true)),
        );
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(tester.getSize(_flutterButton()), normalSize);
        expect(_opacityOf(tester), 1);

        await tester.tap(find.byType(CircularProgressIndicator));
        expect(taps, 0);

        final text = tester.widget<Opacity>(
          find
              .ancestor(of: find.text(label), matching: find.byType(Opacity))
              .first,
        );
        expect(text.opacity, 0);
        expect(text.alwaysIncludeSemantics, isTrue);
      });

      testWidgets('no spinner when it is not loading', (tester) async {
        await tester.pumpWidget(_page(make(onPressed: () {})));

        expect(find.byType(CircularProgressIndicator), findsNothing);
      });

      testWidgets('the veil: 12% when pressed or focused, 8% when hovered, '
          'nothing otherwise', (tester) async {
        await tester.pumpWidget(_page(make(onPressed: () {})));
        final style = tester.widget<FilledButton>(_flutterButton()).style!;
        final textColor = style.foregroundColor!.resolve({})!;
        final normal = style.backgroundColor!.resolve({})!;

        Color? color(WidgetState state) =>
            style.backgroundColor!.resolve({state});
        Color veil(double alpha) =>
            Color.alphaBlend(textColor.withValues(alpha: alpha), normal);

        expect(color(WidgetState.pressed), veil(0.12));
        expect(color(WidgetState.focused), veil(0.12));
        expect(color(WidgetState.hovered), veil(0.08));
        expect(color(WidgetState.disabled), normal);
        expect(style.overlayColor!.resolve({WidgetState.pressed})!.a, 0);
      });

      testWidgets('a finger on the button makes it "pressed": its color '
          'changes, and it comes back', (tester) async {
        final controller = WidgetStatesController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          _page(make(onPressed: () {}, statesController: controller)),
        );
        final style = tester.widget<FilledButton>(_flutterButton()).style!;
        final normal = style.backgroundColor!.resolve(controller.value);

        final finger = await tester.startGesture(
          tester.getCenter(_flutterButton()),
        );
        await tester.pump();

        expect(controller.value, contains(WidgetState.pressed));
        expect(style.backgroundColor!.resolve(controller.value), isNot(normal));

        await finger.up();
        await tester.pump();

        expect(controller.value, isNot(contains(WidgetState.pressed)));
        expect(style.backgroundColor!.resolve(controller.value), normal);
      });

      testWidgets('a states controller is given to the button (the style '
          'guide uses it to show "pressed")', (tester) async {
        final controller = WidgetStatesController({WidgetState.pressed});
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _page(make(onPressed: () {}, statesController: controller)),
        );

        expect(
          tester.widget<FilledButton>(_flutterButton()).statesController,
          same(controller),
        );
      });

      testWidgets('a text that is too long does not break the button', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(width: 80, child: make(onPressed: () {})),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
      });
    });
  }
}
