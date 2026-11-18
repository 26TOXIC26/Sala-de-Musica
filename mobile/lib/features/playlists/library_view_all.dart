import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_tappable.dart';

class LibraryViewAll extends StatelessWidget {
  const LibraryViewAll({super.key, required this.text, this.onTap});

  final String text;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: text,
      onTap: onTap,
      child: ExcludeSemantics(
        child: AppTappable(
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                maxLines: 1,
                style: AppText.body12Medium.copyWith(
                  color: AppColors.actionPrimary,
                  height: 16 / 12,
                  letterSpacing: 0.24,
                ),
              ),
              const SizedBox(width: 2),
              SvgPicture.asset(
                'assets/icons/chevron_right_7.svg',
                width: 4.31667,
                height: 7,
                colorFilter: const ColorFilter.mode(
                  AppColors.actionPrimary,
                  BlendMode.srcIn,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
