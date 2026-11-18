import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

class LayerIcon {
  const LayerIcon({
    required this.asset,
    required this.color,
    required this.background,
    required this.size,
  });

  final String asset;

  final Color color;

  final Color background;

  final Size size;
}

class ProfileLayerCard extends StatelessWidget {
  const ProfileLayerCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.pill,
    required this.children,
  });

  final LayerIcon icon;

  final String title;

  final String subtitle;

  final Widget pill;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppShadows.floating,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(icon: icon, title: title, subtitle: subtitle, pill: pill),
            for (final child in children) ...[const SizedBox(height: 8), child],
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.pill,
  });

  final LayerIcon icon;
  final String title;
  final String subtitle;
  final Widget pill;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: icon.size.width,
          height: icon.size.height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: icon.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: SvgPicture.asset(
                icon.asset,
                colorFilter: ColorFilter.mode(icon.color, BlendMode.srcIn),
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body14SemiBold.copyWith(
                  height: 20 / 14,
                  letterSpacing: 0.14,
                ),
              ),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.body12.copyWith(
                  letterSpacing: 0.12,
                  color: AppColors.textSoft,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        pill,
      ],
    );
  }
}

class LayerPill extends StatelessWidget {
  const LayerPill({
    super.key,
    required this.label,
    required this.iconAsset,
    required this.background,
    required this.foreground,
    this.shadow = false,
  });

  final String label;

  final String iconAsset;

  final Color background;

  final Color foreground;

  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.all(Radius.circular(999)),
        boxShadow: shadow ? AppShadows.subtle : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              iconAsset,
              colorFilter: ColorFilter.mode(foreground, BlendMode.srcIn),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppText.body12Medium.copyWith(
                height: 16 / 12,
                letterSpacing: 0.24,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileTextBox extends StatelessWidget {
  const ProfileTextBox(this.text, {super.key, this.emptyText});

  final String text;

  final String? emptyText;

  bool get isEmpty => text.trim().isEmpty;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceTextField,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6.75, 8, 8),
        child: Text(
          isEmpty ? (emptyText ?? '') : text,
          style: AppText.body14.copyWith(
            height: 22.75 / 14,
            color: isEmpty ? AppColors.textMuted : null,
          ),
        ),
      ),
    );
  }
}
