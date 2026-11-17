import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/preserve_image_colors.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/status_pill.dart';

/// The "Linked accounts" card of the Settings page.
///
/// Figma: "Linked accounts" (`17:49340`). It has one row for Google. (Figma has a
/// Facebook row too; we dropped it, decision D2.)
///
/// - A Google that is **linked** shows the green pill *Linked*, and under it the
///   email ([email]): 50 pixels high.
/// - A Google that is **not linked** shows the small button *Link* ([onLinkGoogle])
///   at the right, like the Facebook row of Figma: 32 pixels high.
class LinkedAccountsCard extends StatelessWidget {
  const LinkedAccountsCard({
    super.key,
    this.googleLinked = false,
    this.email,
    this.onLinkGoogle,
  });

  /// Is the Google account linked to this account?
  final bool googleLinked;

  /// The email that is written under *Google* when it is linked.
  final String? email;

  /// What the button *Link* does. `null` makes it pale.
  final VoidCallback? onLinkGoogle;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        // As high as its content (a card does not fill the page).
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Linked accounts', style: AppText.title18),
          const SizedBox(height: 16),
          if (googleLinked)
            _LinkedRow(email: email)
          else
            _LinkRow(onLink: onLinkGoogle),
        ],
      ),
    );
  }
}

/// The logo of Google (16 x 16) and its name, 12 pixels apart.
class _Provider extends StatelessWidget {
  const _Provider();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // The logo of Google has its own colors: they stay in light mode.
        PreserveImageColors(
          child: SvgPicture.asset(
            'assets/icons/google_logo.svg',
            width: 16,
            height: 16,
          ),
        ),
        const SizedBox(width: 12),
        Text('Google', style: AppText.body14Medium),
      ],
    );
  }
}

/// Google is linked: the name, the pill, and the email under them.
class _LinkedRow extends StatelessWidget {
  const _LinkedRow({this.email});

  final String? email;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: _Provider()),
            StatusPill.success(text: 'Linked'),
          ],
        ),
        if (email != null) ...[
          const SizedBox(height: 6),
          Text(
            email!,
            style: AppText.body12.copyWith(color: AppColors.textSoft),
          ),
        ],
      ],
    );
  }
}

/// Google is not linked: the name and the small button *Link*.
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.onLink});

  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: _Provider()),
        PrimaryButton(
          label: 'Link',
          size: AppButtonSize.small,
          onPressed: onLink,
        ),
      ],
    );
  }
}
