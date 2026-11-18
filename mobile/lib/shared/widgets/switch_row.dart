import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import 'app_switch.dart';

class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;

  final bool value;

  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final change = onChanged;
    return Semantics(
      container: true,
      toggled: value,
      label: '$title. $subtitle',
      onTap: change == null ? null : () => change(!value),
      child: ExcludeSemantics(
        child: InkWell(
          onTap: change == null ? null : () => change(!value),
          borderRadius: BorderRadius.circular(8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.body14Medium.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppText.body12.copyWith(color: AppColors.textSoft),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AppSwitch(value: value),
            ],
          ),
        ),
      ),
    );
  }
}
