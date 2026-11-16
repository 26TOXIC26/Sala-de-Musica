import 'package:flutter/material.dart';

import 'mini_player_bar.dart';

/// The mini player of a wide window: the card of the song that plays, floating at
/// the bottom of the page, in the middle, at most [maxWidth] wide. With no song it
/// takes no room at all (bonus VI.1).
///
/// The frame of the tabs (`MainShell`) puts it at the bottom of the pages, beside
/// the side bar; the live room puts it at the bottom of its queue. A phone keeps
/// the mini player of Figma, above the tabs of the bottom bar.
class MiniPlayerDock extends StatelessWidget {
  const MiniPlayerDock({super.key});

  /// The widest that the card gets (Figma draws it 350 wide on a phone).
  static const double maxWidth = 560;

  /// The space on the sides of the card and under it.
  static const double sidePadding = 24;
  static const double bottomPadding = 16;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: maxWidth + 2 * sidePadding,
          ),
          child: const MiniPlayerBar(
            padding: EdgeInsets.fromLTRB(
              sidePadding,
              0,
              sidePadding,
              bottomPadding,
            ),
          ),
        ),
      ),
    );
  }
}
