import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

class GenreChip extends StatelessWidget {
  const GenreChip(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          label,
          maxLines: 1,
          style: AppText.body12Medium.copyWith(
            height: 16 / 12,
            letterSpacing: 0.24,
          ),
        ),
      ),
    );
  }
}

class GenreChips extends StatelessWidget {
  const GenreChips(this.genres, {super.key});

  final List<String> genres;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [for (final genre in genres) GenreChip(genre)],
    );
  }
}
