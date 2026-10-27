import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

/// The bar under the header card of the editor that says the changes of the others come by
/// themselves: a green pulse, *Real-time sync active*, and *Live* on the right.
///
/// Figma: *Real-Time Sync & Presence Banner* (`1:57`), 350 x 40: the text field color,
/// corners of 8, 8 inside, a very light shadow. On the left a box of 24 with a green dot of
/// 8 (and a ring of 12 at 75 percent), 8, and the words (Inter Medium 12, a line of 18,
/// tracking 0.12, green). On the right a cyan dot of 8, 6, and *Live* (Inter Medium 12, a line
/// of 16, tracking 0.24, soft).
///
/// Figma goes on with *· Sara is editing*; the backend does not say who is online, so the
/// words are only [text].
class EditorSyncBanner extends StatelessWidget {
  const EditorSyncBanner({super.key, this.text = 'Real-time sync active'});

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceTextField,
        borderRadius: BorderRadius.circular(8),
        boxShadow: AppShadows.subtle,
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            const _Pulse(),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                // Inter Medium 12, a line of 18, tracking 0.12, green.
                style: AppText.body12Medium.copyWith(
                  color: AppColors.statusSuccess,
                  letterSpacing: 0.12,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const _Dot(size: 8, color: AppColors.actionPrimary),
            const SizedBox(width: 6),
            Text(
              'Live',
              maxLines: 1,
              style: AppText.body12Medium.copyWith(
                color: AppColors.textSoft,
                height: 16 / 12,
                letterSpacing: 0.24,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A green dot of 8 with a ring of 12 around it (at 75 percent), in a box of 24.
class _Pulse extends StatelessWidget {
  const _Pulse();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 24,
        height: 24,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: 0.75,
              child: _Dot(size: 12, color: AppColors.statusSuccess),
            ),
            const _Dot(size: 8, color: AppColors.statusSuccess),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
