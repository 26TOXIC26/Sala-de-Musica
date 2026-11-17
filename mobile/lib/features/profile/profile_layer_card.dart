import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

/// The small icon in a square at the left of the title of a card.
class LayerIcon {
  const LayerIcon({
    required this.asset,
    required this.color,
    required this.background,
    required this.size,
  });

  /// The SVG file of `assets/icons`.
  final String asset;

  /// The color of the icon.
  final Color color;

  /// The color of the square.
  final Color background;

  /// The size of the square (Figma has 28 x 28, 22.39 x 28 and 22.88 x 32).
  final Size size;
}

/// The frame that the 3 cards of the Profile page share: the card (dark, round,
/// with a shadow), a row on top (an icon, a title, a small line, and a pill), and
/// the parts under it.
///
/// Figma: the 3 sections "LEVEL 1", "LEVEL 2" and "LEVEL 3" of the frame
/// `1:1569`. They are 350 wide, with 16 inside and 8 between the parts.
///
/// ```dart
/// ProfileLayerCard(
///   icon: LayerIcon(...),
///   title: 'Public Information',
///   subtitle: 'Broadcasted to all listeners & rooms',
///   pill: LayerPill(...),
///   children: [ProfileTextBox(bio)],
/// )
/// ```
class ProfileLayerCard extends StatelessWidget {
  const ProfileLayerCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.pill,
    required this.children,
  });

  final LayerIcon icon;

  /// The name of the layer.
  final String title;

  /// The small line under the title. It can take 2 lines.
  final String subtitle;

  /// The pill on the right of the title row (see [LayerPill]).
  final Widget pill;

  /// What is under the title row. 8 pixels of space are put between the parts.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppShadows.floating,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(icon: icon, title: title, subtitle: subtitle, pill: pill),
            for (final child in children) ...[const SizedBox(height: 8), child],
          ],
        ),
      ),
    );
  }
}

/// The icon square, the title with its small line, and the pill.
class _Header extends StatelessWidget {
  const _Header({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.pill,
  });

  final LayerIcon icon;
  final String title;
  final String subtitle;
  final Widget pill;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Figma: a square with round corners of 8, the icon in the middle.
        SizedBox(
          width: icon.size.width,
          height: icon.size.height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: icon.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: SvgPicture.asset(
                icon.asset,
                colorFilter: ColorFilter.mode(icon.color, BlendMode.srcIn),
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Figma: Inter Semi Bold 14 — 20, tracking 0.14.
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body14SemiBold.copyWith(
                  height: 20 / 14,
                  letterSpacing: 0.14,
                ),
              ),
              // Figma: Inter Regular 12 — 18, tracking 0.12, soft color. It
              // goes to a second line when the pill leaves too little room.
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.body12.copyWith(
                  letterSpacing: 0.12,
                  color: AppColors.textSoft,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        pill,
      ],
    );
  }
}

/// The small round label on the right of the title row (*Public*, *Friends
/// Only*, *Private · Only you*): an icon and a short text.
class LayerPill extends StatelessWidget {
  const LayerPill({
    super.key,
    required this.label,
    required this.iconAsset,
    required this.background,
    required this.foreground,
    this.shadow = false,
  });

  final String label;

  /// The SVG file of the small icon on the left of the text.
  final String iconAsset;

  /// The color of the pill.
  final Color background;

  /// The color of the icon and of the text.
  final Color foreground;

  /// `true`: a very light shadow under the pill (the two colored pills of
  /// Figma have it, the grey one does not).
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.all(Radius.circular(999)),
        boxShadow: shadow ? AppShadows.subtle : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              iconAsset,
              colorFilter: ColorFilter.mode(foreground, BlendMode.srcIn),
            ),
            const SizedBox(width: 4),
            // Figma: Inter Medium 12 — 16, tracking 0.24.
            Text(
              label,
              style: AppText.body12Medium.copyWith(
                height: 16 / 12,
                letterSpacing: 0.24,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A text in a dark box with round corners of 8 (the bio, the friends-only text,
/// the private notes).
///
/// Figma: Inter Regular 14 — 22.75; 8 at the sides and under, 6.75 above (the
/// first line has some air). Figma has no look for an empty text: ours is a short
/// sentence in the muted color.
class ProfileTextBox extends StatelessWidget {
  const ProfileTextBox(this.text, {super.key, this.emptyText});

  final String text;

  /// What the box says when the text is empty (or only spaces), in the muted
  /// color: *No bio yet.* `null` leaves the box empty.
  final String? emptyText;

  bool get isEmpty => text.trim().isEmpty;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceTextField,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6.75, 8, 8),
        child: Text(
          isEmpty ? (emptyText ?? '') : text,
          style: AppText.body14.copyWith(
            height: 22.75 / 14,
            color: isEmpty ? AppColors.textMuted : null,
          ),
        ),
      ),
    );
  }
}
