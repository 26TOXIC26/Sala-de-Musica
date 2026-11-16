import 'dart:math' as math;

import 'package:flutter/foundation.dart' show clampDouble, kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_text.dart';
import '../../data/google_sign_in_service.dart';
import '../../data/social_login.dart';
import '../../shared/widgets/google_web_button.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/secondary_button.dart';
import '../../shared/widgets/social_sign_in.dart';
import 'welcome_hero.dart';
import 'welcome_teaser_card.dart';

/// The Welcome page: where a user who is not signed in lands.
///
/// Figma: "Music Room — Welcome & Auth" (`1:2487`), 390 x 929.5: a big picture
/// card, the headline, a teaser card, the button *Create account*, the button
/// *Log in with Email*, the Google button, and the fine print. It is higher than
/// a phone screen, so the page scrolls. (The design also has a Facebook button.
/// We dropped it: there is no Facebook sign-in behind it, decision D2.)
///
/// - *Create account* opens Register, and *Log in with Email* opens Log in.
/// - Google signs the user in (mini phase 1.18): outside the release app with
///   the dev token (see `DevSocialTokenSource`), and with the real Google token
///   from mini phase 1.20. A problem shows in a snack bar, because the design
///   has no place for a banner here.
/// - The teaser card and the numbers in the picture are not real data (see
///   [WelcomeTeaserCard]).
///
/// This frame is one of the first frames of the design, so it uses raw text
/// values (a Bold headline, letter spacings like 0.14) and a few colors that the
/// newer frames do not use. We copy them as they are.
///
/// On a wider window (bonus VI.1) the texts and the buttons keep the width of
/// the forms (`AppLayout.accountMaxWidth`). A tablet held upright shows the
/// Figma frame in a column in the middle. A wide window, or a window too low
/// for the picture above the buttons (a phone held sideways, a small window of
/// a computer), puts the picture on the left, as high as the window, and the
/// rest beside it.
class WelcomePage extends ConsumerStatefulWidget {
  const WelcomePage({super.key});

