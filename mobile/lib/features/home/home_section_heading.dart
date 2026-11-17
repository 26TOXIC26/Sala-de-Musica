import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_tappable.dart';

/// The heading of a part of the Home page: an optional icon, the title, an optional line
/// under it, and something on the right (a cyan link or an icon).
///
/// Figma: *Community Queue In Play* (`1:841`, an icon of 12 and 8 before the title, the
/// link *Live Room*), *Curated Active Events* (`1:897`, a line under the title and the link
/// *Explore all*) and *Based on Your Taste* (`1:982`, a line and an icon of 22). The title is
/// Plus Jakarta Sans Semi Bold 18 (a line of 24, tracking -0.09), the line under it Inter
/// Regular 12 (a line of 18, tracking 0.12, soft); the right part is in the middle of the
/// height.
class HomeSectionHeading extends StatelessWidget {
  const HomeSectionHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.iconAsset,
    this.trailing,
  });

  final String title;

  /// The line under the title. `null`: no line.
  final String? subtitle;

  /// A small cyan icon before the title (12 x 12.98). `null`: no icon.
  final String? iconAsset;

  /// What is on the right ([HomeLink], an icon). `null`: nothing.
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

/// A cyan link on the right of a heading: *Live Room* (Inter Semi Bold 12) or *Explore
/// all* with a small chevron (Inter Medium 12). A line of 16, tracking 0.24.
///
/// On a computer the mouse shows the hand over it, and the Tab key reaches it
/// ([AppTappable]).
class HomeLink extends StatelessWidget {
  const HomeLink({
    super.key,
    required this.label,
    this.chevron = false,
    this.strong = false,
    this.onTap,
  });

  /// The corners of the focus ring that the keyboard draws around the link.
  static const _focusRadius = BorderRadius.all(Radius.circular(4));

  final String label;

  /// A chevron of 4.32 x 7 right after the words (*Explore all*).
  final bool chevron;

  /// Semi Bold (*Live Room*) instead of Medium (*Explore all*).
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
