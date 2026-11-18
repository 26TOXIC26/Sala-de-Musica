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
///   at the right, like the Facebook row of Figma: 32 pixels high. On the web only the
///   button that Google draws can start the sign-in of Google: [webLinkButton] is then
///   shown under the row, in place of *Link*.
class LinkedAccountsCard extends StatelessWidget {
  const LinkedAccountsCard({
    super.key,
    this.googleLinked = false,
    this.email,
    this.onLinkGoogle,
    this.linking = false,
    this.webLinkButton,
  });

  /// Is the Google account linked to this account?
  final bool googleLinked;

  /// The email that is written under *Google* when it is linked.
  final String? email;

  /// What the button *Link* does. `null` makes it pale.
  final VoidCallback? onLinkGoogle;

  /// `true` while the link works: the button *Link* shows a spinner.
  final bool linking;

  /// The button that Google draws (the web), shown under the row in place of *Link*.
  final Widget? webLinkButton;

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
            _LinkRow(
              onLink: onLinkGoogle,
              linking: linking,
              webButton: webLinkButton,
            ),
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

/// Google is not linked: the name and the small button *Link* (or, on the web, the
/// button that Google draws, under the name).
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.onLink, this.linking = false, this.webButton});

  final VoidCallback? onLink;
  final bool linking;
  final Widget? webButton;

  @override
  Widget build(BuildContext context) {
    final web = webButton;
    if (web != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [const _Provider(), const SizedBox(height: 12), web],
      );
    }
    return Row(
      children: [
        const Expanded(child: _Provider()),
        PrimaryButton(
          label: 'Link',
          size: AppButtonSize.small,
          isLoading: linking,
          onPressed: onLink,
        ),
      ],
    );
  }
}
