import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import 'app_avatar.dart';

/// A row of a list of people: the picture, the name, and an arrow.
///
/// Figma: the List row component, 350 wide and 76 high: the card color with
/// round corners of 12 and the shadow of the cards, 16 inside, the picture (44)
/// and the name (Inter Semi Bold 14), 12 apart, and the arrow of 18 at the right
/// edge.
///
/// ```dart
/// PersonRow(name: 'Julian K.', image: NetworkImage(url), onTap: openProfile)
/// ```
///
/// Without [onTap] the row does nothing when it is tapped (the page that it
/// opens is not built yet). A Premium account ([premium], bonus VI.3) has the ring of the primary
/// color around the picture.
class PersonRow extends StatelessWidget {
  const PersonRow({
    super.key,
    required this.name,
    this.image,
    this.onTap,
    this.premium = false,
  });

  final String name;

  /// The picture. `null` shows the person icon.
  final ImageProvider? image;

  /// `true` for an account on the Premium offer: the ring of the primary color.
  final bool premium;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      onTap: onTap,
      label: name,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(12),
          boxShadow: AppShadows.card,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  AppAvatar(size: 44, image: image, premium: premium),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      // Figma: Body/14/Semi Bold with a line of 22.
                      style: AppText.body14SemiBold,
                    ),
                  ),
                  const SizedBox(width: 12),
                  SvgPicture.asset(
                    'assets/icons/chevron_right.svg',
                    width: 18,
                    height: 18,
                    colorFilter: const ColorFilter.mode(
                      AppColors.textSoft,
                      BlendMode.srcIn,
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
