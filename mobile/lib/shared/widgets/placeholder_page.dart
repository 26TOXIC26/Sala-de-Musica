import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({
    super.key,
    required this.title,
    required this.note,
    this.extra,
  });

  final String title;

  final String note;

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
              if (extra != null) ...[const SizedBox(height: 24), extra!],
            ],
          ),
        ),
      ),
    );
  }
}
