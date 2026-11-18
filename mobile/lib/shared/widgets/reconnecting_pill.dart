import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/realtime/link_health.dart';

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

class ReconnectingLayer extends ConsumerWidget {
  const ReconnectingLayer({super.key, required this.child});

  final Widget child;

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
