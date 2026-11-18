import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_avatar.dart';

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

  final ImageProvider? image;

  final bool premium;

  final bool selected;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(12);
    return Semantics(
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
