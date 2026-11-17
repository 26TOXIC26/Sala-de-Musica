import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The rule of the pictures: light mode is the dark look seen through one color filter that
// covers the whole app, and a picture drawn with a bare `Image` would show its colors turned
// (see `AppImage`). Every picture of the app goes through `AppImage`, which turns the
// colors back. This test reads every file of `lib` and fails on a bare picture.

/// What must not be written, and what to write instead.
final _forbidden = <String, RegExp>{
  'Image(...) / Image.network / Image.asset / Image.memory / Image.file':
      RegExp(r'(?<![A-Za-z_.])Image(\.(network|asset|memory|file))?\('),
  'DecorationImage(...)': RegExp(r'\bDecorationImage\('),
  'FadeInImage': RegExp(r'\bFadeInImage\b'),
};

/// The one file that draws a picture.
const _allowed = {'lib/shared/widgets/app_image.dart'};

/// The code of one line, without its `//` comment.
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
    // AppImage, SvgPicture and other names are fine.
    expect(bare.hasMatch('AppImage(image: cover)'), isFalse);
    expect(bare.hasMatch('const NetworkImage(url)'), isFalse);
    expect(bare.hasMatch("SvgPicture.asset('a.svg')"), isFalse);
  });
}
