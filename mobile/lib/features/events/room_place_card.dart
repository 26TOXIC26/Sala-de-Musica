import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

class RoomPlaceCard extends StatelessWidget {
  const RoomPlaceCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.hasPlace = true,
    this.errorText,
    this.actionLabel,
    this.onAction,
    this.isBusy = false,
  }) : assert(
         actionLabel == null || onAction != null,
         'A button needs onAction.',
       );

  final String title;

  final String subtitle;

  final bool hasPlace;

  final String? errorText;

  final String? actionLabel;

  final VoidCallback? onAction;

  final bool isBusy;

  static const double actionBesideMinWidth = 300;

  static const double _tileWidth = 30.86;
  static const double _tileGap = 10;

  @override
  Widget build(BuildContext context) {
    final problem = errorText;
    final label = actionLabel;
    final action = label == null
        ? null
        : _ActionPill(label: label, isBusy: isBusy, onPressed: onAction!);
    return LayoutBuilder(
      builder: (context, constraints) {
        final below =
            action != null && constraints.maxWidth < actionBesideMinWidth;
        final row = Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: hasPlace
                    ? AppColors.surfaceSuccessDeep.withValues(alpha: 0.6)
                    : AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SizedBox(
                width: _tileWidth,
                height: 32,
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/map_pin_15.svg',
                    width: 12,
                    height: 15,
                    colorFilter: ColorFilter.mode(
                      hasPlace ? AppColors.statusSuccess : AppColors.textMuted,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: _tileGap),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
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
                    problem ?? subtitle,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body12.copyWith(
                      color: problem == null
                          ? AppColors.textSoft
                          : AppColors.textError,
                      letterSpacing: 0.12,
                    ),
                  ),
                ],
              ),
            ),
            if (action != null && !below) ...[const SizedBox(width: 8), action],
          ],
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceChip,
            borderRadius: BorderRadius.circular(12),
            border: problem == null
                ? null
                : Border.all(
                    color: AppColors.textError,
                    width: 1.5,
                    strokeAlign: BorderSide.strokeAlignInside,
                  ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: below
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      row,
                      const SizedBox(height: _tileGap),
                      Padding(
                        padding: const EdgeInsets.only(
                          left: _tileWidth + _tileGap,
                        ),
                        child: action,
                      ),
                    ],
                  )
                : row,
          ),
        );
      },
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.label,
    required this.isBusy,
    required this.onPressed,
  });

  final String label;
  final bool isBusy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: !isBusy,
      label: label,
      child: ExcludeSemantics(
        child: Material(
          color: AppColors.surfaceCard,
          shape: const StadiumBorder(),
          child: InkWell(
            onTap: isBusy ? null : onPressed,
            customBorder: const StadiumBorder(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isBusy) ...[
                    const SizedBox(
                      width: 10,
                      height: 10,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: AppColors.actionPrimary,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    maxLines: 1,
                    style: AppText.body12Medium.copyWith(
                      color: AppColors.actionPrimary,
                      height: 16 / 12,
                      letterSpacing: 0.24,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
