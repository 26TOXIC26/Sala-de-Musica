import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// A cyan spinner while a list comes, with 16 above and under it. A screen reader says
/// [label] (*Loading the rooms*).
///
/// Figma has no look for a list that waits: this is the one of the app (Home, Profile).
class ListSpinner extends StatelessWidget {
  const ListSpinner(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: CircularProgressIndicator(
          color: AppColors.accentCyan,
          semanticsLabel: label,
        ),
      ),
    );
  }
}

/// A short sentence when a list is empty (*No public playlists yet.*): the chip color,
/// corners of 12, 16 inside, the words soft in the middle.
///
/// Figma has no look for an empty list: this is the one of the app (Home, Profile).
class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppText.body14.copyWith(color: AppColors.textSoft),
        ),
      ),
    );
  }
}
