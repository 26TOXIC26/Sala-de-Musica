import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the share sheet of the system with a text (the phone lists the apps that can
/// take it; a browser that has no share sheet opens an e-mail). It throws when the
/// system cannot do it.
typedef ShareText = Future<void> Function(String text);

/// The way the app shares a text. A test gives a fake one, so no test opens a real
/// share sheet.
final shareTextProvider = Provider<ShareText>((ref) {
  return (text) async {
    await SharePlus.instance.share(ShareParams(text: text));
  };
});

/// The text that the Now Playing page shares for a song:
/// `Listening to “Get Lucky” by Daft Punk on Music Room.`
///
/// The address of the preview is not in it: Deezer makes it for about 3 hours only.
String songShareText({required String title, required String artist}) {
  return 'Listening to “$title” by $artist on Music Room.';
}
