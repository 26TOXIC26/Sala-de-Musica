import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the real fonts of the app, so the text in a test has the real width.
///
/// Without this, a widget test uses a "test font" where every letter is as
/// wide as the font size. A text is then much wider than on a real screen, and a
/// row that fits on a phone looks too small (Flutter reports an "overflow").
///
/// Use it once at the start of a test file: `setUpAll(loadAppFonts);`
Future<void> loadAppFonts() async {
  // The test engine must be ready before we read the files of the app.
  TestWidgetsFlutterBinding.ensureInitialized();

  const fonts = {
    'Inter': [
      'assets/fonts/Inter-Regular.ttf',
      'assets/fonts/Inter-Medium.ttf',
      'assets/fonts/Inter-SemiBold.ttf',
    ],
    'Plus Jakarta Sans': [
      'assets/fonts/PlusJakartaSans-SemiBold.ttf',
      'assets/fonts/PlusJakartaSans-SemiBoldItalic.ttf',
      'assets/fonts/PlusJakartaSans-Bold.ttf',
    ],
  };

  for (final family in fonts.entries) {
    final loader = FontLoader(family.key);
    for (final file in family.value) {
      loader.addFont(rootBundle.load(file));
    }
    await loader.load();
  }
}
