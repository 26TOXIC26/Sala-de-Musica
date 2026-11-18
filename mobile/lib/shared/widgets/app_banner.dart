import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

enum AppBannerKind { info, success, warning, error }

class AppBanner extends StatelessWidget {
  const AppBanner({
    super.key,
    required this.kind,
    required this.message,
    this.linkLabel,
    this.onLinkPressed,
  });

  final AppBannerKind kind;

  final String message;

  final String? linkLabel;

  final VoidCallback? onLinkPressed;

  _BannerLook get _look {
    switch (kind) {
      case AppBannerKind.info:
        return _BannerLook(
          background: AppColors.surfaceChip,
          icon: 'assets/icons/circle_alert.svg',
          iconColor: AppColors.actionPrimary,
          textColor: AppColors.textPrimary,
        );
      case AppBannerKind.success:
        return _BannerLook(
          background: AppColors.surfaceSuccessTint,
          icon: 'assets/icons/circle_check.svg',
          iconColor: AppColors.statusSuccess,
          textColor: AppColors.statusSuccess,
        );
      case AppBannerKind.warning:
        return _BannerLook(
          background: AppColors.surfaceWarningTint,
          icon: 'assets/icons/triangle_alert.svg',
          iconColor: AppColors.statusWarning,
          textColor: AppColors.textPrimary,
        );
      case AppBannerKind.error:
        return _BannerLook(
          background: AppColors.surfaceError,
          icon: 'assets/icons/circle_alert.svg',
          iconColor: AppColors.textError,
          textColor: AppColors.textError,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = _look;
    final hasLink = linkLabel != null && onLinkPressed != null;

    return Semantics(
      container: true,
      liveRegion: true,
      label: message,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: look.background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: SvgPicture.asset(
                  look.icon,
                  colorFilter: ColorFilter.mode(
                    look.iconColor,
                    BlendMode.srcIn,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(
                      child: Text(
                        message,
                        style: AppText.body12.copyWith(color: look.textColor),
                      ),
                    ),
                    if (hasLink) ...[
                      const SizedBox(height: 6),
                      _BannerLink(label: linkLabel!, onPressed: onLinkPressed!),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BannerLook {
  const _BannerLook({
    required this.background,
    required this.icon,
    required this.iconColor,
    required this.textColor,
  });

  final Color background;
  final String icon;
  final Color iconColor;
  final Color textColor;
}

class _BannerLink extends StatelessWidget {
  const _BannerLink({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accentCyan,
          textStyle: AppText.body12Medium,
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          splashFactory: NoSplash.splashFactory,
          visualDensity: VisualDensity.standard,
        ),
        child: Text(label),
      ),
    );
  }
}
