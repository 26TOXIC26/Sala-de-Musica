import 'package:flutter/material.dart';

import 'app_colors.dart';

class FigmaTextStyle {
  const FigmaTextStyle({
    required this.dartName,
    required this.figmaName,
    required this.style,
    required this.example,
  });

  final String dartName;

  final String figmaName;

  final TextStyle style;

  final String example;
}

class AppText {
  AppText._();

  static const String titleFont = 'Plus Jakarta Sans';

  static const String bodyFont = 'Inter';

  static TextStyle get title28 => _make(
    font: titleFont,
    weight: FontWeight.w600,
    size: 28,
    line: 36,
    tracking: -0.5,
  );

  static TextStyle get title28Italic => _make(
    font: titleFont,
    weight: FontWeight.w600,
    italic: true,
    size: 28,
    line: 36,
    tracking: -0.5,
  );

  static TextStyle get title22 => _make(
    font: titleFont,
    weight: FontWeight.w600,
    size: 22,
    line: 28,
    tracking: -0.5,
  );

  static TextStyle get title18 => _make(
    font: titleFont,
    weight: FontWeight.w600,
    size: 18,
    line: 28,
    tracking: -0.5,
  );

  static TextStyle get title16 => _make(
    font: titleFont,
    weight: FontWeight.w600,
    size: 16,
    line: 24,
    tracking: -0.45,
  );

  static TextStyle get body14 =>
      _make(font: bodyFont, weight: FontWeight.w400, size: 14, line: 22);

  static TextStyle get body14Medium =>
      _make(font: bodyFont, weight: FontWeight.w500, size: 14, line: 22);

  static TextStyle get body14SemiBold =>
      _make(font: bodyFont, weight: FontWeight.w600, size: 14, line: 22);

  static TextStyle get body12 =>
      _make(font: bodyFont, weight: FontWeight.w400, size: 12, line: 18);

  static TextStyle get body12Medium =>
      _make(font: bodyFont, weight: FontWeight.w500, size: 12, line: 18);

  static TextStyle get body12SemiBold =>
      _make(font: bodyFont, weight: FontWeight.w600, size: 12, line: 20);

  static TextStyle get body16 =>
      _make(font: bodyFont, weight: FontWeight.w400, size: 16, line: 24);

  static TextStyle get body10 =>
      _make(font: bodyFont, weight: FontWeight.w400, size: 10, line: 22);

  static TextStyle get body11Medium =>
      _make(font: bodyFont, weight: FontWeight.w500, size: 11, line: 14);

  static TextStyle get label => _make(
    font: bodyFont,
    weight: FontWeight.w500,
    size: 12,
    line: 16,
    tracking: 0.6,
  );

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

  static TextStyle _make({
    required String font,
    required FontWeight weight,
    required double size,
    required double line,
    double tracking = 0,
    bool italic = false,
  }) {
    return TextStyle(
      inherit: false,
      fontFamily: font,
      fontWeight: weight,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      fontSize: size,
      height: line / size,
      leadingDistribution: TextLeadingDistribution.even,
      letterSpacing: tracking,
      color: AppColors.textPrimary,
      textBaseline: TextBaseline.alphabetic,
    );
  }
}
