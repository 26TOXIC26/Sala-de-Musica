import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_tappable.dart';

class RoomRuleCard extends StatelessWidget {
  const RoomRuleCard({
    super.key,
    required this.title,
    this.tag,
    required this.description,
    required this.selected,
    required this.onTap,
    this.extra,
  });

  final String title;

  final String? tag;

  final String description;

  final bool selected;

  final VoidCallback onTap;

  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected ? AppColors.surfaceCard : AppColors.surfaceTextField,
        borderRadius: BorderRadius.circular(12),
        boxShadow: selected ? AppShadows.floating : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              title: title,
              tag: tag,
              description: description,
              selected: selected,
              onTap: onTap,
            ),
            if (selected && extra != null) ...[
              const SizedBox(height: 12),
              extra!,
            ],
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.tag,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String? tag;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: [title, ?tag].join(', '),
      hint: description,
      onTap: onTap,
      excludeSemantics: true,
      child: AppTappable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: RoomRadio(selected: selected),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body14SemiBold.copyWith(
                            height: 20 / 14,
                            letterSpacing: 0.14,
                          ),
                        ),
                      ),
                      if (tag != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          tag!,
                          maxLines: 1,
                          style: AppText.body12Medium.copyWith(
                            color: AppColors.textMuted,
                            height: 16 / 12,
                            letterSpacing: 0.24,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: AppText.body12.copyWith(
                      color: AppColors.textSoft,
                      letterSpacing: 0.12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RoomRadio extends StatelessWidget {
  const RoomRadio({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 13,
      height: 13,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.radioFill,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? AppColors.actionPrimary : AppColors.radioLine,
          ),
        ),
        child: selected
            ? const Padding(
                padding: EdgeInsets.all(2.6),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.actionPrimary,
                    shape: BoxShape.circle,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
