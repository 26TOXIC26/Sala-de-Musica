import '../../app/theme/app_layout.dart';

class CreateRoomLayout {
  CreateRoomLayout._();

  static const double twoColumnMaxWidth =
      2 * AppLayout.formMaxWidth + columnGap;

  static const double columnGap = AppLayout.columnGap;

  static bool hasColumns(WindowSize size) => size.atLeast(WindowSize.expanded);

  static double? maxWidthFor(WindowSize size) {
    if (size.isCompact) return null;
    return hasColumns(size) ? twoColumnMaxWidth : AppLayout.formMaxWidth;
  }
}
