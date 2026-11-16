import '../../app/theme/app_layout.dart';

/// How the two pages of Create Room (the form and the review) use a wide window (bonus
/// VI.1). Both pages follow the same rules, so the top bar, the columns and the buttons
/// stay in the same places when the user goes from one page to the other.
///
/// - A phone ([WindowSize.compact]): the Figma frame, 20 on the sides.
/// - A tablet held upright, a phone held sideways ([WindowSize.medium]): the same
///   column, in the middle, at most [AppLayout.formMaxWidth] wide.
/// - A big tablet or a computer ([WindowSize.expanded] and more): two columns side
///   by side, together at most [twoColumnMaxWidth] wide.
///
/// The pages are not in the tabs: their width is the width of the window.
class CreateRoomLayout {
  // This class only holds numbers and rules, so nobody should make an object of it.
  CreateRoomLayout._();

  /// The widest that the two columns get together: two forms of
  /// [AppLayout.formMaxWidth] and the space between them.
  static const double twoColumnMaxWidth =
      2 * AppLayout.formMaxWidth + columnGap;

  /// The space between the two columns.
  static const double columnGap = AppLayout.columnGap;

  /// `true` when a page of [size] shows two columns.
  static bool hasColumns(WindowSize size) => size.atLeast(WindowSize.expanded);

  /// The width of the content of a page of [size], or `null` for a phone (20 on
  /// the sides, whatever the width).
  static double? maxWidthFor(WindowSize size) {
    if (size.isCompact) return null;
    return hasColumns(size) ? twoColumnMaxWidth : AppLayout.formMaxWidth;
  }
}
