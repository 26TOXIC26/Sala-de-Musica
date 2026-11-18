import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/preserve_image_colors.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/status_pill.dart';

class LinkedAccountsCard extends StatelessWidget {
  const LinkedAccountsCard({
    super.key,
    this.googleLinked = false,
    this.email,
    this.onLinkGoogle,
    this.linking = false,
    this.webLinkButton,
  });

  final bool googleLinked;

  final String? email;

  final VoidCallback? onLinkGoogle;

  final bool linking;

  final Widget? webLinkButton;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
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

class _Provider extends StatelessWidget {
  const _Provider();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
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
