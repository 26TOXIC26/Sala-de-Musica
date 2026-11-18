import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/status_pill.dart';
import 'profile_layer_card.dart';

class PrivateVaultCard extends StatelessWidget {
  const PrivateVaultCard({
    super.key,
    required this.notes,
    required this.maskedEmail,
    this.onManageDevices,
  });

  final String notes;

  final String maskedEmail;

  final VoidCallback? onManageDevices;

  @override
  Widget build(BuildContext context) {
    return ProfileLayerCard(
      icon: const LayerIcon(
        asset: 'assets/icons/vault.svg',
        color: AppColors.textOnPrimary,
        background: AppColors.statusWarning,
        size: Size(22.88, 32),
      ),
      title: 'Private Vault',
      subtitle: 'Private notes & account security',
      pill: const LayerPill(
        label: 'Private · Only you',
        iconAsset: 'assets/icons/lock_small.svg',
        background: AppColors.statusWarning,
        foreground: AppColors.textOnPrimary,
        shadow: true,
      ),
      children: [
        ProfileTextBox(notes, emptyText: 'No private notes yet.'),
        if (onManageDevices case final onManageDevices?)
          ManageDevicesLink(onPressed: onManageDevices),
        _SecurityEmailRow(maskedEmail),
      ],
    );
  }
}

class _SecurityEmailRow extends StatelessWidget {
  const _SecurityEmailRow(this.maskedEmail);

  final String maskedEmail;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceTextField,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            SvgPicture.asset(
              'assets/icons/mail_small.svg',
              colorFilter: const ColorFilter.mode(
                AppColors.textSoft,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Account Security Email',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body12Medium.copyWith(
                      height: 16 / 12,
                      letterSpacing: 0.24,
                      color: AppColors.textSoft,
                    ),
                  ),
                  Text(
                    maskedEmail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body14SemiBold.copyWith(
                      height: 16 / 14,
                      letterSpacing: 0.28,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusPill.success(text: 'Verified'),
          ],
        ),
      ),
    );
  }
}

class ManageDevicesLink extends StatelessWidget {
  const ManageDevicesLink({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: 'Manage Delegated Control',
      onTap: onPressed,
      child: ExcludeSemantics(
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Manage Delegated Control',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body12Medium.copyWith(
                        height: 16 / 12,
                        letterSpacing: 0.24,
                        color: AppColors.actionPrimary,
                      ),
                    ),
                  ),
                  SvgPicture.asset(
                    'assets/icons/arrow_right_9.svg',
                    height: 9.3333,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
