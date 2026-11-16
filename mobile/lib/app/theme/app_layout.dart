import 'package:flutter/widgets.dart';

/// The 4 sizes of window that the app knows: the window size classes of Material 3
/// (bonus VI.1 of the subject: the app adapts to any screen size).
///
/// The Figma design is a phone, 390 pixels wide. On a wider window (a tablet, a
/// computer, a phone held sideways) the pages use the room: the tabs move to the
/// side, the cards go in columns, and the texts keep a width that is easy to read.
///
/// - [compact]: under 600 pixels, a phone. The pages are the Figma frames.
/// - [medium]: 600 to 839 pixels: a small tablet, a phone held sideways, a narrow
///   window of a computer.
/// - [expanded]: 840 to 1199 pixels: a big tablet, a small window of a computer.
/// - [large]: 1200 pixels and more: a computer.
///
/// A page asks the size of the space that it has (`WindowSize.forWidth` in a
/// `LayoutBuilder`, see `ResponsiveBuilder`): inside the tabs that space is the
/// window minus the side bar. The frame of the tabs asks the size of the window
/// ([WindowSize.of]).
enum WindowSize {
  compact,
  medium,
  expanded,
  large;

  /// The size of a space that is [width] logical pixels wide.
  static WindowSize forWidth(double width) {
    if (width < AppLayout.mediumWidth) return compact;
    if (width < AppLayout.expandedWidth) return medium;
    if (width < AppLayout.largeWidth) return expanded;
    return large;
  }

  /// The size of the window that shows the app.
  static WindowSize of(BuildContext context) {
    return forWidth(MediaQuery.sizeOf(context).width);
  }

  /// `true` for a phone: the Figma layout.
  bool get isCompact => this == compact;

  /// `true` when this size is [other] or wider (`expanded.atLeast(medium)` is
  /// `true`).
  bool atLeast(WindowSize other) => index >= other.index;
}

/// The sizes of the layout: where the window sizes start, the space on the sides
/// of a page, and how wide the content of a page may get.
///
/// Rule: like a color, never write such a number inside a page. Use a name from
/// this class, so every page grows the same way.
class AppLayout {
  // This class only holds numbers, so nobody should make an object of it.
  AppLayout._();

  /// Where [WindowSize.medium] starts.
  static const double mediumWidth = 600;

  /// Where [WindowSize.expanded] starts.
  static const double expandedWidth = 840;

  /// Where [WindowSize.large] starts.
  static const double largeWidth = 1200;

  /// The space on the left and on the right of a page. Figma gives 20 on a phone;
  /// a wider window gets a little more, so the cards do not touch its edges.
  static double pagePadding(WindowSize size) {
    return switch (size) {
      WindowSize.compact => 20,
      WindowSize.medium => 32,
      WindowSize.expanded => 40,
      WindowSize.large => 48,
    };
  }

  /// The space on each side of a page [width] pixels wide whose content is at
  /// most [maxWidth] wide: the [pagePadding] of its size, or more when the page
  /// is wider than its content (then the content sits in the middle).
  ///
  /// On a phone it is always the 20 of Figma. Put it as the side padding of the
  /// page's scroll view (or of its slivers): the scroll view keeps the whole
  /// width (the wheel of the mouse works everywhere and the scroll bar is at the
  /// edge), and the content is centered in it.
  static double sideInset(double width, {required double maxWidth}) {
    final padding = pagePadding(WindowSize.forWidth(width));
    final centered = (width - maxWidth) / 2;
    return centered > padding ? centered : padding;
  }

  /// [sideInset] on the left and on the right.
  static EdgeInsets pageInsets(double width, {required double maxWidth}) {
    return EdgeInsets.symmetric(
      horizontal: sideInset(width, maxWidth: maxWidth),
    );
  }

  /// A window lower than this is short: a phone held sideways (360 to 430 high).
  /// There a page keeps one column that scrolls, and drops the big gaps at its
  /// top, whatever its width.
  static const double shortHeight = 480;

  /// `true` when a space [height] pixels high is [shortHeight] or lower.
  static bool isShort(double height) => height < shortHeight;

  /// The content of the account pages (log in, register, the passwords...) and
  /// of the Welcome buttons. Google draws its sign-in button at most 400 pixels
  /// wide, so the other buttons keep that width too.
  static const double accountMaxWidth = 400;

  /// The widest that a form gets (change the profile, create a room): a line of
  /// a field must stay short enough to read.
  static const double formMaxWidth = 560;

  /// The widest that a page of one column gets (Settings, a profile, the room
  /// creation).
  static const double readingMaxWidth = 760;

  /// The widest that a page of cards in columns gets (Home, Events, the Library,
  /// the devices). On a bigger screen the free space is on the two sides.
  static const double wideMaxWidth = 1240;

  /// The space between two columns of cards, and between two panes.
  static const double columnGap = 24;

  /// The width of the side bar of the tabs on a [WindowSize.medium] window: the
  /// icons with their names under them.
  static const double railWidth = 88;

  /// The width of the side bar of the tabs on an [WindowSize.expanded] or
  /// [WindowSize.large] window: the name of the app, then the icons with their
  /// names beside them.
  static const double sideBarWidth = 248;

  /// The widest that a bottom sheet gets. On a computer a sheet as wide as the
  /// window would put its fields far from each other.
  static const double sheetMaxWidth = 600;

  /// The widest that a sheet gets when a big tablet or a computer shows it as a
  /// window in the middle of the screen (`showAppBottomSheet`).
  static const double dialogMaxWidth = 560;
}
