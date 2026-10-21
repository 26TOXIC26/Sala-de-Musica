import 'package:flutter/services.dart';

/// The text that the user copied: the *Paste* action of a field (Verify email,
/// Reset password) uses it.
///
/// Gives `null` when there is no text, or when the system does not let us read
/// the clipboard (a browser can refuse). Then there is nothing more to do: the
/// user can still paste with the menu of the system. The spaces around the text
/// are cut: a code never has them.
Future<String?> readClipboardText() async {
  final ClipboardData? data;
  try {
    data = await Clipboard.getData(Clipboard.kTextPlain);
  } catch (_) {
    return null;
  }
  final text = data?.text?.trim();
  return text == null || text.isEmpty ? null : text;
}
