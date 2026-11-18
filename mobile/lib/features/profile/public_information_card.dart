import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/genre_chip.dart';
import 'profile_layer_card.dart';

class PublicInformationCard extends StatelessWidget {
  const PublicInformationCard({
    super.key,
    required this.bio,
    required this.genres,
    this.stats,
  });

  final String bio;

  final List<String> genres;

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

class _GenrePalette extends StatelessWidget {
  const _GenrePalette(this.genres);

  final List<String> genres;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
