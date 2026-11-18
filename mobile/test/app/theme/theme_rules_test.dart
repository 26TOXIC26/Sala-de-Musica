import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _forbidden = <String, RegExp>{
  'a color value like Color(0xFF...)': RegExp(r'\bColor\(\s*0x'),
  'a Material color like Colors.black': RegExp(r'(?<![A-Za-z])Colors\.'),
  'a TextStyle made by hand': RegExp(r'\bTextStyle\('),
  'a font family or a font size': RegExp(r'\b(fontFamily|fontSize):'),
  'a shadow made by hand': RegExp(r'\bBoxShadow\('),
};

String _withoutComment(String line) =>
    line.replaceFirst(RegExp(r'(^|\s)//.*$'), '');

void main() {
  test('no color, text style or shadow is written outside lib/app/theme', () {
    final problems = <String>[];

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
