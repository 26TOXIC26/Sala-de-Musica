import 'package:app/app/theme/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';

/// What we expect for one color: its red-green-blue value and its opacity.
class _Expected {
  const _Expected(this.rgb, [this.opacity = 1]);

  final int rgb;
  final double opacity;
}

/// The palette of the app: the Figma variables of the collection "Music Room —
/// Colors" (read on 2026-10-19), with the refinement of Sala de Musica of 2026-11-17: the
/// surfaces, the texts and the main teal have new values (see `AppColors`), and there is
/// one more color, `border/subtle`.
///
/// If a color changes, change it here AND in `AppColors`.
const _figma = <String, _Expected>{
  'background/page': _Expected(0x0D0E11),
  'surface/card': _Expected(0x22252A),
  'surface/text-field': _Expected(0x141619),
  'surface/chip': _Expected(0x1B1D21),
  'surface/raised': _Expected(0x2B2F35),
  'surface/error': _Expected(0x17343B),
  'border/subtle': _Expected(0x292D32),
  'surface/teal-tint': _Expected(0x64ABB6, 0.10),
  'surface/success-tint': _Expected(0xA5D2A2, 0.10),
  'surface/warning-tint': _Expected(0x8FC7D1, 0.15),
  'surface/transparent': _Expected(0x0D0E11, 0),
  'text/primary': _Expected(0xF1F3F4),
  'text/soft': _Expected(0xA5ADB2),
  'text/muted': _Expected(0x8A959B),
  'text/on-primary': _Expected(0x0D0E11),
  'text/on-success': _Expected(0x113816),
  'text/error': _Expected(0xA9DCE5),
  'text/warning': _Expected(0x8FC7D1),
  'action/primary': _Expected(0x64ABB6),
  'accent/cyan': _Expected(0x64ABB6),
  'status/success': _Expected(0xA5D2A2),
  'status/warning': _Expected(0x8FC7D1),
  'overlay/dimmed': _Expected(0x0D0E11, 0.60),
  'effect/teal-glow': _Expected(0x64ABB6, 0.20),
  'brand/google-red': _Expected(0xEA4335),
  'brand/google-blue': _Expected(0x4285F4),
  'brand/google-yellow': _Expected(0xFBBC05),
  'brand/google-green': _Expected(0x34A853),
};

void main() {
  test('AppColors has exactly the colors of the Figma snapshot', () {
    final names = AppColors.all.map((c) => c.name).toList();

    // No name twice...
    expect(names.toSet().length, names.length);
    // ...and the same names as in Figma: none missing, none extra.
    expect(names.toSet(), _figma.keys.toSet());
  });

  test('every color has the same value as in Figma', () {
    for (final entry in AppColors.all) {
      final expected = _figma[entry.name]!;

      // `& 0xFFFFFF` keeps only red, green and blue (it drops the opacity).
      expect(
        entry.color.toARGB32() & 0xFFFFFF,
        expected.rgb,
        reason: '${entry.name}: red, green, blue',
      );
      expect(
        entry.color.a,
        closeTo(expected.opacity, 0.002),
        reason: '${entry.name}: opacity',
      );
    }
  });

  test('the two greens of the Profile frame are plain values, not variables', () {
    // The Profile frame has them without a variable, so they are not in `all`.
    expect(AppColors.surfaceSuccessDeep.toARGB32(), 0xFF284F2A);
    expect(AppColors.textSuccessSoft.toARGB32(), 0xFF94C091);
    final names = AppColors.all.map((c) => c.color.toARGB32()).toSet();
    expect(names.contains(0xFF284F2A), isFalse);
    expect(names.contains(0xFF94C091), isFalse);
  });

  test(
    'the two colors of the radio buttons of Create Room are plain values',
    () {
      // The frame draws the radio buttons of the browser: no variable, so not in `all`.
      expect(AppColors.radioFill.toARGB32(), 0xFFFFFFFF);
      expect(AppColors.radioLine.toARGB32(), 0xFF767676);
      final values = AppColors.all.map((c) => c.color.toARGB32()).toSet();
      expect(values.contains(0xFFFFFFFF), isFalse);
      expect(values.contains(0xFF767676), isFalse);
    },
  );

  test(
    'a color that points to another color in Figma does the same in Dart',
    () {
      expect(AppColors.textOnPrimary, AppColors.backgroundPage);
      expect(AppColors.accentCyan, AppColors.actionPrimary);
    },
  );
}
