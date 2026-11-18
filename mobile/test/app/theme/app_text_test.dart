import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';

class _Expected {
  const _Expected(
    this.font,
    this.weight,
    this.size,
    this.line, {
    this.tracking = 0,
    this.italic = false,
  });

  final String font;

  final int weight;

  final double size;

  final double line;

  final double tracking;

  final bool italic;
}

const _figma = <String, _Expected>{
  'Title/28/SemiBold — 36 tracking -0.5': _Expected(
    'Plus Jakarta Sans',
    600,
    28,
    36,
    tracking: -0.5,
  ),
  'Title/28/SemiBold Italic — 36 tracking -0.5': _Expected(
    'Plus Jakarta Sans',
    600,
    28,
    36,
    tracking: -0.5,
    italic: true,
  ),
  'Title/22/SemiBold — 28 tracking -0.5': _Expected(
    'Plus Jakarta Sans',
    600,
    22,
    28,
    tracking: -0.5,
  ),
  'Title/18/SemiBold — 28 tracking -0.5': _Expected(
    'Plus Jakarta Sans',
    600,
    18,
    28,
    tracking: -0.5,
  ),
  'Body/14/Regular — 22': _Expected('Inter', 400, 14, 22),
  'Body/14/Medium — 22': _Expected('Inter', 500, 14, 22),
  'Body/14/Semi Bold — 22': _Expected('Inter', 600, 14, 22),
  'Body/12/Regular — 18': _Expected('Inter', 400, 12, 18),
  'Body/12/Medium — 18': _Expected('Inter', 500, 12, 18),
  'Body/12/Semi Bold — 20': _Expected('Inter', 600, 12, 20),
  'Label/12/Medium — 16 tracking 0.6': _Expected(
    'Inter',
    500,
    12,
    16,
    tracking: 0.6,
  ),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('AppText has exactly the text styles of the Figma snapshot', () {
    final figmaNames = AppText.all.map((s) => s.figmaName).toList();
    final dartNames = AppText.all.map((s) => s.dartName).toList();

    expect(figmaNames.toSet().length, figmaNames.length);
    expect(dartNames.toSet().length, dartNames.length);
    expect(figmaNames.toSet(), _figma.keys.toSet());
  });

  test('every text style has the same numbers as in Figma', () {
    for (final entry in AppText.all) {
      final expected = _figma[entry.figmaName]!;
      final style = entry.style;
      final name = entry.figmaName;

      expect(style.fontFamily, expected.font, reason: '$name: font');
      expect(style.fontWeight?.value, expected.weight, reason: '$name: weight');
      expect(
        style.fontStyle == FontStyle.italic,
        expected.italic,
        reason: '$name: italic',
      );
      expect(style.fontSize, expected.size, reason: '$name: font size');
      expect(
        style.height! * style.fontSize!,
        closeTo(expected.line, 0.001),
        reason: '$name: line height',
      );
      expect(
        style.letterSpacing,
        closeTo(expected.tracking, 0.001),
        reason: '$name: letter spacing',
      );
    }
  });

  test(
    'the 3 raw styles of the Now Playing and Events frames have their numbers',
    () {
      final inAll = AppText.all.map((entry) => entry.style).toList();
      for (final (style, size, line, weight) in [
        (AppText.body16, 16.0, 24.0, FontWeight.w400),
        (AppText.body10, 10.0, 22.0, FontWeight.w400),
        (AppText.body11Medium, 11.0, 14.0, FontWeight.w500),
      ]) {
        expect(inAll, isNot(contains(style)));
        expect(style.fontFamily, AppText.bodyFont);
        expect(style.fontWeight, weight);
        expect(style.fontSize, size);
        expect(style.height! * style.fontSize!, closeTo(line, 0.001));
        expect(style.letterSpacing, 0);
        expect(style.color, AppColors.textPrimary);
        expect(style.inherit, isFalse);
      }
    },
  );

  test('the raw style of the button Launch Room has its numbers', () {
    final style = AppText.title16;

    expect(AppText.all.map((entry) => entry.style), isNot(contains(style)));
    expect(style.fontFamily, AppText.titleFont);
    expect(style.fontWeight, FontWeight.w600);
    expect(style.fontSize, 16);
    expect(style.height! * style.fontSize!, closeTo(24, 0.001));
    expect(style.letterSpacing, -0.45);
    expect(style.color, AppColors.textPrimary);
    expect(style.inherit, isFalse);
  });

  test('every text style stands alone and has a color of the design', () {
    for (final entry in AppText.all) {
      final style = entry.style;

      expect(style.inherit, isFalse, reason: entry.dartName);
      expect(style.textBaseline, isNotNull, reason: entry.dartName);
      expect(style.color, AppColors.textPrimary, reason: entry.dartName);
    }
  });

  test('all 15 places of the Material text theme hold a style of AppText', () {
    final theme = AppText.textTheme;
    final ours = AppText.all.map((s) => s.style).toSet();

    final places = {
      'displayLarge': theme.displayLarge,
      'displayMedium': theme.displayMedium,
      'displaySmall': theme.displaySmall,
      'headlineLarge': theme.headlineLarge,
      'headlineMedium': theme.headlineMedium,
      'headlineSmall': theme.headlineSmall,
      'titleLarge': theme.titleLarge,
      'titleMedium': theme.titleMedium,
      'titleSmall': theme.titleSmall,
      'bodyLarge': theme.bodyLarge,
      'bodyMedium': theme.bodyMedium,
      'bodySmall': theme.bodySmall,
      'labelLarge': theme.labelLarge,
      'labelMedium': theme.labelMedium,
      'labelSmall': theme.labelSmall,
    };

    for (final place in places.entries) {
      expect(place.value, isNotNull, reason: place.key);
      expect(ours, contains(place.value), reason: place.key);
    }
  });

  group('the fonts', () {
    test('the 6 font files are in the app and are real fonts', () async {
      const files = [
        'assets/fonts/Inter-Regular.ttf',
        'assets/fonts/Inter-Medium.ttf',
        'assets/fonts/Inter-SemiBold.ttf',
        'assets/fonts/PlusJakartaSans-SemiBold.ttf',
        'assets/fonts/PlusJakartaSans-SemiBoldItalic.ttf',
        'assets/fonts/PlusJakartaSans-Bold.ttf',
      ];

      for (final path in files) {
        final data = await rootBundle.load(path);

        expect(data.lengthInBytes, greaterThan(100000), reason: path);
        expect(data.getUint32(0), 0x00010000, reason: path);
      }
    });

    test(
      'pubspec.yaml registers the two font names that AppText uses',
      () async {
        final manifest = await rootBundle.loadString('FontManifest.json');

        expect(manifest, contains('"family":"${AppText.titleFont}"'));
        expect(manifest, contains('"family":"${AppText.bodyFont}"'));
      },
    );
  });
}
