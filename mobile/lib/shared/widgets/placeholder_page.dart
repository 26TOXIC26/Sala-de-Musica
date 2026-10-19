import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// A page with only a title and a short note.
///
/// We use it for the tabs that are not built yet. Each real page replaces it
/// in its own mini phase.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({
    super.key,
    required this.title,
    required this.note,
    this.extra,
  });

  /// The big title in the middle.
  final String title;

  /// A short line under the title: what will come here.
  final String note;

  /// Something more under the note (optional).
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: AppText.title28),
              const SizedBox(height: 8),
              Text(
                note,
                textAlign: TextAlign.center,
                style: AppText.body14.copyWith(color: AppColors.textSoft),
              ),
              // `...[ ]` puts several widgets in the list, only if the `if` is true.
              if (extra != null) ...[const SizedBox(height: 24), extra!],
            ],
          ),
        ),
      ),
    );
  }
}
