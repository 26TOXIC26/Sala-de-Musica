import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

class EditorConflictCard extends StatelessWidget {
  const EditorConflictCard({
    super.key,
    required this.timeText,
    required this.onAcknowledge,
  });

  final String timeText;

  final VoidCallback? onAcknowledge;

  static const String title = 'Order Conflict Resolved';
  static const String message =
      'Someone changed the order at the same time. We loaded the latest order.';

  @override
  Widget build(BuildContext context) {
    final soft = AppText.body12.copyWith(
      color: AppColors.textSoft,
      height: 18 / 12,
      letterSpacing: 0.12,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.floating,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(padding: EdgeInsets.only(top: 2), child: _Icon()),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.title18.copyWith(
                                height: 24 / 18,
                                letterSpacing: -0.09,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            timeText,
                            style: AppText.body12Medium.copyWith(
                              color: AppColors.textSoft,
                              height: 16 / 12,
                              letterSpacing: 0.24,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(message, style: soft),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Align(
                alignment: Alignment.centerRight,
                child: _AcknowledgeButton(onPressed: onAcknowledge),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Icon extends StatelessWidget {
  const _Icon();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.surfaceError,
          shape: BoxShape.circle,
        ),
        child: SvgPicture.asset(
          'assets/icons/merge_arrows_13.svg',
          width: 9,
          height: 12.75,
          colorFilter: const ColorFilter.mode(
            AppColors.textError,
            BlendMode.srcIn,
          ),
        ),
      ),
    );
  }
}

class _AcknowledgeButton extends StatelessWidget {
  const _AcknowledgeButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8);
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: 'Acknowledge',
      onTap: onPressed,
      child: Material(
        color: AppColors.actionPrimary,
        borderRadius: radius,
        child: InkWell(
          onTap: onPressed ?? () {},
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Text(
              'Acknowledge',
              style: AppText.body12Medium.copyWith(
                color: AppColors.textOnPrimary,
                height: 16 / 12,
                letterSpacing: 0.24,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
