import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:flutter_test/flutter_test.dart';

// The shadows of Figma, read from Figma on 2026-10-20:
//   cards of the Settings frame:  drop shadow 0 4 12, black at 15%
//   shadow above the bottom bar:  drop shadow 0 -4 20, black at 40%
//   large primary button:         drop shadow 0 5 14, teal-glow (cyan at 20%)
//
// Figma blurs like a web page: sigma = blur / 2. Flutter has another formula
// (sigma = 0.57735 * blurRadius + 0.5), so `AppShadows` must not copy the Figma
// number. `blurSigma` is the real width of the blur in Flutter, so we test it.

void main() {
  group('AppShadows', () {
    test('card is Figma 0 4 12 at 15% black', () {
      final shadow = AppShadows.card.single;

      expect(shadow.offset, const Offset(0, 4));
      expect(shadow.blurSigma, closeTo(12 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color.a, closeTo(0.15, 0.005));
      expect(shadow.color.toARGB32() & 0x00FFFFFF, 0, reason: 'black');
    });

    test('primaryGlow is Figma 0 5 14 in the color teal-glow', () {
      final shadow = AppShadows.primaryGlow.single;

      expect(shadow.offset, const Offset(0, 5));
      expect(shadow.blurSigma, closeTo(14 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color, AppColors.effectTealGlow);
    });

    test('bottomBar is Figma 0 -4 20 at 40% black', () {
      final shadow = AppShadows.bottomBar.single;

      expect(shadow.offset, const Offset(0, -4));
      expect(shadow.blurSigma, closeTo(20 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color.a, closeTo(0.40, 0.005));
      expect(shadow.color.toARGB32() & 0x00FFFFFF, 0, reason: 'black');
    });
  });
}
