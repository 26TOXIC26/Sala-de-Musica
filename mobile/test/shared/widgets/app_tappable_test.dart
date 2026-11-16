import 'package:app/app/theme/app_colors.dart';
import 'package:app/shared/widgets/app_tappable.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// A part of a page that acts as a button (bonus VI.1): a tap on a phone; on a
// computer also the hand cursor, the Tab key, Enter and Space, and a focus ring.

Future<void> _show(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            // Something before it, so the first Tab has somewhere to go.
            TextButton(onPressed: () {}, child: const Text('Before')),
            child,
          ],
        ),
      ),
    ),
  );
}

Widget _card({VoidCallback? onTap}) => AppTappable(
  onTap: onTap,
  borderRadius: BorderRadius.circular(12),
  child: const SizedBox(width: 200, height: 80, child: Text('Card')),
);

BoxDecoration? _ring(WidgetTester tester) {
  final box = tester.widget<DecoratedBox>(
    find.descendant(
      of: find.byType(AppTappable),
      matching: find.byType(DecoratedBox),
    ),
  );
  return box.decoration as BoxDecoration;
}

void main() {
  testWidgets('a tap runs onTap', (tester) async {
    var taps = 0;
    await _show(tester, _card(onTap: () => taps++));

    await tester.tap(find.text('Card'));

    expect(taps, 1);
  });

  testWidgets('the whole box counts, its empty parts too', (tester) async {
    var taps = 0;
    await _show(tester, _card(onTap: () => taps++));

    // The text is at the top left of the 200 x 80 box: tap its bottom right.
    final box = tester.getRect(find.byType(AppTappable));
    await tester.tapAt(box.bottomRight - const Offset(4, 4));

    expect(taps, 1);
  });

  testWidgets('the mouse shows the hand over it', (tester) async {
    await _show(tester, _card(onTap: () {}));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);

    await mouse.addPointer(location: tester.getCenter(find.text('Card')));
    await tester.pump();

    expect(
      RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
      SystemMouseCursors.click,
    );
  });

  testWidgets('the Tab key reaches it, Enter and Space press it, and the ring '
      'shows only while the keyboard is used', (tester) async {
    var taps = 0;
    await _show(tester, _card(onTap: () => taps++));
    expect(_ring(tester)?.border, isNull);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    expect(
      _ring(tester)?.border,
      Border.all(color: AppColors.actionPrimary, width: 2),
    );
    expect(_ring(tester)?.borderRadius, BorderRadius.circular(12));

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(taps, 2);

    // A touch puts the app back in touch mode: no ring any more.
    await tester.tap(find.text('Before'));
    await tester.pump();
    expect(_ring(tester)?.border, isNull);
  });

  testWidgets('the ring takes no room: the child keeps its size', (
    tester,
  ) async {
    await _show(tester, _card(onTap: () {}));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    expect(tester.getSize(find.byType(AppTappable)), const Size(200, 80));
  });

  testWidgets('without onTap it is only its child: no cursor, no focus, no '
      'tap', (tester) async {
    await _show(tester, _card());

    expect(
      find.descendant(
        of: find.byType(AppTappable),
        matching: find.byType(GestureDetector),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(AppTappable),
        matching: find.byType(FocusableActionDetector),
      ),
      findsNothing,
    );
  });
}
