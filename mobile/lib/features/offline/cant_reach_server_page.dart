import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/offline/offline_cache.dart';
import '../../data/login_status.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/secondary_button.dart';
import '../auth/account_page_frame.dart';

/// The page *Can't reach the server*. A user with a saved login lands here when the
/// backend did not answer the check of the start (see `loginCheckProvider`): without the
/// server the app has nothing to show.
///
/// Figma: "Music Room — Can't reach server" (`17:49434`), no top bar; 210 from the top,
/// 20 at the sides: a round badge of 96 (the chip color) with a cyan cloud that is struck
/// through (40), 24 under it the title *Can't reach the* ***server.*** (Plus Jakarta Sans
/// Semi Bold 28, a line of 36, the last word in italic and cyan), 24 under it the
/// sentence (Inter Regular 14, a line of 22, soft), all in the middle; 32 under them the
/// big button *Try again* and 12 under it the card button *Change server address*.
///
/// - *Try again* checks again (`GET auth/me/`): the button waits meanwhile; when the
///   server answers, the router sends the user on to the page they wanted.
/// - *Change server address* opens Settings (its Server card holds the address); its back
///   arrow comes back here.
/// - *Continue offline* (bonus VI.4, only when the phone saved a copy of the playlists or of the
///   events) opens the app on that copy: the user can read, and add, remove and move songs;
///   the changes wait on the phone and are sent when the server answers.
class CantReachServerPage extends ConsumerWidget {
  const CantReachServerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checking = ref.watch(loginCheckProvider).isLoading;
    return Scaffold(
      body: SafeArea(
        // The frame of the account pages, without a top bar: on a wide window
        // the message and the buttons stay in a column in the middle.
        child: AccountPageFrame(
          phoneTopGap: 210,
          child: Column(
            children: [
              const _Failure(),
              const SizedBox(height: 32),
              PrimaryButton(
                label: 'Try again',
                isLoading: checking,
                onPressed: checking
                    ? null
                    : () => ref.invalidate(loginCheckProvider),
              ),
              const SizedBox(height: 12),
              SecondaryButton(
                kind: SecondaryButtonKind.card,
                label: 'Change server address',
                onPressed: () => context.push(AppRoutes.settings),
              ),
              // A phone that saved the playlists and the events can still show them.
              if (ref.watch(offlineCacheProvider).hasData) ...[
                const SizedBox(height: 12),
                SecondaryButton(
                  kind: SecondaryButtonKind.card,
                  label: 'Continue offline',
                  onPressed: () =>
                      ref.read(continueOfflineProvider.notifier).choose(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The badge, the title and the sentence, in the middle, 24 apart.
///
/// Figma: the "Connection failure" frame.
class _Failure extends StatelessWidget {
  const _Failure();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Figma: a round badge of 96 in the chip color, with a cloud of 40.
        DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surfaceChip,
          ),
          child: SizedBox(
            width: 96,
            height: 96,
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/cloud_off_40.svg',
                height: 40,
                colorFilter: const ColorFilter.mode(
                  AppColors.actionPrimary,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Semantics(
          header: true,
          child: Text.rich(
            textAlign: TextAlign.center,
            TextSpan(
              style: AppText.title28,
              children: [
                const TextSpan(text: "Can't reach the "),
                TextSpan(
                  text: 'server.',
                  style: AppText.title28Italic.copyWith(
                    color: AppColors.actionPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Check your internet connection or the server address in Settings.',
          textAlign: TextAlign.center,
          style: AppText.body14.copyWith(color: AppColors.textSoft),
        ),
      ],
    );
  }
}
