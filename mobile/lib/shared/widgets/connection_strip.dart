import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../data/connection_strip.dart';
import 'preserve_image_colors.dart';

enum StripEdge { top, bottom }

class ConnectionStrip extends StatelessWidget {
  const ConnectionStrip({
    super.key,
    required this.content,
    required this.inset,
    this.edge = StripEdge.top,
    this.onRetry,
  });

  static const double height = 28;

  final StripContent content;

  final double inset;

  final StripEdge edge;

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final offline = content.offline;
    final style = AppText.body12Medium.copyWith(color: AppColors.textOnStatus);
    return PreserveImageColors(
      child: Material(
        type: MaterialType.transparency,
        child: Semantics(
          container: true,
          liveRegion: true,
          button: onRetry != null,
          label: onRetry == null
              ? content.message
              : '${content.message}. Retry',
          onTap: onRetry,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onRetry,
            child: ColoredBox(
              color: offline ? AppColors.statusOffline : AppColors.statusOnline,
              child: Padding(
                padding: edge == StripEdge.top
                    ? EdgeInsets.only(top: inset)
                    : EdgeInsets.only(bottom: inset),
                child: SizedBox(
                  height: height,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgPicture.asset(
                          offline
                              ? 'assets/icons/cloud_off_40.svg'
                              : 'assets/icons/cloud_check_13.svg',
                          height: 14,
                          colorFilter: const ColorFilter.mode(
                            AppColors.textOnStatus,
                            BlendMode.srcIn,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            content.message,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: style,
                          ),
                        ),
                        if (onRetry != null) ...[
                          const SizedBox(width: 12),
                          Text(
                            'Retry',
                            style: style.copyWith(
                              decoration: TextDecoration.underline,
                              decorationColor: AppColors.textOnStatus,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
