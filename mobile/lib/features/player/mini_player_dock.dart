import 'package:flutter/material.dart';

import 'mini_player_bar.dart';

class MiniPlayerDock extends StatelessWidget {
  const MiniPlayerDock({super.key});

  static const double maxWidth = 560;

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
