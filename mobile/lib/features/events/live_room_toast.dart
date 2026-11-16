import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_tappable.dart';

/// The small message that comes under the top bar of the live room, for a moment: a
/// pill with a dot and a sentence, for example *You are outside the event perimeter
/// (120m away, max allowed 50m).* when a vote is refused.
///
/// Figma: the *Subtle real-time toast pill* (`1:1358`): the card color, a light shadow,
/// 12 and 6 inside, a dot of 8, 4, then the words in Inter SemiBold 12 (tracking 0.24).
/// Figma uses it for *Julian just voted for Borderline*; the backend does not say who
/// voted, so for now it carries the messages of a refused vote (the dot is then in the
/// error color). A long sentence takes up to three lines. A tap closes it.
class LiveRoomToast extends StatelessWidget {
  const LiveRoomToast({
    super.key,
    required this.message,
    this.onTap,
    this.isError = true,
  });

  final String message;

  /// What a tap does (it closes the message).
  final VoidCallback? onTap;

  /// `true` (the default): a problem, the dot is red. `false`: good news (*Invited 3
  /// friends.*), the dot is cyan.
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      label: message,
      child: ExcludeSemantics(
        // The whole pill is the button (on a computer: the hand of the mouse, and
        // Enter or Space close it too).
        child: AppTappable(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppShadows.subtle,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 8,
                    height: 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: isError
                            ? AppColors.textError
                            : AppColors.accentCyan,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      message,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      // Inter SemiBold 12, a line of 16, tracking 0.24.
                      style: AppText.body12SemiBold.copyWith(
                        height: 16 / 12,
                        letterSpacing: 0.24,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
