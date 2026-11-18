import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

class PhotoField extends StatelessWidget {
  const PhotoField({super.key, required this.status, required this.onPressed});

  final String status;

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.4 : 1,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Text(
              'Profile photo',
              style: AppText.body12Medium.copyWith(color: AppColors.textSoft),
            ),
          ),
          const SizedBox(height: 6),
          Semantics(
            container: true,
            button: true,
            enabled: onPressed != null,
            label: 'Profile photo, $status',
            onTap: onPressed,
            child: ExcludeSemantics(
              child: Material(
                color: AppColors.surfaceTextField,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onPressed,
                  child: SizedBox(
                    height: 48,
                    child: Row(
                      children: [
                        const SizedBox(width: 16),
                        SvgPicture.asset(
                          'assets/icons/camera_20.svg',
                          width: 18,
                          height: 18,
                          colorFilter: const ColorFilter.mode(
                            AppColors.textSoft,
                            BlendMode.srcIn,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            status,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body14,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 8, right: 14),
                          child: SvgPicture.asset(
                            'assets/icons/chevron_right.svg',
                            width: 16,
                            height: 16,
                            colorFilter: const ColorFilter.mode(
                              AppColors.textSoft,
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
