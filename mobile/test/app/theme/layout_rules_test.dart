import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The rule of the wide layouts (bonus VI.1): a page or a widget chooses its layout
// from the room that it has (a LayoutBuilder, `ResponsiveBuilder`), never from the
// width of the window. Inside the tabs a page is narrower than the window (the side
// bar takes a part), and the tests draw widgets in small boxes inside a bigger
// window: a widget that read the window would pick the wrong layout there.
//
// Only the frame of the app may read the window: `lib/app` (the tabs frame and the
// root of the app) and the way a sheet is shown (`app_bottom_sheet.dart`, and the
// notifications that use it). The height of the window may be read anywhere (a
// phone held sideways is short whatever the room of the page).
//
// This test reads every file of `lib/features` and `lib/shared` and looks for the
// width of the window.

/// What must not be written there, and why.
final _forbidden = <String, RegExp>{
  'the window size class (WindowSize.of)': RegExp(r'\bWindowSize\.of\('),
  'the width of the window': RegExp(
    r'MediaQuery\.(sizeOf\([^)]*\)|of\([^)]*\)\.size)\.width',
  ),
  'the width of the view': RegExp(r'\bView\.of\('),
};

/// The files that show a sheet: they choose between a bottom sheet and a window in
/// the middle of the screen from the size of the window.
const _allowed = {
  'lib/shared/widgets/app_bottom_sheet.dart',
  'lib/shared/widgets/notifications_sheet.dart',
};

/// The code of one line, without its `//` comment.
String _withoutComment(String line) =>
    line.replaceFirst(RegExp(r'(^|\s)//.*$'), '');

void main() {
  test('pages and widgets never choose their layout from the window width', () {
    final problems = <String>[];

    for (final folder in ['lib/features', 'lib/shared']) {
      for (final entity in Directory(folder).listSync(recursive: true)) {
        if (entity is! File) continue;
        final path = entity.path.replaceAll('\\', '/');
        if (!path.endsWith('.dart') || _allowed.contains(path)) continue;

        final lines = entity.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final code = _withoutComment(lines[i]);
          for (final rule in _forbidden.entries) {
            if (rule.value.hasMatch(code)) {
              problems.add('$path:${i + 1}  ${rule.key}:  ${lines[i].trim()}');
            }
          }
        }
      }
    }

    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}
