import 'package:app/features/playlists/editor_track_row.dart';
import 'package:flutter_test/flutter_test.dart';

import 'events_card_helpers.dart';

List<String> rowTitles(WidgetTester tester) => [
  for (final row in tester.widgetList<EditorTrackRow>(
    find.byType(EditorTrackRow),
  ))
    row.title,
];

Finder rowOf(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(EditorTrackRow));

Finder gripOf(String title) =>
    find.descendant(of: rowOf(title), matching: iconNamed('grip_13.svg'));

Future<void> dragRow(WidgetTester tester, String title, double dy) async {
  final gesture = await tester.startGesture(tester.getCenter(gripOf(title)));
  await tester.pump(const Duration(milliseconds: 300));
  const steps = 8;
  for (var i = 0; i < steps; i++) {
    await gesture.moveBy(Offset(0, dy / steps));
    await tester.pump(const Duration(milliseconds: 30));
  }
  await tester.pump(const Duration(milliseconds: 100));
  await gesture.up();
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
}
