import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/primary_button.dart';
import 'account_page_frame.dart';

class PasswordUpdatedPage extends StatelessWidget {
  const PasswordUpdatedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: AccountPageFrame(
          title: 'Password updated',
          onBack: () => context.go(AppRoutes.login),
          phoneTopGap: 160,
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
    );
  }
}

class _Confirmation extends StatelessWidget {
  const _Confirmation();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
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
        Text(
          'You can now log in with your new password.',
          textAlign: TextAlign.center,
          style: AppText.body14.copyWith(color: AppColors.textSoft),
        ),
      ],
    );
  }
}
