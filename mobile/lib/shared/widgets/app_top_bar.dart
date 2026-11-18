import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_text.dart';
import 'app_avatar.dart';
import 'app_button.dart';

class AppTopBar extends StatelessWidget {
  const AppTopBar({
    super.key,
    required this.title,
    this.onBack,
    this.trailing,
    this.backIconAsset = 'assets/icons/chevron_left.svg',
    this.backLabel = 'Back',
    this.titleStyle,
    this.contentMaxWidth,
  });

  final String title;

  final VoidCallback? onBack;

  final String backIconAsset;

  final String backLabel;

  final Widget? trailing;

  final TextStyle? titleStyle;

  final double? contentMaxWidth;

  @override
  Widget build(BuildContext context) {
    final maxWidth = contentMaxWidth;
    if (maxWidth == null) return _bar(20);
    return LayoutBuilder(
      builder: (context, constraints) =>
          _bar(AppLayout.sideInset(constraints.maxWidth, maxWidth: maxWidth)),
    );
  }

  Widget _bar(double side) {
    return SizedBox(
      height: 64,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              height: 44,
              child: onBack == null
                  ? null
                  : _BackButton(
                      onPressed: onBack!,
                      iconAsset: backIconAsset,
                      label: backLabel,
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'SALA DE MUSICA',
                    maxLines: 1,
                    style: AppText.label.copyWith(color: AppColors.textSoft),
                  ),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: titleStyle ?? AppText.title22,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(width: 44, height: 44, child: Center(child: trailing)),
          ],
        ),
      ),
    );
  }
}

class TopBarProfileButton extends StatelessWidget {
  const TopBarProfileButton({
    super.key,
    required this.onPressed,
    this.image,
    this.premium = false,
  });

  static const double size = 32;

  final VoidCallback onPressed;

  final ImageProvider? image;

  final bool premium;

  @override
  Widget build(BuildContext context) {
    return _TopBarIconButton(
      tooltip: 'Profile',
      onPressed: onPressed,
      builder: (states) {
        final picture = image;
        if (picture != null) {
          return Center(
            child: SizedBox(
              width: size,
              height: size,
              child: Stack(
                children: [
                  AppAvatar(size: size, image: picture, premium: premium),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: withStateVeil(
                          AppColors.surfaceTransparent,
                          AppColors.textOnPrimary,
                          states,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return Center(
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: withStateVeil(
                AppColors.accentCyan,
                AppColors.textOnPrimary,
                states,
              ),
            ),
            child: SvgPicture.asset(
              'assets/icons/user_round.svg',
              colorFilter: const ColorFilter.mode(
                AppColors.textOnPrimary,
                BlendMode.srcIn,
              ),
            ),
          ),
        );
      },
    );
  }
}

class TopBarTextAction extends StatelessWidget {
  const TopBarTextAction({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          fixedSize: const Size(44, 44),
          minimumSize: const Size(44, 44),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: AppColors.accentCyan,
          disabledForegroundColor: AppColors.accentCyan.withValues(alpha: 0.4),
          overlayColor: AppColors.accentCyan,
          textStyle: AppText.body14SemiBold.copyWith(height: 17 / 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(label, maxLines: 1),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({
    required this.onPressed,
    required this.iconAsset,
    required this.label,
  });

  final VoidCallback onPressed;
  final String iconAsset;
  final String label;

  @override
  Widget build(BuildContext context) {
    return _TopBarIconButton(
      tooltip: label,
      onPressed: onPressed,
      builder: (states) {
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: withStateVeil(
              AppColors.surfaceChip,
              AppColors.textSoft,
              states,
            ),
          ),
          child: Center(
            child: SvgPicture.asset(
              iconAsset,
              colorFilter: const ColorFilter.mode(
                AppColors.textSoft,
                BlendMode.srcIn,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TopBarIconButton extends StatefulWidget {
  const _TopBarIconButton({
    required this.tooltip,
    required this.onPressed,
    required this.builder,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final Widget Function(Set<WidgetState> states) builder;

  @override
  State<_TopBarIconButton> createState() => _TopBarIconButtonState();
}

class _TopBarIconButtonState extends State<_TopBarIconButton> {
  final _states = WidgetStatesController();

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: widget.tooltip,
      onPressed: widget.onPressed,
      statesController: _states,
      style: ButtonStyle(
        fixedSize: const WidgetStatePropertyAll(Size(44, 44)),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        backgroundColor: WidgetStatePropertyAll(AppColors.surfaceTransparent),
        overlayColor: WidgetStatePropertyAll(AppColors.surfaceTransparent),
        splashFactory: NoSplash.splashFactory,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
      ),
      icon: ValueListenableBuilder<Set<WidgetState>>(
        valueListenable: _states,
        builder: (context, states, child) {
          return SizedBox(width: 44, height: 44, child: widget.builder(states));
        },
      ),
    );
  }
}
