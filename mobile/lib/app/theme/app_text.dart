import 'package:flutter/material.dart';

import 'app_colors.dart';

/// One text style of the design: the style, its two names, and an example.
///
/// `AppText.all` lists them, so the style guide page and the tests can go
/// through all of them.
class FigmaTextStyle {
  const FigmaTextStyle({
    required this.dartName,
    required this.figmaName,
    required this.style,
    required this.example,
  });

  /// The name in Dart. `title22` is written `AppText.title22`.
  final String dartName;

  /// The name of the text style in Figma, without the start `Music Room/`.
  final String figmaName;

  /// The style itself.
  final TextStyle style;

  /// A real text of the design that uses this style.
  final String example;
}

/// The text styles of the app, copied from the text styles of Figma.
///
/// A `TextStyle` says how a text looks: font, size, weight, line height...
/// In a page, write `Text('Hello', style: AppText.body14)`. Never write a font
/// name or a font size in a page. Put it here, copied from Figma.
///
/// Figma has 22 text styles, but most of them are the same font, size and
/// weight with only another line height. Here we keep one style for each font,
/// size and weight. If a page needs another line height, write for example
/// `AppText.body14SemiBold.copyWith(height: 20 / 14)`. `plan.md` (part 4.3)
/// says which Figma style is which.
///
/// Each style is a getter and not a stored value on purpose: after a hot
/// reload, Flutter asks again, so a change here shows up without a restart.
class AppText {
  // This class only holds styles, so nobody should make an object of it.
  AppText._();

  /// The font of the titles. The name is the same in Figma and in `pubspec.yaml`.
  static const String titleFont = 'Plus Jakarta Sans';

  /// The font of all other texts.
  static const String bodyFont = 'Inter';

  // --- Titles: Plus Jakarta Sans SemiBold ---------------------------------

  /// The biggest title. Figma: `Title/28/SemiBold — 36 tracking -0.5`.
  static TextStyle get title28 => _make(
    font: titleFont,
    weight: FontWeight.w600,
    size: 28,
    line: 36,
    tracking: -0.5,
  );

  /// The same in italic, for one word of a title ("together.").
  /// Figma: `Title/28/SemiBold Italic — 36 tracking -0.5`.
  static TextStyle get title28Italic => _make(
    font: titleFont,
    weight: FontWeight.w600,
    italic: true,
    size: 28,
    line: 36,
    tracking: -0.5,
  );

  /// The title of a page or a section. Figma: `Title/22/SemiBold — 28 tracking -0.5`.
  static TextStyle get title22 => _make(
    font: titleFont,
    weight: FontWeight.w600,
    size: 22,
    line: 28,
    tracking: -0.5,
  );

  /// A small title. Figma: `Title/18/SemiBold — 28 tracking -0.5`.
  static TextStyle get title18 => _make(
    font: titleFont,
    weight: FontWeight.w600,
    size: 18,
    line: 28,
    tracking: -0.5,
  );

  /// The words of the big button of the review page (*Launch Room & Open Queue*). Raw
  /// value of the Create Room Review frame, like [body16]: Plus Jakarta Sans SemiBold 16,
  /// a line of 24, tracking -0.45. It is not in [all].
  static TextStyle get title16 => _make(
    font: titleFont,
    weight: FontWeight.w600,
    size: 16,
    line: 24,
    tracking: -0.45,
  );

  // --- Body texts: Inter ---------------------------------------------------

  /// The normal text. Figma: `Body/14/Regular — 22`.
  static TextStyle get body14 =>
      _make(font: bodyFont, weight: FontWeight.w400, size: 14, line: 22);

  /// Figma: `Body/14/Medium — 22`.
  static TextStyle get body14Medium =>
      _make(font: bodyFont, weight: FontWeight.w500, size: 14, line: 22);

  /// Names in a list, strong text. Figma: `Body/14/Semi Bold — 22`.
  static TextStyle get body14SemiBold =>
      _make(font: bodyFont, weight: FontWeight.w600, size: 14, line: 22);

  /// The small text. Figma: `Body/12/Regular — 18`.
  static TextStyle get body12 =>
      _make(font: bodyFont, weight: FontWeight.w400, size: 12, line: 18);

  /// Figma: `Body/12/Medium — 18`.
  static TextStyle get body12Medium =>
      _make(font: bodyFont, weight: FontWeight.w500, size: 12, line: 18);

  /// Small strong text. Figma: `Body/12/Semi Bold — 20`.
  static TextStyle get body12SemiBold =>
      _make(font: bodyFont, weight: FontWeight.w600, size: 12, line: 20);

  /// The artist under the title of the player. The Now Playing frame is one of the
  /// first frames and uses a raw value that has no Figma text style: Inter Regular
  /// 16, a line of 24. It is not in [all].
  static TextStyle get body16 =>
      _make(font: bodyFont, weight: FontWeight.w400, size: 16, line: 24);

  /// The letters in a small round face ("AP", "+5"). Raw value of the Now Playing
  /// frame, like [body16]: Inter Regular 10, a line of 22. It is not in [all].
  static TextStyle get body10 =>
      _make(font: bodyFont, weight: FontWeight.w400, size: 10, line: 22);

