import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../data/google_sign_in_service.dart';
import '../../data/social_login.dart';
import '../../shared/widgets/google_web_button.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/secondary_button.dart';
import '../../shared/widgets/social_button.dart';
import '../../shared/widgets/social_sign_in.dart';
import 'welcome_hero.dart';
import 'welcome_teaser_card.dart';

/// The Welcome page: where a user who is not signed in lands.
///
/// Figma: "Music Room — Welcome & Auth" (`1:2487`), 390 x 929.5: a big picture
/// card, the headline, a teaser card, the button *Create account*, the button
/// *Log in with Email*, the Google and Facebook buttons, and the fine print. It
/// is higher than a phone screen, so the page scrolls.
///
/// - *Create account* opens Register, and *Log in with Email* opens Log in.
/// - Google and Facebook sign the user in (mini phase 1.18): outside the release
///   app with the dev token (see `DevSocialTokenSource`), and with the real
///   Google token from mini phase 1.20. A problem shows in a snack bar, because
///   the design has no place for a banner here.
/// - The teaser card and the numbers in the picture are not real data (see
///   [WelcomeTeaserCard]).
///
/// This frame is one of the first frames of the design, so it uses raw text
/// values (a Bold headline, letter spacings like 0.14) and a few colors that the
/// newer frames do not use. We copy them as they are.
class WelcomePage extends ConsumerStatefulWidget {
  const WelcomePage({super.key});

