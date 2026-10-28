import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/realtime/link_health.dart';

/// The pill that says a live link of the app is lost: a turning loader and the words
/// *Reconnecting…*. The app has one, over every page ([ReconnectingLayer]): it shows while
/// a socket (a live room, a playlist that is open) waits to connect again (see
/// `SocketLink`). Made for the live room in 4.16, for the whole app in 6.5.
///
/// Figma: "Music Room — Reconnecting pill" (`17:53682`): 166 x 36, fully round, the
/// warning tint (`surface/warning-tint`) on the page color, 14 on the sides, a loader of
/// 16, 8, then the words in Inter Medium 12 in the warning color; all in the middle.
///
/// The tint is only 15 percent of a color, so the pill has the page color **under** it: on
/// the room (the pill is drawn over the page) it stays as readable as in Figma. The loader
/// turns once a second, unless the phone asks for no animation.
class ReconnectingPill extends StatefulWidget {
  const ReconnectingPill({super.key});

  @override
  State<ReconnectingPill> createState() => _ReconnectingPillState();
}

class _ReconnectingPillState extends State<ReconnectingPill>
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

/// The layer over every page of the app that shows the [ReconnectingPill] while a live
/// link is lost ([LinkHealth]): in the middle, 8 under the header of the page (64 high,
/// under the status bar), where the live room had it.
///
/// It is in the `builder` of the app, so it is over the pages, the sheets and the
/// dialogs. A page can keep the place of the pill free (the live room puts its messages
/// under it).
class ReconnectingLayer extends ConsumerWidget {
  const ReconnectingLayer({super.key, required this.child});

  /// The pages of the app.
  final Widget child;

  /// How far under the top of the screen (the status bar) the pill is.
  static const double top = 64 + 8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(linkHealthProvider);
    return ListenableBuilder(
      listenable: health,
      builder: (context, _) => Stack(
        children: [
          Positioned.fill(child: child),
          if (health.anyLost)
            Positioned(
              top: MediaQuery.paddingOf(context).top + top,
              left: 0,
              right: 0,
              child: const Center(child: ReconnectingPill()),
            ),
        ],
      ),
    );
  }
}
