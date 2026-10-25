import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The button *Invite* of the live room: it opens the sheet *Invite friends*. Only the host of
/// a room that needs invitations sees it (a private room, or a room where only invited people
/// vote), and it sits on the right of *Suggest a track*.
///
/// Figma: the second button of *Section - Room Actions* (`1:1461`, *View 34 room
/// participants*): 129.67 wide and 48 high, the chip color, round corners of 12, 14 at the
/// sides, 8 between its parts, and a number in Inter Semi Bold 14 (a line of 16, tracking 0.28).
/// Figma shows the faces of the people in the room and how many they are; the backend has no
/// list of them, so this button invites friends instead: a person with a plus (18) in cyan and
/// the word *Invite*.
class LiveRoomInviteButton extends StatelessWidget {
  const LiveRoomInviteButton({super.key, this.onPressed});

  /// What a tap does.
  final VoidCallback? onPressed;

  /// The width that Figma gives to this button.
  static const double width = 129.6667;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(12);
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: 'Invite friends',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceChip,
            borderRadius: borderRadius,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onPressed,
              borderRadius: borderRadius,
              child: SizedBox(
                height: 48,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SvgPicture.asset(
                        'assets/icons/user_round_plus.svg',
                        width: 18,
                        height: 18,
                        colorFilter: const ColorFilter.mode(
                          AppColors.accentCyan,
                          BlendMode.srcIn,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Invite',
                        maxLines: 1,
                        // Inter Semi Bold 14, a line of 16, tracking 0.28.
                        style: AppText.body14SemiBold.copyWith(
                          height: 16 / 14,
                          letterSpacing: 0.28,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
