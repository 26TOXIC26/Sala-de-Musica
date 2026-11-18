import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _forbidden = <String, RegExp>{
  'the window size class (WindowSize.of)': RegExp(r'\bWindowSize\.of\('),
  'the width of the window': RegExp(
    r'MediaQuery\.(sizeOf\([^)]*\)|of\([^)]*\)\.size)\.width',
  ),
  'the width of the view': RegExp(r'\bView\.of\('),
};

const _allowed = {
  'lib/shared/widgets/app_bottom_sheet.dart',
  'lib/shared/widgets/notifications_sheet.dart',
};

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
