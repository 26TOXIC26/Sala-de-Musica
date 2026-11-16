import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The place of the event, in a card: a small green tile with a pin, the name of the
/// place in strong letters, and a line under it.
///
/// Figma: `1:1211`, the chip color, corners of 12, 14 inside. The tile is 30.86 x 32
/// (corners of 8, the dark green at 60 percent, a pin of 12 x 15), then 10, then the
/// name (Inter SemiBold 14, a line of 20, tracking 0.14) and the line (Inter Regular
/// 12, a line of 18, tracking 0.12, soft).
///
/// **Not drawn:** the hardware (*Sonos Arc Proximity Anchor #4*) and the pill *Active
/// Radar*: the backend has neither. An event has only a point (latitude and
/// longitude) and a radius. A card with [hasPlace] `false` has the tile and the pin
/// in gray: no place yet.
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

  /// The name of the place (`My position`), or what is missing.
  final String title;

  /// The line under it (the numbers of the place, or what to do).
  final String subtitle;

  /// `false`: the tile and the pin are gray.
  final bool hasPlace;

  /// What is wrong (no place, the position could not be read). It takes the place of
  /// the line under the name, in the error color, and the card gets a line in the error
  /// color inside its edge. `null` means: nothing is wrong.
  final String? errorText;

  /// The small button on the right (*Use my position*), or `null` for none. Figma has
  /// the pill *Active Radar* in this place; the backend has no radar, so the card has the
  /// button that fills the place instead.
  final String? actionLabel;

  /// What the button does.
  final VoidCallback? onAction;

  /// `true`: the position is being read. The button shows a small spinner and does
  /// nothing.
  final bool isBusy;

  /// The narrowest card that keeps the button on the right of the texts. Only the
  /// narrowest phones (a 320 has 280 inside) are under it: they put the button under
  /// the texts, so the sentence keeps room for its words. A 360 or a 375 keep the card
  /// of Figma.
  static const double actionBesideMinWidth = 300;

  /// The width of the tile with the pin, and the space after it.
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
                    // Inside the edge: the line does not move the text.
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
                      // Under the texts, from their left edge.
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

/// The small button on the right of the card: a pill with a cyan word, or a small cyan
/// spinner while the position is being read.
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
