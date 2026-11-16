import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_tappable.dart';
import '../../shared/widgets/dashed_button.dart';
import '../../shared/widgets/status_pill.dart';

/// The genres that the Edit profile page suggests (Figma: the chips under
/// *Suggestions*). The ones that the user already has are left out.
const List<String> defaultGenreSuggestions = [
  'House',
  'Jazz',
  'Lo-Fi',
  'Synthwave',
  'Hip-Hop',
  'Techno',
];

/// The block *Music taste* of the public card of the Edit profile page: the
/// genres of the user as chips with an "x", the dashed button *+ Add genre*, and
/// *Suggestions* (chips that add a genre with a tap).
///
/// Figma: the frames "Music taste", "Add genre" and "Genre suggestions" of the
/// frame `17:48919`. The parts are 16 pixels apart, the chips 8.
///
/// A chip only reacts when its callback is given ([onRemove], [onAdd]); without
/// them the block is only a picture (the look of mini phase 2.9).
class GenreEditor extends StatelessWidget {
  const GenreEditor({
    super.key,
    required this.genres,
    required this.suggestions,
    this.onRemove,
    this.onAdd,
    this.onAddNew,
  });

  /// The genres of the user.
  final List<String> genres;

  /// The genres that the app suggests (the ones that the user has are not in
  /// this list).
  final List<String> suggestions;

  /// What a tap on the "x" of a genre does.
  final ValueChanged<String>? onRemove;

  /// What a tap on a suggestion does.
  final ValueChanged<String>? onAdd;

  /// What the button *+ Add genre* does.
  final VoidCallback? onAddNew;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Figma: Body/12/Medium — 18, soft color.
        Text(
          'Music taste',
          style: AppText.body12Medium.copyWith(color: AppColors.textSoft),
        ),
        if (genres.isNotEmpty) ...[
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final genre in genres)
                _GenreChip(
                  genre,
                  showX: true,
                  semanticsLabel: 'Remove $genre',
                  onTap: onRemove == null ? null : () => onRemove!(genre),
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        DashedButton(label: '+ Add genre', onPressed: onAddNew),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 16),
          // Figma: Body/12/Regular — 18, soft color.
          Text(
            'Suggestions',
            style: AppText.body12.copyWith(color: AppColors.textSoft),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final genre in suggestions)
                _GenreChip(
                  genre,
                  showX: false,
                  semanticsLabel: 'Add $genre',
                  onTap: onAdd == null ? null : () => onAdd!(genre),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// A genre: the pill of the design in the chip color, with an "x" before the
/// name when it can be removed.
class _GenreChip extends StatelessWidget {
  const _GenreChip(
    this.name, {
    required this.showX,
    required this.semanticsLabel,
    required this.onTap,
  });

  final String name;
  final bool showX;

  /// What a screen reader says (*Remove Soul*, *Add Jazz*).
  final String semanticsLabel;

  /// `null`: the chip does nothing.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pill = StatusPill(
      text: name,
      background: AppColors.surfaceChip,
      color: AppColors.textSoft,
      leading: showX
          ? const StatusPillIcon('assets/icons/x.svg', AppColors.textSoft)
          : null,
    );
    if (onTap == null) return pill;
    return Semantics(
      button: true,
      label: semanticsLabel,
      excludeSemantics: true,
      onTap: onTap,
      // The hand of the mouse, and the Tab and Enter keys of a computer.
      child: AppTappable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: pill,
      ),
    );
  }
}
