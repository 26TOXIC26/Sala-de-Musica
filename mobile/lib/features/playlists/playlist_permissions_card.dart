import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/switch_row.dart';

class PlaylistPermissionsCard extends StatelessWidget {
  const PlaylistPermissionsCard({
    super.key,
    required this.isPublic,
    required this.onlyInvitedCanEdit,
    required this.onPublicChanged,
    required this.onOnlyInvitedChanged,
  });

  final bool isPublic;
  final bool onlyInvitedCanEdit;

  final ValueChanged<bool>? onPublicChanged;
  final ValueChanged<bool>? onOnlyInvitedChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceTextField,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchRow(
              title: 'Public playlist',
              subtitle: 'Everyone can find and listen.',
              value: isPublic,
              onChanged: onPublicChanged,
            ),
            const SizedBox(height: 20),
            const SizedBox(
              height: 1,
              child: ColoredBox(color: AppColors.surfaceRaised),
            ),
            const SizedBox(height: 20),
            SwitchRow(
              title: 'Only invited people can edit',
              subtitle: 'Everyone else can only listen.',
              value: onlyInvitedCanEdit,
              onChanged: onOnlyInvitedChanged,
            ),
          ],
        ),
      ),
    );
  }
}
