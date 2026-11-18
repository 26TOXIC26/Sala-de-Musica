import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_tappable.dart';

class HomeSectionHeading extends StatelessWidget {
  const HomeSectionHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.iconAsset,
    this.trailing,
  });

  final String title;

  final String? subtitle;

  final String? iconAsset;

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final heading = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppText.title18.copyWith(height: 24 / 18, letterSpacing: -0.09),
    );
    return Row(
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (iconAsset == null)
                heading
              else
                Row(
                  children: [
                    SvgPicture.asset(
                      iconAsset!,
                      height: 12.984,
                      colorFilter: const ColorFilter.mode(
                        AppColors.accentCyan,
                        BlendMode.srcIn,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: heading),
                  ],
                ),
              if (subtitle != null)
                Text(
                  subtitle!,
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
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ],
    );
  }
}

class HomeLink extends StatelessWidget {
  const HomeLink({
    super.key,
    required this.label,
    this.chevron = false,
    this.strong = false,
    this.onTap,
  });

  static const _focusRadius = BorderRadius.all(Radius.circular(4));

  final String label;

  final bool chevron;

  final bool strong;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final style = (strong ? AppText.body12SemiBold : AppText.body12Medium)
        .copyWith(
          height: 16 / 12,
          letterSpacing: 0.24,
          color: AppColors.accentCyan,
        );
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: AppTappable(
        onTap: onTap,
        borderRadius: _focusRadius,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: style),
            if (chevron) ...[
              const SizedBox(width: 4),
              SvgPicture.asset(
                'assets/icons/chevron_right_7.svg',
                height: 7,
                colorFilter: const ColorFilter.mode(
                  AppColors.accentCyan,
                  BlendMode.srcIn,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