  /// The word in a small pill of the Events cards ("Public", "Invite-only"). Raw
  /// value of the Events frame, like [body16]: Inter Medium 11, a line of 14 (Figma
  /// writes 13.75 and draws 14). It is not in [all].
  static TextStyle get body11Medium =>
      _make(font: bodyFont, weight: FontWeight.w500, size: 11, line: 14);

  /// Small labels above a group, written in capital letters ("QUEUE ORDER").
  /// Figma: `Label/12/Medium — 16 tracking 0.6`. Figma types these texts in
  /// capital letters, so type them in capital letters too.
  static TextStyle get label => _make(
    font: bodyFont,
    weight: FontWeight.w500,
    size: 12,
    line: 16,
    tracking: 0.6,
  );

  // --- The style guide and the tests go through this list ------------------

  /// All the styles, with their names in Figma. Same order as above.
  static List<FigmaTextStyle> get all => [
    FigmaTextStyle(
      dartName: 'title28',
      figmaName: 'Title/28/SemiBold — 36 tracking -0.5',
      style: title28,
      example: 'Music sounds better',
    ),
    FigmaTextStyle(
      dartName: 'title28Italic',
      figmaName: 'Title/28/SemiBold Italic — 36 tracking -0.5',
      style: title28Italic,
      example: 'together.',
    ),
    FigmaTextStyle(
      dartName: 'title22',
      figmaName: 'Title/22/SemiBold — 28 tracking -0.5',
      style: title22,
      example: 'Playlist settings',
    ),
    FigmaTextStyle(
      dartName: 'title18',
      figmaName: 'Title/18/SemiBold — 28 tracking -0.5',
      style: title18,
      example: 'Public information',
    ),
    FigmaTextStyle(
      dartName: 'body14',
      figmaName: 'Body/14/Regular — 22',
      style: body14,
      example: 'Name your playlist',
    ),
    FigmaTextStyle(
      dartName: 'body14Medium',
      figmaName: 'Body/14/Medium — 22',
      style: body14Medium,
      example: 'Public playlist',
    ),
    FigmaTextStyle(
      dartName: 'body14SemiBold',
      figmaName: 'Body/14/Semi Bold — 22',
      style: body14SemiBold,
      example: 'Around the World',
    ),
    FigmaTextStyle(
      dartName: 'body12',
      figmaName: 'Body/12/Regular — 18',
      style: body12,
      example: 'Remove from playlist',
    ),
    FigmaTextStyle(
      dartName: 'body12Medium',
      figmaName: 'Body/12/Medium — 18',
      style: body12Medium,
      example: 'Verification code',
    ),
    FigmaTextStyle(
      dartName: 'body12SemiBold',
      figmaName: 'Body/12/Semi Bold — 20',
      style: body12SemiBold,
      example: 'Add friend',
    ),
    FigmaTextStyle(
      dartName: 'label',
      figmaName: 'Label/12/Medium — 16 tracking 0.6',
      style: label,
      example: 'SALA DE MUSICA',
    ),
  ];

  // --- For the theme --------------------------------------------------------

  /// The text styles for the Material widgets, made from our styles.
  ///
  /// Material has 15 places with fixed names. `bodyMedium` is the normal text,
  /// `titleLarge` is the title in the top bar, `labelLarge` is the text of the
  /// buttons... We put one of our styles in every place, so the Material
  /// widgets look like Figma without extra work. `AppTheme` uses this.
  static TextTheme get textTheme {
    return TextTheme(
      displayLarge: title28,
      displayMedium: title28,
      displaySmall: title28,
      headlineLarge: title28,
      headlineMedium: title22,
      headlineSmall: title22,
      titleLarge: title18,
      titleMedium: body14SemiBold,
      titleSmall: body12SemiBold,
      bodyLarge: body14,
      bodyMedium: body14,
      bodySmall: body12,
      labelLarge: body14SemiBold,
      labelMedium: body12Medium,
      labelSmall: label,
    );
  }

  /// Makes one style from the numbers that Figma shows.
  ///
  /// - `size`: the font size in pixels.
  /// - `line`: the line height in pixels (Figma says "line height").
  /// - `tracking`: the space between letters in pixels (Figma says "letter spacing").
  static TextStyle _make({
    required String font,
    required FontWeight weight,
    required double size,
    required double line,
    double tracking = 0,
    bool italic = false,
  }) {
    return TextStyle(
      // `inherit: false` means: use only what is written here. If it is true,
      // Flutter mixes in the default Material style, and that adds letter
      // spacing that Figma does not have.
      inherit: false,
      fontFamily: font,
      fontWeight: weight,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      fontSize: size,
      // Flutter wants the line height as "how many times the font size".
      height: line / size,
      // A tall line has free space. Put half above and half below the text.
      // Figma does the same.
      leadingDistribution: TextLeadingDistribution.even,
      letterSpacing: tracking,
      // The usual text color. A page can change it: `.copyWith(color: ...)`.
      color: AppColors.textPrimary,
      // Flutter needs this when `inherit` is false.
      textBaseline: TextBaseline.alphabetic,
    );
  }
}
