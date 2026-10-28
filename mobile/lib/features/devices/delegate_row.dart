import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_avatar.dart';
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
  });

  /// The name of the friend.
  final String name;

  /// What the friend may do, for example *Full playback + song choice*.
  final String scopeText;

  /// The picture of the friend. `null` means: a person on a dark disc.
  final ImageProvider? picture;

  /// What *Revoke* does. `null` makes it pale (while it works, for example).
  final VoidCallback? onRevoke;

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
              child: ExcludeSemantics(
                child: AppAvatar(size: 32, image: picture),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: '$name '),
                        TextSpan(
                          text: '(Delegated)',
                          style: nameStyle.copyWith(
                            color: AppColors.textWarning,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: nameStyle,
                  ),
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
