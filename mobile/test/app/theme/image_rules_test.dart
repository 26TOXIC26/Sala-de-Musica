import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _forbidden = <String, RegExp>{
  'Image(...) / Image.network / Image.asset / Image.memory / Image.file':
      RegExp(r'(?<![A-Za-z_.])Image(\.(network|asset|memory|file))?\('),
  'DecorationImage(...)': RegExp(r'\bDecorationImage\('),
  'FadeInImage': RegExp(r'\bFadeInImage\b'),
};

const _allowed = {'lib/shared/widgets/app_image.dart'};

String _withoutComment(String line) =>
    line.replaceFirst(RegExp(r'(^|\s)//.*$'), '');

void main() {
  test('every picture goes through AppImage (light mode keeps its colors)', () {
    final problems = <String>[];

    for (final entity in Directory('lib').listSync(recursive: true)) {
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

    expect(
      problems,
      isEmpty,
      reason:
          'Use AppImage (lib/shared/widgets/app_image.dart):\n'
          '${problems.join('\n')}',
    );
  });

  test('the rule sees a bare picture (so it cannot pass by mistake)', () {
    final bare = _forbidden.values.first;

    expect(
      bare.hasMatch('child: Image(image: cover, fit: BoxFit.cover),'),
      isTrue,
    );
    expect(bare.hasMatch("Image.asset('assets/images/a.jpg')"), isTrue);
    expect(bare.hasMatch('Image.network(url)'), isTrue);
    expect(bare.hasMatch('AppImage(image: cover)'), isFalse);
    expect(bare.hasMatch('const NetworkImage(url)'), isFalse);
    expect(bare.hasMatch("SvgPicture.asset('a.svg')"), isFalse);
  });
}
