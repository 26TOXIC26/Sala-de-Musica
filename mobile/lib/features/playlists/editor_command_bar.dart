import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

class EditorCommandBar extends StatelessWidget {
  const EditorCommandBar({
    super.key,
    this.onCollaborators,
    this.onAddTrack,
    this.showAddTrack = true,
  });

  final VoidCallback? onCollaborators;
  final VoidCallback? onAddTrack;

  final bool showAddTrack;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          Expanded(
            flex: 17223,
            child: _Button(
              label: 'Collaborator Settings',
              color: AppColors.surfaceCard,
              shadows: AppShadows.floating,
              radius: radius,
              onPressed: onCollaborators,
              icon: SvgPicture.asset(
                'assets/icons/group_20.svg',
                width: 20,
                height: 20,
              ),
              textStyle: AppText.body14Medium.copyWith(
                color: AppColors.textPrimary,
                height: 20 / 14,
                letterSpacing: 0.14,
              ),
            ),
          ),
          if (showAddTrack) ...[
            const SizedBox(width: 8),
            Expanded(
              flex: 16977,
              child: _Button(
                label: 'Add Track',
                color: AppColors.actionPrimary,
                shadows: AppShadows.addTrackGlow,
                radius: radius,
                onPressed: onAddTrack,
                icon: SvgPicture.asset(
                  'assets/icons/plus_12.svg',
                  width: 11.6667,
                  height: 11.6667,
                  colorFilter: const ColorFilter.mode(
                    AppColors.textOnPrimary,
                    BlendMode.srcIn,
                  ),
                ),
                textStyle: AppText.body14SemiBold.copyWith(
                  color: AppColors.textOnPrimary,
                  height: 20 / 14,
                  letterSpacing: 0.14,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({
    required this.label,
    required this.color,
    required this.shadows,
    required this.radius,
    required this.onPressed,
    required this.icon,
    required this.textStyle,
  });

  final String label;
  final Color color;
  final List<BoxShadow> shadows;
  final BorderRadius radius;
  final VoidCallback? onPressed;
  final Widget icon;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: label,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(borderRadius: radius, boxShadow: shadows),
          child: Material(
            color: color,
            borderRadius: radius,
            child: InkWell(
              onTap: onPressed,
              borderRadius: radius,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      icon,
                      const SizedBox(width: 8),
                      Text(label, maxLines: 1, style: textStyle),
                    ],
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
