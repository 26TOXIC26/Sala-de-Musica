import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

/// The two big buttons at the end of the editor: *Collaborator Settings* (the card color)
/// and *Add Track* (cyan, with a glow).
///
/// Figma: *Bottom Floating Command Bar* (`1:209`): 48 high, 8 between the buttons. They
/// have the widths of Figma (172.23 and 169.77 of 350); here they share the room in the
/// same proportion. Both have corners of 12. The first has a group icon of 20 and the words
/// (Inter Medium 14, a line of 20, tracking 0.14); the second has a plus of 11.7 and the
/// words (Inter Semi Bold 14, tracking 0.14) in the page color.
class EditorCommandBar extends StatelessWidget {
  const EditorCommandBar({
    super.key,
    this.onCollaborators,
    this.onAddTrack,
    this.showAddTrack = true,
  });

  /// What the buttons do. `null` means that it does nothing yet.
  final VoidCallback? onCollaborators;
  final VoidCallback? onAddTrack;

  /// `false`: there is no *Add Track* (the user cannot change the songs of this playlist),
  /// and *Collaborator Settings* takes the whole row.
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
                // The words of Figma are a little wider than the button in some fonts: the
                // content gets smaller by a hair rather than overflow.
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
