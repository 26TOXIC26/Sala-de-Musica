import '../../app/theme/app_layout.dart';

class ProfileFrame {
  ProfileFrame._();

  static const double personaWidth = 340;

  static const double twoColumnsFrom = AppLayout.readingMaxWidth;

  static const double maxWidth =
      personaWidth + AppLayout.columnGap + AppLayout.readingMaxWidth;

  static const double editMaxWidth =
      personaWidth + AppLayout.columnGap + AppLayout.formMaxWidth;

  static const double buttonMaxWidth = 320;

  static bool hasTwoColumns(double width) {
    final padding = AppLayout.pagePadding(WindowSize.forWidth(width));
    return width - 2 * padding >= twoColumnsFrom;
  }
}
