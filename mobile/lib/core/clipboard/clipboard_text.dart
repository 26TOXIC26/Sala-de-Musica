import 'package:flutter/services.dart';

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