  @override
  ConsumerState<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends ConsumerState<WelcomePage> {
  /// The provider whose sign-in works now, or `null`.
  SocialProvider? _signingIn;

  /// What a button of Google or Facebook does.
  Future<void> _signInWith(SocialProvider provider) {
    return _runSocial(
      provider,
      (login) => login.run(provider.name, stillHere: () => mounted),
    );
  }

  /// The button that Google draws (the web) gave an ID token by itself.
  Future<void> _signInWithGoogleToken(String token) {
    return _runSocial(
      SocialProvider.google,
      (login) => login.runWithToken('google', token, stillHere: () => mounted),
    );
  }

  /// The Google button of the web, or `null` when there is none (a phone, or no
  /// Google client ID).
  GoogleWebSignIn? _googleWeb() {
    final google = ref.watch(googleSignInServiceProvider);
    if (google == null || !google.needsRenderedButton) return null;
    return GoogleWebSignIn(
      ready: google.ready,
      tokens: google.tokens,
      onToken: _signInWithGoogleToken,
    );
  }

  /// Runs a sign-in ([start]) and shows what came out of it.
  Future<void> _runSocial(
    SocialProvider provider,
    Future<SocialLoginResult> Function(SocialLogin login) start,
  ) async {
    // A second tap while we wait must not start a second sign-in.
    if (_signingIn != null) return;
    setState(() => _signingIn = provider);

    final result = await start(ref.read(socialLoginProvider));

    // The user may have left the page while we waited. (A page that is gone
    // cannot use `context` or `ref`.)
    if (!mounted) return;
    setState(() => _signingIn = null);

    switch (result.outcome) {
      case SocialLoginOutcome.signedIn:
        context.go(AppRoutes.home);
      case SocialLoginOutcome.unavailable:
      case SocialLoginOutcome.failed:
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(result.message!)));
      case SocialLoginOutcome.abandoned:
      case SocialLoginOutcome.cancelled:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          // Figma: 20 pixels on each side. Under the last line there are 24
          // pixels.
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const WelcomeHero(),
              const SizedBox(height: 24),
              const _Headline(),
              // Figma: the copy box is 46 pixels high (Flutter also rounds the 2
              // lines of 22.75 up to 46), with 0.625 under it, and then 24.
              const SizedBox(height: 24.625),
              const WelcomeTeaserCard(),
              const SizedBox(height: 28),
              PrimaryButton(
                label: 'Create account',
                iconAsset: 'assets/icons/music_note.svg',
                gap: 8,
                // Figma: a raw letter spacing of this frame.
                letterSpacing: 0.35,
                onPressed: () => context.go(AppRoutes.register),
              ),
              const SizedBox(height: 12),
              SecondaryButton(
                kind: SecondaryButtonKind.card,
                label: 'Log in with Email',
                iconAsset: 'assets/icons/envelope.svg',
                iconColor: AppColors.textSoft,
                gap: 8,
                letterSpacing: 0.14,
                onPressed: () => context.go(AppRoutes.login),
              ),
              // Figma: the line "OR CONNECT WITH" is in the middle of a box of
              // 32 pixels, so the block starts 20.5 pixels under the button.
              const SizedBox(height: 20.5),
              SocialSignIn(
                // While one sign-in works, the buttons ignore taps.
                onGoogle: _signingIn == null
                    ? () => _signInWith(SocialProvider.google)
                    : null,
                onFacebook: _signingIn == null
                    ? () => _signInWith(SocialProvider.facebook)
                    : null,
                loading: _signingIn,
                googleWeb: _googleWeb(),
                dividerColor: AppColors.textMuted,
                dividerGap: 16,
                buttonBackground: AppColors.surfaceChip,
              ),
              const SizedBox(height: 32.5),
              const _FinePrint(),
              // Ways to pages that have no other way in yet, only for us. They
              // are under the design, and they are not in the release app.
              if (!kReleaseMode) ...[
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => context.go(AppRoutes.settings),
                  child: const Text('Open Settings (/settings)'),
                ),
                TextButton(
                  onPressed: () => context.go(AppRoutes.styleGuide),
                  child: const Text('Open the style guide (/dev)'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// *Music sounds better together.* and the text under it.
///
/// Figma: "Editorial Headline & Copy". The title is Plus Jakarta Sans Bold 28
/// (a line of 35, tracking -0.7) with *together.* in italic and cyan. The text
/// is Inter Regular 14 with a line of 22.75.
class _Headline extends StatelessWidget {
  const _Headline();

  @override
  Widget build(BuildContext context) {
    final title = AppText.title28.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: -0.7,
      height: 35 / 28,
    );

    return Padding(
      // Figma: the texts are 4 pixels inside the page.
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              style: title,
              children: [
                const TextSpan(text: 'Music sounds better\n'),
                TextSpan(
                  text: 'together.',
                  style: AppText.title28Italic.copyWith(
                    color: AppColors.actionPrimary,
                    letterSpacing: -0.7,
                    height: 35 / 28,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6.875),
          Text(
            'Democratic listening sessions, shared live queues,\n'
            'and delegated sound control for real-world spaces.',
            style: AppText.body14.copyWith(
              color: AppColors.textSoft,
              height: 22.75 / 14,
            ),
          ),
        ],
      ),
    );
  }
}

/// *By continuing, you agree to our Terms and Privacy Architecture.* and the
/// line with the lock under it. Both are in the middle.
///
/// Figma: "Trust & Architecture Fine Print". The underlined words look like
/// links, but the plan has no Terms or Privacy page, so they do nothing.
class _FinePrint extends StatelessWidget {
  const _FinePrint();

  @override
  Widget build(BuildContext context) {
    // Figma: Inter Regular 12, tracking 0.12, a line of 15.
    final soft = AppText.body12.copyWith(
      color: AppColors.textMuted,
      letterSpacing: 0.12,
      height: 15 / 12,
    );
    final link = soft.copyWith(
      color: AppColors.textPrimary,
      decoration: TextDecoration.underline,
    );

    return Column(
      children: [
        Padding(
          // Figma: 16 pixels on each side of the text.
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text.rich(
            textAlign: TextAlign.center,
            TextSpan(
              style: soft,
              children: [
                const TextSpan(text: 'By continuing, you agree to our '),
                TextSpan(text: 'Terms', style: link),
                const TextSpan(text: ' and '),
                TextSpan(text: 'Privacy Architecture', style: link),
                const TextSpan(text: '.'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset('assets/icons/lock.svg'),
            const SizedBox(width: 6),
            // On a narrow phone, or with big text, the words go on a second line
            // and never run out of the screen.
            Flexible(
              child: Text(
                'Decentralized audio session encryption',
                textAlign: TextAlign.center,
                // Figma: Inter Medium 12, tracking 0.24, a line of 16.
                style: AppText.body12Medium.copyWith(
                  color: AppColors.textMuted,
                  letterSpacing: 0.24,
                  height: 16 / 12,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
