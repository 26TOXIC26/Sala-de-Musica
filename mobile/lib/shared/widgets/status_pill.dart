import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.text,
    required this.background,
    required this.color,
    this.leading,
    this.liveRegion = false,
  });

  factory StatusPill.success({
    Key? key,
    required String text,
    bool liveRegion = false,
  }) {
    return StatusPill(
      key: key,
      text: text,
      background: AppColors.surfaceSuccessTint,
      color: AppColors.statusSuccess,
      leading: const StatusPillIcon(
        'assets/icons/check.svg',
        AppColors.statusSuccess,
      ),
      liveRegion: liveRegion,
    );
  }

  final String text;

  final Color background;

  final Color color;

  final Widget? leading;

  final bool liveRegion;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: liveRegion,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 5)],
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body12Medium.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StatusPillIcon extends StatelessWidget {
  const StatusPillIcon(this.asset, this.color, {super.key});

  final String asset;

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      asset,
      width: 12,
      height: 12,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
