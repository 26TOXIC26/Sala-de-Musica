import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/person_avatar.dart';
import '../../shared/widgets/profile_link.dart';
import 'devices_buttons.dart';

/// A friend who controls a device, in its card: the picture (32), the name with
/// *(Delegated)* in light cyan, what the friend may do, and *Revoke* on the right.
///
/// Figma: *Delegation Status Badge Card* (`1:2405`): the color of the text fields,
/// corners of 8, 8 inside, 8 between the picture and the texts. The name is Inter
/// Medium 12 (a line of 16, tracking 0.24); what the friend may do is Inter Regular 12
/// (a line of 18, tracking 0.12, soft) and ends with "…" when it is too long.
class DelegateRow extends StatelessWidget {
  const DelegateRow({
    super.key,
    required this.name,
    required this.scopeText,
    required this.onRevoke,
    this.picture,
    this.premium = false,
    this.friendId,
  });

  /// The name of the friend.
  final String name;

  /// What the friend may do, for example *Full playback + song choice*.
  final String scopeText;

  /// The picture of the friend. `null` means: a person on a dark disc.
  final ImageProvider? picture;

  /// `true` for a friend on the Premium offer (bonus VI.3): the ring of the primary color.
  final bool premium;

  /// The id of the friend. With it the picture and the name open their profile (mini phase
  /// 8.6); without it they are only a picture and words.
  final String? friendId;

  /// What *Revoke* does. `null` makes it pale (while it works, for example).
  final VoidCallback? onRevoke;

  /// The name and *(Delegated)*. With a [friendId] the name is cyan and the line is a link
  /// to the profile of the friend.
  Widget _nameLine(TextStyle nameStyle) {
    final id = friendId;
    final isLink = id != null && id.isNotEmpty;
    final line = Text.rich(
      TextSpan(
        children: [
          // Without a link the name and its space are one piece, as they always were.
          if (isLink) ...[
            TextSpan(text: name, style: linkNameStyle(nameStyle)),
            const TextSpan(text: ' '),
          ] else
            TextSpan(text: '$name '),
          TextSpan(
            text: '(Delegated)',
            style: nameStyle.copyWith(color: AppColors.textWarning),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: nameStyle,
    );
    return isLink ? ProfileLink(userId: id, child: line) : line;
  }

  @override
  Widget build(BuildContext context) {
    final nameStyle = RescanButton.smallMedium.copyWith(
      color: AppColors.textPrimary,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceTextField,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: AppShadows.subtle,
              ),
              child: PersonAvatar(
                name: name,
                size: 32,
                image: picture,
                userId: friendId,
                premium: premium,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _nameLine(nameStyle),
                  Text(
                    scopeText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body12.copyWith(
                      letterSpacing: 0.12,
                      color: AppColors.textSoft,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            RevokeButton(friendName: name, onPressed: onRevoke),
          ],
        ),
      ),
    );
  }
}
