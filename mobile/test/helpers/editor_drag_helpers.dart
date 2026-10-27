import 'package:app/features/playlists/editor_track_row.dart';
import 'package:flutter_test/flutter_test.dart';

import 'events_card_helpers.dart';

// Helpers for the tests that drag a song of the editor by its handle.

/// The titles of the songs of the editor, from the top.
List<String> rowTitles(WidgetTester tester) => [
  for (final row in tester.widgetList<EditorTrackRow>(
    find.byType(EditorTrackRow),
  ))
    row.title,
];

/// The row of the song [title].
Finder rowOf(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(EditorTrackRow));

/// The handle of the row of the song [title].
Finder gripOf(String title) =>
    find.descendant(of: rowOf(title), matching: iconNamed('grip_13.svg'));

/// Holds the handle of the row [title], moves it down by [dy] pixels (up when negative) in
/// steps, and lets go. Then it waits for the save of the move (the call and its answer).
Future<void> dragRow(WidgetTester tester, String title, double dy) async {
  final gesture = await tester.startGesture(tester.getCenter(gripOf(title)));
  // The list takes 250 ms to lift the row; a finger is slower than that.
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
