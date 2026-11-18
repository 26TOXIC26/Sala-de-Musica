import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_avatar.dart';

/// A friend in the sheet *Invite friends*: the picture, the name, and a round check box
/// on the right. A tap on the row selects the friend, a second tap takes the choice back.
///
/// Figma: the *List row* of `17:53344`, 350 wide and 72 high: the text field color with
/// round corners of 12, 14 inside, the picture (44) and the name (Inter Semi Bold 14, a line
/// of 22), 12 apart, and the check box of 24 at the right edge. A friend who is chosen has
/// a cyan disc with a check (14) in the page color; the others have a ring of 1.5 in the soft
/// color. There is no shadow.
class InviteFriendRow extends StatelessWidget {
  const InviteFriendRow({
    super.key,
    required this.name,
    this.image,
    this.premium = false,
    required this.selected,
    this.onTap,
  });

  final String name;

  /// The picture. `null` shows the person icon.
  final ImageProvider? image;

  /// `true` for a friend on the Premium offer (bonus VI.3): the ring of the primary color.
  final bool premium;

  /// Is the friend chosen?
  final bool selected;

  /// What a tap does. `null`: the row does nothing (while the invitations are sent).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(12);
    return Semantics(
      // A check box for a screen reader: the name, and *checked* or not.
      checked: selected,
      onTap: onTap,
      label: name,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceTextField,
          borderRadius: borderRadius,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: borderRadius,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  AppAvatar(size: 44, image: image, premium: premium),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      // Inter Semi Bold 14, a line of 22.
                      style: AppText.body14SemiBold,
                    ),
                  ),
                  const SizedBox(width: 12),
                  _CheckCircle(selected: selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The round box on the right of the row.
class _CheckCircle extends StatelessWidget {
  const _CheckCircle({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.actionPrimary : AppColors.textSoft;
    return SizedBox(
      width: 24,
      height: 24,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected
              ? AppColors.actionPrimary
              : AppColors.surfaceTransparent,
          border: Border.all(color: color, width: 1.5),
        ),
        child: selected
            ? Center(
                child: SvgPicture.asset(
                  'assets/icons/check_14.svg',
                  width: 14,
                  height: 14,
                  colorFilter: const ColorFilter.mode(
                    AppColors.textOnPrimary,
                    BlendMode.srcIn,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
