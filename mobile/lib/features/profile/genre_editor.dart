import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_tappable.dart';
import '../../shared/widgets/dashed_button.dart';
import '../../shared/widgets/status_pill.dart';

const List<String> defaultGenreSuggestions = [
  'House',
  'Jazz',
  'Lo-Fi',
  'Synthwave',
  'Hip-Hop',
  'Techno',
];

class GenreEditor extends StatelessWidget {
  const GenreEditor({
    super.key,
    required this.genres,
    required this.suggestions,
    this.onRemove,
    this.onAdd,
    this.onAddNew,
  });

  final List<String> genres;

  final List<String> suggestions;

  final ValueChanged<String>? onRemove;

  final ValueChanged<String>? onAdd;

  final VoidCallback? onAddNew;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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

class _GenreChip extends StatelessWidget {
  const _GenreChip(
    this.name, {
    required this.showX,
    required this.semanticsLabel,
    required this.onTap,
  });

  final String name;
  final bool showX;

  final String semanticsLabel;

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
      child: AppTappable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: pill,
      ),
    );
  }
}
