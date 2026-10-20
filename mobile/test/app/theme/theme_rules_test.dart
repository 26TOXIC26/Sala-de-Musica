import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The rule of the project: colors, text styles and shadows are written only in
// `lib/app/theme`. A screen uses a name from there (`AppColors.surfaceCard`,
// `AppText.body14`, `AppShadows.card`). Then one change in the theme changes
// the whole app, and the app stays like Figma.
//
// This test reads every file of `lib/` outside the theme folder and looks for
// something that is forbidden there.

/// What must not be written outside the theme, and why.
final _forbidden = <String, RegExp>{
  'a color value like Color(0xFF...)': RegExp(r'\bColor\(\s*0x'),
  'a Material color like Colors.black': RegExp(r'(?<![A-Za-z])Colors\.'),
  'a TextStyle made by hand': RegExp(r'\bTextStyle\('),
  'a font family or a font size': RegExp(r'\b(fontFamily|fontSize):'),
  'a shadow made by hand': RegExp(r'\bBoxShadow\('),
};

/// The code of one line, without its `//` comment. (A `//` inside `http://` has
/// no space before it, so it stays.)
String _withoutComment(String line) =>
    line.replaceFirst(RegExp(r'(^|\s)//.*$'), '');

void main() {
  test('no color, text style or shadow is written outside lib/app/theme', () {
    final problems = <String>[];

    // `flutter test` runs inside `mobile/`, so the folder `lib/` is right here.
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File) continue;
      final path = entity.path.replaceAll('\\', '/');
      if (!path.endsWith('.dart') || path.startsWith('lib/app/theme/')) {
        continue;
      }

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

    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}
