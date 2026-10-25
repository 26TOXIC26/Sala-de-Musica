import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The pill that says the live link of the room is lost: a turning loader and the
/// words *Reconnecting…*. It shows under the top bar of the live room while the app waits
/// to open the socket again (see `LiveRoomLink`).
///
/// Figma: "Music Room — Reconnecting pill" (`17:53682`): 166 x 36, fully round, the
/// warning tint (`surface/warning-tint`) on the page color, 14 on the sides, a loader of
/// 16, 8, then the words in Inter Medium 12 in the warning color; all in the middle.
///
/// The tint is only 15 percent of a color, so the pill has the page color **under** it: on
/// the room (the pill is drawn over the page) it stays as readable as in Figma. The loader
/// turns once a second, unless the phone asks for no animation.
class LiveRoomReconnectingPill extends StatefulWidget {
  const LiveRoomReconnectingPill({super.key});

  @override
  State<LiveRoomReconnectingPill> createState() =>
      _LiveRoomReconnectingPillState();
}

class _LiveRoomReconnectingPillState extends State<LiveRoomReconnectingPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turns = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _turns.stop();
    } else if (!_turns.isAnimating) {
      _turns.repeat();
    }
  }

  @override
  void dispose() {
    _turns.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(999);
    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Reconnecting…',
      child: ExcludeSemantics(
        child: SizedBox(
          width: 166,
          height: 36,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.backgroundPage,
              borderRadius: shape,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfaceWarningTint,
                borderRadius: shape,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    RotationTransition(
                      turns: _turns,
                      child: SvgPicture.asset(
                        'assets/icons/loader_circle_16.svg',
                        width: 16,
                        height: 16,
                        colorFilter: const ColorFilter.mode(
                          AppColors.textWarning,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Reconnecting…',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        // Inter Medium 12.
                        style: AppText.body12Medium.copyWith(
                          color: AppColors.textWarning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
