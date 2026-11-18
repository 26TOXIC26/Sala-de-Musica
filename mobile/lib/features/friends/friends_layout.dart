import 'package:flutter/widgets.dart';

import '../../app/theme/app_layout.dart';
import '../../shared/widgets/responsive_layout.dart';

class FriendsLayout {
  FriendsLayout._();

  static const double maxWidth = AppLayout.wideMaxWidth;

  static const double barMaxWidth = 400;

  static const double emptyMaxWidth = 400;

  static const double minCardWidth = 340;

  static const int maxColumns = 3;

  static const double columnGap = 16;

  static const double rowGap = 12;
}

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
