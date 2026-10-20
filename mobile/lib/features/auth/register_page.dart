import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/labeled_divider.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/social_button.dart';

/// The Register page: a new user makes an account.
///
/// Figma: "Music Room — Register" (`17:48555`).
///
/// This is only the look (mini phase 1.5). The checks on the phone come in 1.6
/// and the call to the backend in 1.7, so the buttons do nothing yet.
class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // `SafeArea` keeps the page away from the notch and the home line.
      body: SafeArea(
        child: Column(
          children: [
            // Figma: the Top bar, with the back arrow and no profile button (a
            // person who has no account has no profile).
            AppTopBar(
              title: 'Create account',
              // The Welcome page does not exist yet (mini phase 1.17). Until
              // then the arrow goes to the Home tab.
              onBack: () => context.go(AppRoutes.home),
            ),
            // The page scrolls on a short screen, or when the keyboard is open.
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Introduction(),
                    const SizedBox(height: 24),
                    // Figma: the "Account details" group, 16 pixels between
                    // the fields.
                    const AppTextField(
                      label: 'Display name',
                      hintText: 'Your name',
                      keyboardType: TextInputType.name,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 16),
                    const AppTextField(
                      label: 'Email',
                      hintText: 'you@example.com',
                      keyboardType: TextInputType.emailAddress,
                      // No spelling help for an email address.
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 16),
                    const AppTextField(
                      label: 'Password',
                      hintText: 'Create a password',
                      helperText: 'At least 8 characters',
                      isPassword: true,
                      textInputAction: TextInputAction.done,
                    ),
                    const SizedBox(height: 24),
                    // The look of an active button, with an empty action. Mini
                    // phases 1.6 and 1.7 give it its work.
                    PrimaryButton(label: 'Create account', onPressed: () {}),
                    const SizedBox(height: 24),
                    const _SocialSignIn(),
                    const SizedBox(height: 24),
                    const _LogInLine(),
                    const SizedBox(height: 24),
                    const _TermsLine(),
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

/// The title and the short text under it.
///
/// Figma: the "Introduction" frame, 10 pixels between the two texts.
class _Introduction extends StatelessWidget {
  const _Introduction();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Figma: Title/28/SemiBold, and the word "room" in the italic style
        // and the cyan color.
        Text.rich(
          TextSpan(
            style: AppText.title28,
            children: [
              const TextSpan(text: 'Join the '),
              TextSpan(
                text: 'room',
                style: AppText.title28Italic.copyWith(
                  color: AppColors.actionPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Figma: Body/14/Regular — 22, soft color.
        Text(
          'Create an account to vote on tracks and build playlists with '
          'friends.',
          style: AppText.body14.copyWith(color: AppColors.textSoft),
        ),
      ],
    );
  }
}

/// The line "OR CONNECT WITH" and the Google and Facebook buttons.
///
/// Figma: the "Social sign in" frame: 20 pixels between the line and the
/// buttons, 12 pixels between the two buttons. The buttons do nothing yet
/// (mini phase 1.18).
class _SocialSignIn extends StatelessWidget {
  const _SocialSignIn();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const LabeledDivider(label: 'OR CONNECT WITH'),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: SocialButton(
                provider: SocialProvider.google,
                onPressed: () {},
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SocialButton(
                provider: SocialProvider.facebook,
                onPressed: () {},
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// "Already have an account? Log in", in the middle.
///
/// Figma: Body/12/Regular — 18 in the soft color, and "Log in" in the Medium
/// weight and the cyan color. The Log in page does not exist yet, so for now
/// it is only text. (It becomes a link when that page is built.)
class _LogInLine extends StatelessWidget {
  const _LogInLine();

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      textAlign: TextAlign.center,
      TextSpan(
        style: AppText.body12.copyWith(color: AppColors.textSoft),
        children: [
          const TextSpan(text: 'Already have an account? '),
          TextSpan(
            text: 'Log in',
            style: AppText.body12Medium.copyWith(color: AppColors.accentCyan),
          ),
        ],
      ),
    );
  }
}

/// "By continuing, you agree to our Terms and Privacy.", in the middle.
///
/// Figma: Body/12/Regular — 18. The words "Terms" and "Privacy." are in the
/// main text color. The plan has no Terms page, so they are not links.
class _TermsLine extends StatelessWidget {
  const _TermsLine();

  @override
  Widget build(BuildContext context) {
    final soft = AppText.body12.copyWith(color: AppColors.textSoft);
    final strong = AppText.body12.copyWith(color: AppColors.textPrimary);

    return Text.rich(
      textAlign: TextAlign.center,
      TextSpan(
        style: soft,
        children: [
          const TextSpan(text: 'By continuing, you agree to our '),
          TextSpan(text: 'Terms', style: strong),
          const TextSpan(text: ' and '),
          TextSpan(text: 'Privacy.', style: strong),
        ],
      ),
    );
  }
}
