import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/link_button.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/social_sign_in.dart';
import '../../shared/widgets/text_with_link.dart';

/// What can go wrong when a user logs in. The page shows a banner for it.
enum LoginProblem {
  /// The backend said: wrong email or password. The banner is an error, and
  /// the two fields get the error line.
  wrongPassword,

  /// The backend said: the email is not verified yet. The banner is a warning
  /// with the link *Verify now*.
  notVerified;

  /// Reads the name that a debug address uses: `/login?problem=wrong-password`
  /// or `/login?problem=not-verified`. Anything else gives `null`.
  static LoginProblem? fromAddressName(String? name) {
    switch (name) {
      case 'wrong-password':
        return LoginProblem.wrongPassword;
      case 'not-verified':
        return LoginProblem.notVerified;
    }
    return null;
  }
}

/// The Log in page: a user with an account comes back.
///
/// Figma: "Music Room — Log in" (`17:48605`), with the variants "wrong
/// password" (`17:48649`) and "email not verified" (`17:48697`).
///
/// This is only the look (mini phase 1.11). Nothing is checked or sent yet: the
/// work with the backend comes in 1.12, and the buttons do nothing. A banner shows
/// only when the page is made with a [problem]; for now that is only to look at
/// it (in 1.12 the answer of the backend decides).
class LoginPage extends StatelessWidget {
  const LoginPage({super.key, this.problem});

  /// The banner to show, or `null` for none.
  final LoginProblem? problem;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Figma: the Top bar, with the back arrow and no profile button.
            AppTopBar(
              title: 'Log in',
              // The Welcome page does not exist yet (mini phase 1.17). Until
              // then the arrow goes to the Home tab.
              onBack: () => context.go(AppRoutes.home),
            ),
            Expanded(
              child: SingleChildScrollView(
                // Figma: 44 pixels under the top bar, 24 pixels between the
                // groups.
                padding: const EdgeInsets.fromLTRB(20, 44, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Title(),
                    // The banner sits under the title, 24 pixels from it and
                    // from the fields.
                    if (problem != null) ...[
                      const SizedBox(height: 24),
                      _banner(problem!),
                    ],
                    const SizedBox(height: 24),
                    // Figma: the "Credentials" group, 16 pixels between its
                    // parts. For a wrong password both fields have the error
                    // line (and no message: the banner says it).
                    AppTextField(
                      label: 'Email',
                      hintText: 'you@example.com',
                      hasError: problem == LoginProblem.wrongPassword,
                      keyboardType: TextInputType.emailAddress,
                      // No spelling help for an email address.
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Password',
                      hintText: 'Enter your password',
                      hasError: problem == LoginProblem.wrongPassword,
                      isPassword: true,
                      textInputAction: TextInputAction.done,
                    ),
                    const SizedBox(height: 16),
                    // Figma: the link is on the left. The Forgot password page
                    // comes in mini phase 1.15.
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () {},
                        style: linkButtonStyle,
                        child: const Text('Forgot password?'),
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Mini phase 1.12 gives the big button its work.
                    PrimaryButton(label: 'Log in', onPressed: () {}),
                    const SizedBox(height: 24),
                    // The buttons do nothing yet (mini phase 1.18).
                    SocialSignIn(onGoogle: () {}, onFacebook: () {}),
                    const SizedBox(height: 24),
                    TextWithLink(
                      text: 'New here? ',
                      linkLabel: 'Create account',
                      onPressed: () => context.go(AppRoutes.register),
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

  /// The banner of a problem.
  Widget _banner(LoginProblem problem) {
    switch (problem) {
      case LoginProblem.wrongPassword:
        return const AppBanner(
          kind: AppBannerKind.error,
          message: 'Wrong email or password.',
        );
      case LoginProblem.notVerified:
        return AppBanner(
          kind: AppBannerKind.warning,
          message: 'Your email is not verified yet. Check your inbox.',
          linkLabel: 'Verify now',
          // Mini phase 1.12 opens the Verify page with it.
          onLinkPressed: () {},
        );
    }
  }
}

/// "Welcome back", with the word "back" in italic and cyan.
///
/// Figma: the "Introduction" frame (only a title). Title/28/SemiBold.
class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: AppText.title28,
        children: [
          const TextSpan(text: 'Welcome '),
          TextSpan(
            text: 'back',
            style: AppText.title28Italic.copyWith(
              color: AppColors.actionPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
