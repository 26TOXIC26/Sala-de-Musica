import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/status_pill.dart';
import 'profile_layer_card.dart';

/// The *Private Vault* card of the Profile page: what only the person can see
/// (the third of the 3 layers of the subject).
///
/// Figma: "Section - LEVEL 3: Private Information & Connected Devices"
/// (`1:1735`), 350 wide: a title with a light cyan icon and the pill *Private ·
/// Only you*. Under it Figma has the list of the connected sound systems (no data
/// in the backend yet) and a row with the security email. The app puts the
/// private notes (`private_notes`) in the dark box instead of the devices, and
/// keeps the row of the email. Its small line says what the card really holds
/// (*Private notes & account security*; Figma: *Hardware routes & authenticated
/// credentials*). Since 7.3 the link *Manage Delegated Control* (Figma `1:1775`, the
/// end of the devices box) opens the devices page; Figma adds *& Master Handoff*,
/// which the app does not have.
class PrivateVaultCard extends StatelessWidget {
  const PrivateVaultCard({
    super.key,
    required this.notes,
    required this.maskedEmail,
    this.onManageDevices,
  });

  /// The notes that nobody else can read.
  final String notes;

  /// The email of the person with the middle hidden, like `m***@studio.cc`.
  final String maskedEmail;

  /// What the link *Manage Delegated Control* does. `null` means: no link.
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
        // The light cyan of the design, with the dark text of the buttons.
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

/// The row *Account Security Email*: a small icon, the name of the row, the
/// email with its middle hidden, and a green pill that says the email is
/// verified (Figma has a button *Verify* there, for an email that is not
/// verified: a user who is logged in always has a verified email).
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
                  // Figma: Inter Medium 12 — 16, tracking 0.24, soft color.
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
                  // Figma: Inter Semi Bold 14 — 16, tracking 0.28.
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

/// The link *Manage Delegated Control*: it opens the devices page.
///
/// Figma: `1:1775`, 20 high: 4 above, the words in cyan (Inter Medium 12, a line of 16,
/// tracking 0.24) on the left and a small arrow (9.3) on the right. The whole row is the
/// button.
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
