import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/genre_chip.dart';
import 'profile_layer_card.dart';

/// The *Public Information* card of the Profile page: what every listener can
/// see. The first of the 3 layers of the subject (public, friends only, private).
///
/// Figma: "Section - LEVEL 1: Public Information" (`1:1630`), 350 wide: a title
/// with a globe and the pill *Public*, the bio in a dark box, and the genre chips
/// under *Signature Genre Palette*. Between the bio and the genres, 8 apart, the
/// row of numbers when [stats] is given (see `ProfileStatsRow`).
class PublicInformationCard extends StatelessWidget {
  const PublicInformationCard({
    super.key,
    required this.bio,
    required this.genres,
    this.stats,
  });

  /// The text that the person wrote about themself.
  final String bio;

  /// The names of the genres that the person likes.
  final List<String> genres;

  /// The row of numbers (rooms hosted, shared crates, friends). `null`: no row.
  final Widget? stats;

  @override
  Widget build(BuildContext context) {
    return ProfileLayerCard(
      icon: const LayerIcon(
        asset: 'assets/icons/globe.svg',
        color: AppColors.accentCyan,
        background: AppColors.surfaceRaised,
        size: Size(28, 28),
      ),
      title: 'Public Information',
      subtitle: 'Broadcasted to all listeners & rooms',
      pill: const LayerPill(
        label: 'Public',
        iconAsset: 'assets/icons/eye_small.svg',
        background: AppColors.surfaceRaised,
        foreground: AppColors.textSoft,
      ),
      children: [
        ProfileTextBox(bio, emptyText: 'No bio yet.'),
        ?stats,
        _GenrePalette(genres),
      ],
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
          if (genres.isEmpty)
            // Figma has no look for it: a short sentence, muted.
            Text(
              'No genres yet.',
              style: AppText.body12.copyWith(color: AppColors.textMuted),
            )
          else
            GenreChips(genres),
        ],
      ),
    );
  }
}
