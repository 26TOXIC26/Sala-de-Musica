import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _oldName = RegExp(r'music room', caseSensitive: false);

const _allowed = <String>{};

String _withoutComment(String line) =>
    line.replaceFirst(RegExp(r'(^|\s)//.*$'), '');

void main() {
  test('no text of the screen says Music Room', () {
    final problems = <String>[];

    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File) continue;
      final path = entity.path.replaceAll('\\', '/');
      if (!path.endsWith('.dart') || _allowed.contains(path)) continue;

      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (_oldName.hasMatch(_withoutComment(lines[i]))) {
          problems.add('$path:${i + 1}  ${lines[i].trim()}');
        }
      }
    }

    expect(
      problems,
      isEmpty,
      reason: 'Write Sala de Musica:\n${problems.join('\n')}',
    );
  });

  test('the rule sees the old name, in the two writings of the screens', () {
    expect(_oldName.hasMatch("Text('Music Room')"), isTrue);
    expect(_oldName.hasMatch("Text('MUSIC ROOM')"), isTrue);
    expect(_oldName.hasMatch("Text('Sala de Musica')"), isFalse);
    expect(_oldName.hasMatch('class MusicRoomApp'), isFalse);
  });
}
