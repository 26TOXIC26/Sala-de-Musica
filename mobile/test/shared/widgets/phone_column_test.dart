import 'package:app/shared/widgets/phone_column.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Shows a box inside a PhoneColumn, in a window of the given size.
  /// Returns the size that the box got.
  Future<Size> boxSizeInWindow(WidgetTester tester, Size window) async {
    // Make the fake test window the size we want (1 pixel = 1 logical pixel).
    tester.view.physicalSize = window;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: PhoneColumn(child: SizedBox.expand(key: Key('box'))),
      ),
    );
    return tester.getSize(find.byKey(const Key('box')));
  }

  testWidgets('a wide window (a computer) gets a 390 px phone column', (
    tester,
  ) async {
    final size = await boxSizeInWindow(tester, const Size(1200, 800));

    expect(size, const Size(390, 800));
  });

  testWidgets('a narrow window (a phone) uses the whole width', (tester) async {
    final size = await boxSizeInWindow(tester, const Size(360, 800));

    expect(size, const Size(360, 800));
  });

  testWidgets('600 px is still a phone, 601 px is a computer', (tester) async {
    expect(
      await boxSizeInWindow(tester, const Size(600, 800)),
      const Size(600, 800),
    );
    expect(
      await boxSizeInWindow(tester, const Size(601, 800)),
      const Size(390, 800),
    );
  });
}
