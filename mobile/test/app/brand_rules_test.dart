import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The name of the app that the user reads is **Sala de Musica** (not the old name, Music Room).
// This test reads every file of `lib` and fails on the old name in a text that the user can
// see. Names in the code (the class MusicRoomApp, the folder music_room) and the comments
// are not texts of the screen, so they are not looked at.

/// The old name, in any of the writings that a screen used.
final _oldName = RegExp(r'music room', caseSensitive: false);

/// The files that may write it: the page of the developers (`/dev`) names the Figma
/// collection of colors, which is called "Music Room — Colors", and does not exist in the
/// release app.
const _allowed = {'lib/features/dev/style_guide_page.dart'};

/// The code of one line, without its `//` comment.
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
    // A name in the code is not the text of a screen.
    expect(_oldName.hasMatch('class MusicRoomApp'), isFalse);
  });
}
