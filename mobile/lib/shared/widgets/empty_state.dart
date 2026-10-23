import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import 'primary_button.dart';

/// What a list shows when it has nothing: a round badge with an icon, a title, a
/// short sentence, and a button (*No friends yet*).
///
/// Figma: the Empty state component, 350 wide: 44 above, the badge (96, the chip
/// color, the icon of 40 in cyan), 20, the title (Title/22, centered), 10, the
/// sentence (Body/14, soft, centered), 20, the big button, and 44 under it.
///
/// ```dart
/// EmptyState(
///   iconAsset: 'assets/icons/users_40.svg',
///   title: 'No friends yet',
///   message: 'Find people who like the same music.',
///   actionLabel: 'Find people',
///   onAction: openFindPeople,
/// )
/// ```
///
/// Without [actionLabel] there is no button (and no 20 above it).
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.iconAsset,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  }) : assert(
         actionLabel == null || onAction != null,
         'A button needs onAction.',
       );

  /// The SVG file of the icon in the badge (40 x 40).
  final String iconAsset;

  final String title;
  final String message;

  /// The text of the button, or `null` for no button.
  final String? actionLabel;

  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 44),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.surfaceChip,
                shape: BoxShape.circle,
              ),
              child: SizedBox(
                width: 96,
                height: 96,
                child: Center(
                  child: SvgPicture.asset(
                    iconAsset,
                    width: 40,
                    height: 40,
                    colorFilter: const ColorFilter.mode(
                      AppColors.accentCyan,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(title, textAlign: TextAlign.center, style: AppText.title22),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppText.body14.copyWith(color: AppColors.textSoft),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 20),
            PrimaryButton(label: actionLabel!, onPressed: onAction),
          ],
        ],
      ),
    );
  }
}
