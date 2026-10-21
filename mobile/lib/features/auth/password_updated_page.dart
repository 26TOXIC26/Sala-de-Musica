import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/primary_button.dart';

/// The page that says the password was changed. It opens after a good reset on
/// the Reset password page.
///
/// Figma: "Music Room — Password updated" (`17:48854`): a green round badge with
/// a check mark, the title *Password updated*, a short text, and the big button
/// *Back to log in*. The back arrow of the top bar goes to Log in too: going back
/// to the form would only show a code that is already used.
class PasswordUpdatedPage extends StatelessWidget {
  const PasswordUpdatedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              title: 'Password updated',
              onBack: () => context.go(AppRoutes.login),
            ),
            Expanded(
              child: SingleChildScrollView(
                // Figma: 160 pixels under the top bar, 32 pixels between the
                // message and the button.
                padding: const EdgeInsets.fromLTRB(20, 160, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Confirmation(),
                    const SizedBox(height: 32),
                    PrimaryButton(
                      label: 'Back to log in',
                      onPressed: () => context.go(AppRoutes.login),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The badge, the title and the text, in the middle, 24 pixels apart.
///
/// Figma: the "Success confirmation" frame.
class _Confirmation extends StatelessWidget {
  const _Confirmation();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Figma: a round badge of 96 in the green tint, with a check mark of 40.
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surfaceSuccessTint,
          ),
          child: SizedBox(
            width: 96,
            height: 96,
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/check_badge.svg',
                width: 40,
                height: 40,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        // Figma: Title/28/SemiBold, and the word "updated" in the italic style
        // and the cyan color.
        Text.rich(
          textAlign: TextAlign.center,
          TextSpan(
            style: AppText.title28,
            children: [
              const TextSpan(text: 'Password '),
              TextSpan(
                text: 'updated',
                style: AppText.title28Italic.copyWith(
                  color: AppColors.actionPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        // Figma: Body/14/Regular — 22 in the soft color.
        Text(
          'You can now log in with your new password.',
          textAlign: TextAlign.center,
          style: AppText.body14.copyWith(color: AppColors.textSoft),
        ),
      ],
    );
  }
}
