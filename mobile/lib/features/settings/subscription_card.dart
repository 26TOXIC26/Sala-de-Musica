import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../data/auth_controller.dart';
import '../../data/my_profile_controller.dart';
import '../../data/plan.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/secondary_button.dart';
import '../../shared/widgets/status_pill.dart';

class SubscriptionCard extends ConsumerStatefulWidget {
  const SubscriptionCard({super.key});

  @override
  ConsumerState<SubscriptionCard> createState() => _SubscriptionCardState();
}

class _SubscriptionCardState extends ConsumerState<SubscriptionCard> {
  bool _busy = false;
  String? _problem;

  Future<void> _switch(Plan plan) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await ref.read(myProfileProvider.notifier).switchPlan(plan);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _problem = ApiException.from(error).message;
      });
      return;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    if (!signedIn) return const SizedBox.shrink();
    final plan = ref.watch(
      myProfileProvider.select((profile) => profile.value?.plan),
    );
    if (plan == null) return const SizedBox.shrink();
    final premium = plan == Plan.premium;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Subscription', style: AppText.title18),
            const SizedBox(height: 16),
            _Offer(
              plan: Plan.free,
              perks: 'Listen, vote and make playlists. Share a playlist with a friend as a viewer.',
              current: !premium,
            ),
            const SizedBox(height: 12),
            _Offer(
              plan: Plan.premium,
              perks:
                  'Everything in Free, and choose who can edit your playlists: editors, and '
                  '“Only invited people can edit”.',
              current: premium,
            ),
            const SizedBox(height: 16),
            if (_problem != null) ...[
              AppBanner(kind: AppBannerKind.error, message: _problem!),
              const SizedBox(height: 12),
            ],
            if (premium)
              SecondaryButton(
                kind: SecondaryButtonKind.card,
                label: 'Switch to Free',
                isLoading: _busy,
                onPressed: _busy ? null : () => _switch(Plan.free),
              )
            else
              PrimaryButton(
                label: 'Switch to Premium',
                size: AppButtonSize.small,
                isLoading: _busy,
                onPressed: _busy ? null : () => _switch(Plan.premium),
              ),
            const SizedBox(height: 10),
            Text(
              premium
                  ? 'Back to Free keeps your playlists and editors; only new editors stop.'
                  : 'No payment: this is a demo of the two offers.',
              style: AppText.body12.copyWith(color: AppColors.textSoft),
            ),
          ],
        ),
      ),
    );
  }
}

class _Offer extends StatelessWidget {
  const _Offer({
    required this.plan,
    required this.perks,
    required this.current,
  });

  final Plan plan;
  final String perks;
  final bool current;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '${plan.label}${current ? ', current offer' : ''}. $perks',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (plan == Plan.premium) ...[
                      SvgPicture.asset(
                        'assets/icons/sparkles_22.svg',
                        height: 14,
                        colorFilter: const ColorFilter.mode(
                          AppColors.accentCyan,
                          BlendMode.srcIn,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(plan.label, style: AppText.body14SemiBold),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  perks,
                  style: AppText.body12.copyWith(color: AppColors.textSoft),
                ),
              ],
            ),
          ),
          if (current) ...[
            const SizedBox(width: 12),
            StatusPill.success(text: 'Current'),
          ],
        ],
      ),
    );
  }
}
