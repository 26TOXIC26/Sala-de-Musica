import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

/// The bottom of the Create Room page: a line that sums the room up, and the big button
/// that goes on to the review page.
///
/// Figma: `1:1325`. The line is 40 high (the text-field color, corners of 12, 12 inside):
/// a cyan broadcast icon of 15, 8, the sentence (Inter Medium 12, a line of 16, tracking
/// 0.24), and a dot of 8 on the right. 12 under it the button: 48 high, corners of 12,
/// cyan with a glow, the text in Inter SemiBold 16 (a line of 22) in the page color and an
/// arrow of 12, 8 after it.
///
/// The dot is green when the form is ready and muted when it is not. Figma says *Create
/// Room & Open Queue* and writes the hardware (*Sonos Arc master*) in the line: the room is
/// not made here (it is made after the review page), and the backend has no hardware, so
/// the button says [buttonLabel] and the line has only what the user chose.
class CreateRoomFooter extends StatelessWidget {
  const CreateRoomFooter({
    super.key,
    required this.summary,
    required this.isReady,
    required this.onPressed,
    this.buttonLabel = 'Review Room',
  });

  /// The sentence of the line (`Public Room · 50 m geofence`).
  final String summary;

  /// Is the form ready to go on? The dot of the line says it.
  final bool isReady;

  /// The button.
  final VoidCallback onPressed;

  /// The text of the button.
  final String buttonLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceTextField,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                SvgPicture.asset(
                  'assets/icons/broadcast_15.svg',
                  width: 15,
                  height: 10.6125,
                  colorFilter: const ColorFilter.mode(
                    AppColors.actionPrimary,
                    BlendMode.srcIn,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    summary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body12Medium.copyWith(
                      height: 16 / 12,
                      letterSpacing: 0.24,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 8,
                  height: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: isReady
                          ? AppColors.statusSuccess
                          : AppColors.textMuted,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _Button(label: buttonLabel, onPressed: onPressed),
      ],
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(12);
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: label,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: AppShadows.createButtonGlow,
          ),
          child: Material(
            color: AppColors.actionPrimary,
            borderRadius: borderRadius,
            child: InkWell(
              onTap: onPressed,
              borderRadius: borderRadius,
              child: SizedBox(
                height: 48,
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          // Figma: Inter SemiBold 16, a line of 22, in the page color.
                          style: AppText.body16.copyWith(
                            color: AppColors.textOnPrimary,
                            fontWeight: FontWeight.w600,
                            height: 22 / 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SvgPicture.asset(
                        'assets/icons/arrow_right_12.svg',
                        width: 12,
                        height: 12,
                        colorFilter: const ColorFilter.mode(
                          AppColors.textOnPrimary,
                          BlendMode.srcIn,
                        ),
                      ),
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
