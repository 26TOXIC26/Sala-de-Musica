import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// A small cyan label and a title above a part of the Profile page, with something on the
/// right when [trailing] is given.
///
/// Figma: "Privacy Tier Architecture Overview Header" (*PRIVACY ARCHITECTURE*, *Information
/// Access Layers*) and the title of `1:1792` (*CRATE COLLECTION*, *Curated Vinyl Crates*,
/// *View all (12)* in the middle of the height on the right). 4 above the label.
class ProfileSectionTitle extends StatelessWidget {
  const ProfileSectionTitle({
    super.key,
    required this.label,
    required this.title,
    this.trailing,
  });

  /// The small label, in capital letters (*CRATE COLLECTION*).
  final String label;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Figma: 4 pixels above the label.
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Figma: Label/12/Medium — 16 tracking 0.6, in cyan.
                Text(
                  label,
                  style: AppText.label.copyWith(color: AppColors.accentCyan),
                ),
                // Figma: Plus Jakarta Sans SemiBold 18 — 24, tracking -0.09.
                Text(
                  title,
                  style: AppText.title18.copyWith(
                    height: 24 / 18,
                    letterSpacing: -0.09,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
