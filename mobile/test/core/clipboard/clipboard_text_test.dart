import 'package:app/core/clipboard/clipboard_text.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_clipboard.dart';

// The text of the clipboard, for the *Paste* action (mini phase 1.16).

void main() {
  testWidgets('gives the text, without the spaces around it', (tester) async {
    putOnClipboard(tester, '  Xk3-9fT_abc \n');

    expect(await readClipboardText(), 'Xk3-9fT_abc');
  });

  testWidgets('an empty clipboard gives nothing', (tester) async {
    putOnClipboard(tester, null);

    expect(await readClipboardText(), isNull);
  });

  testWidgets('a clipboard with only spaces gives nothing', (tester) async {
    putOnClipboard(tester, '  \n ');

    expect(await readClipboardText(), isNull);
  });

  testWidgets('a clipboard that the system refuses to give gives nothing', (
    tester,
  ) async {
    breakClipboard(tester);

    expect(await readClipboardText(), isNull);
  });
}