  @override
  ConsumerState<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends ConsumerState<WelcomePage> {
  /// The space between the picture and the column of the buttons, side by side
  /// on a wide window. (A smaller window keeps `AppLayout.columnGap`.)
  static const double _columnsGap = 48;

  /// The space around the picture and the column on a smaller window (a phone
  /// held sideways, a tablet, a small window of a computer): it has no room to
  /// lose.
  static const double _smallMargin = 16;

  /// The narrowest that the column gets beside the picture: the content of the
  /// Figma frame (390 - 2 x 20), where the headline and its text keep their
  /// lines. The column is as wide as the forms (`AppLayout.accountMaxWidth`)
  /// when the picture keeps room for its pill of the place
  /// (`WelcomeHero.placeMinWidth`); on a narrower window (a phone held
  /// sideways) it gets narrower, down to this, so the first button stays on the
  /// screen.
  static const double _columnMinWidth = 350;

  /// The highest that the picture and the column get side by side: on a very
  /// high window the picture would only show a thin strip of the painting.
  static const double _sideBySideMaxHeight = 880;

  /// The lowest page that shows the Figma frame in one column (a tablet held
  /// upright): there, *Create account* still ends above the bottom. It is the
  /// space above the frame (32), the picture (320), 24, the headline and its
  /// text (123), 24.6, the teaser card (82), 28, the button (52) and 32 under
  /// it. A lower page puts the picture beside the buttons.
  static const double _columnMinHeight = 720;

  /// `true` while the sign-in with Google works.
  bool _signingIn = false;

  /// What the Google button does.
  Future<void> _signInWithGoogle() {
    return _runSignIn((login) => login.run('google', stillHere: () => mounted));
  }

  /// The button that Google draws (the web) gave an ID token by itself.
  Future<void> _signInWithGoogleToken(String token) {
    return _runSignIn(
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
  Future<void> _runSignIn(
    Future<SocialLoginResult> Function(SocialLogin login) start,
  ) async {
    // A second tap while we wait must not start a second sign-in.
    if (_signingIn) return;
    setState(() => _signingIn = true);

    final result = await start(ref.read(socialLoginProvider));

    // The user may have left the page while we waited. (A page that is gone
    // cannot use `context` or `ref`.)
    if (!mounted) return;
    setState(() => _signingIn = false);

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
    // Everything but the picture: under it on a phone, beside it on a wide
    // window.
    final invitation = _invitation();
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, page) {
            final size = WindowSize.forWidth(page.maxWidth);
            if (size.isCompact) return _phone(invitation);
            // The height of the window: a phone held sideways is too low for
            // the picture above the buttons, so they go side by side too.
            final low = AppLayout.isShort(MediaQuery.sizeOf(context).height);
            final wide = size.atLeast(WindowSize.expanded);
            // A tablet held upright, high enough to show Create account
            // under the picture.
            if (!low && !wide && page.maxHeight >= _columnMinHeight) {
              return _column(invitation, page: page, size: size);
            }
            // Big gaps only on a wide window that is not low.
            final roomy = wide && !low;
            return _sideBySide(
              invitation,
              page: page,
              margin: roomy ? AppLayout.pagePadding(size) : _smallMargin,
              gap: roomy ? _columnsGap : AppLayout.columnGap,
            );
          },
        ),
      ),
    );
  }

  /// The Figma frame: the picture, and everything else under it. The page is
  /// higher than a phone, so it scrolls.
  Widget _phone(List<Widget> invitation) {
    return SingleChildScrollView(
      // Figma: 20 pixels on each side. Under the last line there are 24
      // pixels.
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const WelcomeHero(),
          const SizedBox(height: 24),
          ...invitation,
        ],
      ),
    );
  }

  /// A tablet held upright: the phone frame in a column as wide as the forms,
  /// in the middle of the window (and in the middle of its height when the
  /// window is higher than the page). The page still scrolls on its whole
  /// width.
  Widget _column(
    List<Widget> invitation, {
    required BoxConstraints page,
    required WindowSize size,
  }) {
    final side = AppLayout.sideInset(
      page.maxWidth,
      maxWidth: AppLayout.accountMaxWidth,
    );
    final gap = AppLayout.pagePadding(size);
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: side, vertical: gap),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: math.max(0, page.maxHeight - 2 * gap),
        ),
        child: Center(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const WelcomeHero(),
              const SizedBox(height: 24),
              ...invitation,
            ],
          ),
        ),
      ),
    );
  }

  /// A wide window, or a low one: the picture on the left, as high as the
  /// window, and the rest on the right in a column as wide as the forms, in the
  /// middle of its height. The two fill a frame of at most
  /// `AppLayout.wideMaxWidth` x [_sideBySideMaxHeight], in the middle of the
  /// window, with [margin] around it and [gap] between them.
  ///
  /// The picture stays in place. The column scrolls when the window is too low
  /// for it, and its scroll view covers the whole window (the picture too): the
  /// wheel of the mouse works everywhere, the scroll bar is at the edge of the
  /// window, and the column scrolls up to the edges of the window instead of
  /// being cut [margin] pixels before them.
  Widget _sideBySide(
    List<Widget> invitation, {
    required BoxConstraints page,
    required double margin,
    required double gap,
  }) {
    final frameWidth = math.min(
      page.maxWidth - 2 * margin,
      AppLayout.wideMaxWidth,
    );
    final frameHeight = math.max(
      0.0,
      math.min(page.maxHeight - 2 * margin, _sideBySideMaxHeight),
    );
    final columnWidth = clampDouble(
      frameWidth - gap - WelcomeHero.placeMinWidth,
      _columnMinWidth,
      AppLayout.accountMaxWidth,
    );
    final heroWidth = frameWidth - gap - columnWidth;
    final left = (page.maxWidth - frameWidth) / 2;
    return Stack(
      children: [
        Positioned(
          left: left,
          top: (page.maxHeight - frameHeight) / 2,
          width: heroWidth,
          height: frameHeight,
          child: const WelcomeHero(height: null),
        ),
        Positioned.fill(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              left + heroWidth + gap,
              margin,
              left,
              margin,
            ),
            child: ConstrainedBox(
              // As high as the window (without the margins), so a lower
              // column sits in the middle of its height, beside the middle of
              // the picture.
              constraints: BoxConstraints(
                minHeight: math.max(0, page.maxHeight - 2 * margin),
              ),
              child: Center(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: invitation,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Everything but the picture: the headline, the teaser card, the buttons,
  /// Google and the fine print.
  List<Widget> _invitation() {
    return [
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
        // While the sign-in works, the button ignores taps.
        onGoogle: _signingIn ? null : _signInWithGoogle,
        isLoading: _signingIn,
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
    ];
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
