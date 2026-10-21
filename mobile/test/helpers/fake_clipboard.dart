import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Puts [text] on the (fake) clipboard of the system, for a test of *Paste*.
/// `null` means: the clipboard is empty. Nothing touches the real clipboard.
void putOnClipboard(WidgetTester tester, String? text) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.getData') {
        return text == null ? null : <String, dynamic>{'text': text};
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
}

/// Makes the (fake) clipboard refuse to be read, like a browser can.
void breakClipboard(WidgetTester tester) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async => throw PlatformException(code: 'denied'),
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
}
