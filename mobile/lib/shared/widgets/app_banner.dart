import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The 4 kinds of banner. Each has its own color, icon and text color.
enum AppBannerKind {
  /// A good thing to know (dark grey, cyan icon).
  info,

  /// It worked (a green tint, green text).
  success,

  /// Be careful, something is not finished (a yellow-blue tint, a triangle).
  warning,

  /// It did not work (dark teal, light text).
  error,
}

/// A box with an icon and a short message, to tell the user something about
/// the page: *Wrong email or password.*, *If this email exists, a reset code was
/// sent.*
///
/// Figma: the component "Banner" (4 variants).
///
/// ```dart
/// AppBanner(kind: AppBannerKind.error, message: 'Wrong email or password.')
/// AppBanner(
///   kind: AppBannerKind.warning,
///   message: 'Your email is not verified yet. Check your inbox.',
///   linkLabel: 'Verify now',
///   onLinkPressed: _verify,
/// )
/// ```
///
/// A banner is as wide as the space it has, and as high as its message needs.
/// A long message goes on a second line. A screen reader says the message when
/// the banner appears.
class AppBanner extends StatelessWidget {
  const AppBanner({
    super.key,
    required this.kind,
    required this.message,
    this.linkLabel,
    this.onLinkPressed,
  });

  /// Which of the 4 looks.
  final AppBannerKind kind;

  /// The message.
  final String message;

  /// A small cyan action under the message (for example `Verify now`). It needs
  /// [onLinkPressed] too.
  final String? linkLabel;

  /// What happens when the user taps the link.
  final VoidCallback? onLinkPressed;

  /// The look of each kind. It is a function (and not a `const` list) because
  /// some colors are made with an opacity.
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
      // A screen reader says the message when the banner appears. Flutter says a
      // live region by its own label (on the web it says nothing else), so the
      // message is the label of the banner itself; the icon and the text under it
      // are hidden from the screen reader. The link stays a button of its own (a
      // button always makes its own node).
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
            // The icon and the first line start at the same height.
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Figma: 18 pixels, the stroke has the color of the kind.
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
                  // Only as high as the message (and the link) need.
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Figma: Body/12/Regular — 18. The banner already
                    // says it (its label).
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

/// The colors and the icon of one kind of banner.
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

/// The small cyan action under the message.
///
/// Figma: Body/12/Medium — 18, in the cyan color. It is as wide as its text.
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
          // Exactly the height of the text (18), not 48.
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          splashFactory: NoSplash.splashFactory,
          visualDensity: VisualDensity.standard,
        ),
        child: Text(label),
      ),
    );
  }
}
