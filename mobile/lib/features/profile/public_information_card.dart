import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/genre_chip.dart';

/// The *Public Information* card of the Profile page: what every listener can
/// see. The first of the 3 layers of the subject (public, friends only, private).
///
/// Figma: "Section - LEVEL 1: Public Information" (`1:1630`), 350 wide: a title
/// with a globe and the pill *Public*, the bio in a dark box, and the genre chips
/// under *Signature Genre Palette*. The Figma card also has a row with 3 numbers
/// (rooms hosted, shared crates, followers): the app has no data for them, so
/// the row is not drawn.
class PublicInformationCard extends StatelessWidget {
  const PublicInformationCard({
    super.key,
    required this.bio,
    required this.genres,
  });

  /// The text that the person wrote about themself.
  final String bio;

  /// The names of the genres that the person likes.
  final List<String> genres;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.floating,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Header(),
            const SizedBox(height: 8),
            _BioBox(bio),
            const SizedBox(height: 8),
            _GenrePalette(genres),
          ],
        ),
      ),
    );
  }
}

/// The globe, the title with its small line, and the pill *Public*.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Figma: a dark square of 28 with round corners of 8.
        SizedBox(
          width: 28,
          height: 28,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfaceRaised,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/globe.svg',
                colorFilter: const ColorFilter.mode(
                  AppColors.accentCyan,
                  BlendMode.srcIn,
                ),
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
                'Public Information',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body14SemiBold.copyWith(
                  height: 20 / 14,
                  letterSpacing: 0.14,
                ),
              ),
              // Figma: Inter Regular 12 — 18, tracking 0.12, soft color.
              Text(
                'Broadcasted to all listeners & rooms',
                maxLines: 1,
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
        const _PublicPill(),
      ],
    );
  }
}

/// The small grey pill *Public*, with an eye.
class _PublicPill extends StatelessWidget {
  const _PublicPill();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              'assets/icons/eye_small.svg',
              colorFilter: const ColorFilter.mode(
                AppColors.textSoft,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(width: 4),
            // Figma: Inter Medium 12 — 16, tracking 0.24, soft color.
            Text(
              'Public',
              style: AppText.body12Medium.copyWith(
                height: 16 / 12,
                letterSpacing: 0.24,
                color: AppColors.textSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The bio, in a dark box with round corners of 8.
class _BioBox extends StatelessWidget {
  const _BioBox(this.bio);

  final String bio;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceTextField,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        // Figma: 6.75 above (the line has some air), 8 at the sides and under.
        padding: const EdgeInsets.fromLTRB(8, 6.75, 8, 8),
        // Figma: Inter Regular 14 — 22.75.
        child: Text(bio, style: AppText.body14.copyWith(height: 22.75 / 14)),
      ),
    );
  }
}

/// *Signature Genre Palette* and the chips under it.
class _GenrePalette extends StatelessWidget {
  const _GenrePalette(this.genres);

  final List<String> genres;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Figma: 4 pixels above the small title.
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Figma: Inter Medium 12 — 16, tracking 0.24, soft color.
          Text(
            'Signature Genre Palette',
            style: AppText.body12Medium.copyWith(
              height: 16 / 12,
              letterSpacing: 0.24,
              color: AppColors.textSoft,
            ),
          ),
          const SizedBox(height: 6),
          GenreChips(genres),
        ],
      ),
    );
  }
}
