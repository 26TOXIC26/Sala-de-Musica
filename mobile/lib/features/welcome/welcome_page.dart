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

class WelcomePage extends ConsumerStatefulWidget {
  const WelcomePage({super.key});

  @override
  ConsumerState<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends ConsumerState<WelcomePage> {
  static const double _columnsGap = 48;

  static const double _smallMargin = 16;

  static const double _columnMinWidth = 350;

  static const double _sideBySideMaxHeight = 880;

  static const double _columnMinHeight = 720;

  bool _signingIn = false;

  Future<void> _signInWithGoogle() {
    return _runSignIn((login) => login.run('google', stillHere: () => mounted));
  }

  Future<void> _signInWithGoogleToken(String token) {
    return _runSignIn(
      (login) => login.runWithToken('google', token, stillHere: () => mounted),
    );
  }

  GoogleWebSignIn? _googleWeb() {
    final google = ref.watch(googleSignInServiceProvider);
    if (google == null || !google.needsRenderedButton) return null;
    return GoogleWebSignIn(
      ready: google.ready,
      tokens: google.tokens,
      onToken: _signInWithGoogleToken,
    );
  }

  Future<void> _runSignIn(
    Future<SocialLoginResult> Function(SocialLogin login) start,
  ) async {
    if (_signingIn) return;
    setState(() => _signingIn = true);

    final result = await start(ref.read(socialLoginProvider));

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
    final invitation = _invitation();
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, page) {
            final size = WindowSize.forWidth(page.maxWidth);
            if (size.isCompact) return _phone(invitation);
            final low = AppLayout.isShort(MediaQuery.sizeOf(context).height);
            final wide = size.atLeast(WindowSize.expanded);
            if (!low && !wide && page.maxHeight >= _columnMinHeight) {
              return _column(invitation, page: page, size: size);
            }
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

  Widget _phone(List<Widget> invitation) {
    return SingleChildScrollView(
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

  List<Widget> _invitation() {
    return [
      const _Headline(),
      const SizedBox(height: 24.625),
      const WelcomeTeaserCard(),
      const SizedBox(height: 28),
      PrimaryButton(
        label: 'Create account',
        iconAsset: 'assets/icons/music_note.svg',
        gap: 8,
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
      const SizedBox(height: 20.5),
      SocialSignIn(
        onGoogle: _signingIn ? null : _signInWithGoogle,
        isLoading: _signingIn,
        googleWeb: _googleWeb(),
        dividerColor: AppColors.textMuted,
        dividerGap: 16,
        buttonBackground: AppColors.surfaceChip,
      ),
      const SizedBox(height: 32.5),
      const _FinePrint(),
      if (!kReleaseMode) ...[
        const SizedBox(height: 16),
        TextButton(
          onPressed: () => context.go(AppRoutes.settings),
          child: const Text('Open Settings (/settings)'),
        ),
      ],
    ];
  }
}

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

class _FinePrint extends StatelessWidget {
  const _FinePrint();

  @override
  Widget build(BuildContext context) {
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
            Flexible(
              child: Text(
                'Decentralized audio session encryption',
                textAlign: TextAlign.center,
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
