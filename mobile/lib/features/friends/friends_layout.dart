import 'package:flutter/widgets.dart';

import '../../app/theme/app_layout.dart';
import '../../shared/widgets/responsive_layout.dart';

/// The sizes of the Friends page on a wide window (bonus VI.1).
///
/// On a phone the 4 tabs are one column of 350 (Figma). On a wide window the page
/// is a page of cards: the people go in columns, and the tabs, the search box and
/// the empty state keep about the width of a phone (spread over a computer screen,
/// the tabs would be far apart and a field would have endless lines).
class FriendsLayout {
  // This class only holds numbers, so nobody should make an object of it.
  FriendsLayout._();

  /// The widest content of the page.
  static const double maxWidth = AppLayout.wideMaxWidth;

  /// The widest that the tabs and the search box get, on the left of the page.
  static const double barMaxWidth = 400;

  /// The widest that the empty state gets, in the middle of the page.
  static const double emptyMaxWidth = 400;

  /// The narrowest card of a column: about the card of a phone (350), so the
  /// genres and the button of a card of *Find people* keep their room.
  static const double minCardWidth = 340;

  /// The most columns of cards.
  static const int maxColumns = 3;

  /// The space between two columns of cards.
  static const double columnGap = 16;

  /// The space between two rows of cards: the 12 between two cards on a phone.
  static const double rowGap = 12;
}

/// The cards of a tab of the Friends page (the friends, the requests, the people
/// found): one under the other, 12 apart, on a phone; in columns on a wide window.
///
/// With [equalHeight] the cards of a row are as high as the highest one (the cards
/// of *Find people* are 114 or 120 high, by their button).
class FriendsGrid extends StatelessWidget {
  const FriendsGrid({
    super.key,
    required this.children,
    this.equalHeight = false,
  });

  final List<Widget> children;
  final bool equalHeight;

  @override
  Widget build(BuildContext context) {
    return ResponsiveGrid(
      minItemWidth: FriendsLayout.minCardWidth,
      maxColumns: FriendsLayout.maxColumns,
      spacing: FriendsLayout.columnGap,
      runSpacing: FriendsLayout.rowGap,
      equalHeight: equalHeight,
      children: children,
    );
  }
}

/// [child] (the tabs, the search box) at most [FriendsLayout.barMaxWidth] wide on
/// the left of a [wide] page; on a phone it keeps the whole width.
class FriendsBarWidth extends StatelessWidget {
  const FriendsBarWidth({super.key, required this.wide, required this.child});

  final bool wide;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!wide) return child;
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: FriendsLayout.barMaxWidth),
        child: child,
      ),
    );
  }
}
