import 'package:app/app/theme/app_colors.dart';
import 'package:app/shared/widgets/pressable_surface.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// A box that answers to the mouse (lighter), to the finger (a little smaller while it is
// pressed) and to the keyboard (the teal ring), with short soft moves.

const _rest = Color(0xFF111111);
const _hover = Color(0xFF222222);
const _line = Color(0xFF333333);
const _hoverLine = Color(0xFF444444);

Widget _app({
  VoidCallback? onTap,
  BoxShape shape = BoxShape.rectangle,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Scaffold(
        body: Center(
          child: SizedBox(
            width: 120,
            height: 60,
            child: PressableSurface(
              onTap: onTap,
              shape: shape,
              color: _rest,
              hoverColor: _hover,
              borderColor: _line,
              hoverBorderColor: _hoverLine,
              child: const Center(child: Text('Tile')),
            ),
          ),
        ),
      ),
    ),
  );
}

Finder get _box => find.descendant(
  of: find.byType(PressableSurface),
  matching: find.byType(AnimatedContainer),
);

/// The look that is drawn now (half way, while the box changes), not the one it goes to.
BoxDecoration _look(WidgetTester tester) =>
    tester
            .widget<DecoratedBox>(
              find
                  .descendant(of: _box, matching: find.byType(DecoratedBox))
                  .first,
            )
            .decoration
        as BoxDecoration;

double _scale(WidgetTester tester) => tester
    .widget<AnimatedScale>(
      find.descendant(
        of: find.byType(PressableSurface),
        matching: find.byType(AnimatedScale),
      ),
    )
    .scale;

Future<TestGesture> _mouse(WidgetTester tester) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.addPointer(location: const Offset(1, 1));
  addTearDown(gesture.removePointer);
  await tester.pump();
  return gesture;
}

void main() {
  testWidgets('at rest: its color, its thin line and its corners of 16', (
    tester,
  ) async {
    await tester.pumpWidget(_app(onTap: () {}));

    final look = _look(tester);
    expect(look.color, _rest);
    expect(look.borderRadius, BorderRadius.circular(16));
    expect(look.border, Border.all(color: _line));
    expect(_scale(tester), 1);
  });

  testWidgets('under the mouse: the hover color and line, softly, and back', (
    tester,
  ) async {
    await tester.pumpWidget(_app(onTap: () {}));
    final gesture = await _mouse(tester);

    await gesture.moveTo(tester.getCenter(find.byType(PressableSurface)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    // Half way: not the rest color any more, not yet the hover color.
    expect(_look(tester).color, isNot(_rest));
    expect(_look(tester).color, isNot(_hover));
    await tester.pump(const Duration(milliseconds: 200));
    expect(_look(tester).color, _hover);
    expect(_look(tester).border, Border.all(color: _hoverLine));

    await gesture.moveTo(const Offset(1, 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(_look(tester).color, _rest);
    expect(_look(tester).border, Border.all(color: _line));
  });

  testWidgets('the mouse shows the hand over it', (tester) async {
    await tester.pumpWidget(_app(onTap: () {}));
    final gesture = await _mouse(tester);

    await gesture.moveTo(tester.getCenter(find.byType(PressableSurface)));
    await tester.pump();

    expect(
      RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
      SystemMouseCursors.click,
    );
  });

  testWidgets('while pressed it is a little smaller (97%), then it is back', (
    tester,
  ) async {
    await tester.pumpWidget(_app(onTap: () {}));

    final press = await tester.startGesture(
      tester.getCenter(find.byType(PressableSurface)),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(_scale(tester), 0.97);

    await press.up();
    await tester.pump(const Duration(milliseconds: 120));
    expect(_scale(tester), 1);
  });

  testWidgets('a tap calls onTap, once', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_app(onTap: () => taps++));

    await tester.tap(find.text('Tile'));

    expect(taps, 1);
  });

  testWidgets('the Tab key reaches it and Enter taps it', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_app(onTap: () => taps++));

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);

    expect(taps, 1);
  });

  testWidgets('with no onTap it is drawn, but it has no feedback', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    final gesture = await _mouse(tester);

    await gesture.moveTo(tester.getCenter(find.byType(PressableSurface)));
    await tester.pump(const Duration(milliseconds: 250));

    expect(_look(tester).color, _rest);
    expect(
      find.descendant(
        of: find.byType(PressableSurface),
        matching: find.byType(AnimatedScale),
      ),
      findsNothing,
    );
  });

  testWidgets('BoxShape.circle makes a round button', (tester) async {
    await tester.pumpWidget(_app(onTap: () {}, shape: BoxShape.circle));

    final look = _look(tester);
    expect(look.shape, BoxShape.circle);
    expect(look.borderRadius, isNull);
  });

  testWidgets('a phone that asks for fewer animations gets no move at all', (
    tester,
  ) async {
    await tester.pumpWidget(_app(onTap: () {}, disableAnimations: true));
    final gesture = await _mouse(tester);

    await gesture.moveTo(tester.getCenter(find.byType(PressableSurface)));
    // One frame, no time passed: the hover color is already there.
    await tester.pump();
    await tester.pump();
    expect(_look(tester).color, _hover);
    expect(tester.widget<AnimatedContainer>(_box).duration, Duration.zero);
  });

  testWidgets(
    'the defaults are the surface color and the thin line of the app',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PressableSurface(
              onTap: () {},
              child: const SizedBox(width: 50),
            ),
          ),
        ),
      );

      final look = _look(tester);
      expect(look.color, AppColors.surfaceChip);
      expect(look.border, Border.all(color: AppColors.borderSubtle));
    },
  );
}
