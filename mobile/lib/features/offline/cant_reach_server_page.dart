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

class CantReachServerPage extends ConsumerWidget {
  const CantReachServerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checking = ref.watch(loginCheckProvider).isLoading;
    return Scaffold(
      body: SafeArea(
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

class _Failure extends StatelessWidget {
  const _Failure();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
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
