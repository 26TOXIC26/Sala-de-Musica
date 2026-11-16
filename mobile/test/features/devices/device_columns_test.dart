import 'package:app/features/devices/device_columns.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The cards of the devices page in columns (bonus VI.1): dealt one by one, each
// column its own stack, so a tall card leaves no hole.

Widget _card(String name, double height) {
  return SizedBox(key: ValueKey(name), height: height);
}

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  required List<Widget> cards,
}) {
  return tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: DeviceColumns(minCardWidth: 100, children: cards),
        ),
      ),
    ),
  );
}

Rect _rect(WidgetTester tester, String name) =>
    tester.getRect(find.byKey(ValueKey(name)));

void main() {
  testWidgets('no cards: nothing', (tester) async {
    await _pump(tester, width: 400, cards: const []);

    expect(tester.getSize(find.byType(DeviceColumns)).height, 0);
  });

  testWidgets('a narrow space: one column, the cards 16 apart', (tester) async {
    await _pump(
      tester,
      width: 150,
      cards: [_card('a', 40), _card('b', 60), _card('c', 20)],
    );

    expect(_rect(tester, 'a'), const Rect.fromLTWH(0, 0, 150, 40));
    expect(_rect(tester, 'b'), const Rect.fromLTWH(0, 56, 150, 60));
    expect(_rect(tester, 'c'), const Rect.fromLTWH(0, 132, 150, 20));
  });

  testWidgets('a wide space: the cards go one by one into the columns, and '
      'the next one is 16 under the one of its column', (tester) async {
    // 3 columns of 100 and 2 gaps of 24: 348.
    await _pump(
      tester,
      width: 348,
      cards: [
        _card('a', 200),
        _card('b', 40),
        _card('c', 40),
        _card('d', 40),
        _card('e', 40),
      ],
    );

    expect(_rect(tester, 'a'), const Rect.fromLTWH(0, 0, 100, 200));
    expect(_rect(tester, 'b'), const Rect.fromLTWH(124, 0, 100, 40));
    expect(_rect(tester, 'c'), const Rect.fromLTWH(248, 0, 100, 40));
    // d is under a (a tall card), e under b: no hole under the short cards.
    expect(_rect(tester, 'd'), const Rect.fromLTWH(0, 216, 100, 40));
    expect(_rect(tester, 'e'), const Rect.fromLTWH(124, 56, 100, 40));
  });

  testWidgets('fewer cards than columns: the empty columns keep their width', (
    tester,
  ) async {
    await _pump(tester, width: 348, cards: [_card('a', 40)]);

    expect(_rect(tester, 'a'), const Rect.fromLTWH(0, 0, 100, 40));
  });
}
