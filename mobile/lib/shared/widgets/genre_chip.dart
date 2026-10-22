import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// A small round label with the name of a music genre ("Soul").
///
/// Figma: the chips of the *Signature Genre Palette* on the Profile page: 24
/// pixels high, 10 pixels at the sides, as wide as the text.
class GenreChip extends StatelessWidget {
  const GenreChip(this.label, {super.key});

  /// The name of the genre.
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
        // Figma: Inter Medium 12 — 16, tracking 0.24.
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

/// Genre chips one after the other, on as many lines as they need (6 pixels
/// between them, in both directions).
class GenreChips extends StatelessWidget {
  const GenreChips(this.genres, {super.key});

  /// The names of the genres, in the order to show them.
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
