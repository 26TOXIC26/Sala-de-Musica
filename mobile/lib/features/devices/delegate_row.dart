import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/person_avatar.dart';
import '../../shared/widgets/profile_link.dart';
import 'devices_buttons.dart';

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

  final String name;

  final String scopeText;

  final ImageProvider? picture;

  final bool premium;

  final String? friendId;

  final VoidCallback? onRevoke;

  Widget _nameLine(TextStyle nameStyle) {
    final id = friendId;
    final isLink = id != null && id.isNotEmpty;
    final line = Text.rich(
      TextSpan(
        children: [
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
