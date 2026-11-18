import 'package:flutter/widgets.dart';

enum WindowSize {
  compact,
  medium,
  expanded,
  large;

  static WindowSize forWidth(double width) {
    if (width < AppLayout.mediumWidth) return compact;
    if (width < AppLayout.expandedWidth) return medium;
    if (width < AppLayout.largeWidth) return expanded;
    return large;
  }

  static WindowSize of(BuildContext context) {
    return forWidth(MediaQuery.sizeOf(context).width);
  }

  bool get isCompact => this == compact;

  bool atLeast(WindowSize other) => index >= other.index;
}

class AppLayout {
  AppLayout._();

  static const double mediumWidth = 600;

  static const double expandedWidth = 840;

  static const double largeWidth = 1200;

  static double pagePadding(WindowSize size) {
    return switch (size) {
      WindowSize.compact => 20,
      WindowSize.medium => 32,
      WindowSize.expanded => 40,
      WindowSize.large => 48,
    };
  }

  static double sideInset(double width, {required double maxWidth}) {
    final padding = pagePadding(WindowSize.forWidth(width));
    final centered = (width - maxWidth) / 2;
    return centered > padding ? centered : padding;
  }

  static EdgeInsets pageInsets(double width, {required double maxWidth}) {
    return EdgeInsets.symmetric(
      horizontal: sideInset(width, maxWidth: maxWidth),
    );
  }

  static const double shortHeight = 480;

  static bool isShort(double height) => height < shortHeight;

  static const double accountMaxWidth = 400;

  static const double formMaxWidth = 560;

  static const double readingMaxWidth = 760;

  static const double wideMaxWidth = 1240;

  static const double columnGap = 24;

  static const double railWidth = 88;

  static const double sideBarWidth = 248;

  static const double sheetMaxWidth = 600;

  static const double dialogMaxWidth = 560;
}
