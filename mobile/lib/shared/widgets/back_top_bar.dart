import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

class BackTopBar extends StatelessWidget {
  const BackTopBar({
    super.key,
    required this.title,
    required this.onBack,
    required this.trailing,
    this.contentMaxWidth,
  });

  final String title;

  final VoidCallback onBack;

  final Widget trailing;

  final double? contentMaxWidth;

  static const double _arrowOffset = 8;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(boxShadow: AppShadows.liveHeader),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: ColoredBox(
            color: AppColors.backgroundPage.withValues(alpha: 0.85),
            child: SafeArea(
              bottom: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final maxWidth = contentMaxWidth;
                  final side = maxWidth == null
                      ? 20.0
                      : AppLayout.sideInset(
                          constraints.maxWidth,
                          maxWidth: maxWidth,
                        );
                  return _row(side);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(double side) {
    return SizedBox(
      height: 64,
      child: Padding(
        padding: EdgeInsets.only(left: side - _arrowOffset, right: side),
        child: Row(
          children: [
            _BackButton(onPressed: onBack),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppText.title18.copyWith(
                  height: 24 / 18,
                  letterSpacing: -0.45,
                ),
              ),
            ),
            const SizedBox(width: 8),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: IconButton(
        tooltip: 'Back',
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        icon: SvgPicture.asset(
          'assets/icons/chevron_left_20.svg',
          width: 11.775,
          height: 20,
          colorFilter: const ColorFilter.mode(
            AppColors.textSoft,
            BlendMode.srcIn,
          ),
        ),
      ),
    );
  }
}
