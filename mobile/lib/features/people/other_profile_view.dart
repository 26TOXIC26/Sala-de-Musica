import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../data/user_profile.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/premium_badge.dart';
import '../../shared/widgets/premium_ring.dart';
import '../../shared/widgets/responsive_layout.dart';
import '../../shared/widgets/status_pill.dart';
import '../profile/profile_frame.dart';
import 'access_layer_card.dart';

class OtherProfileView extends StatelessWidget {
  const OtherProfileView({
    super.key,
    required this.profile,
    this.action,
    this.wide = false,
  });

  final UserProfile profile;

  final Widget? action;

  final bool wide;

  @override
  Widget build(BuildContext context) {
    final picture = profile.person.avatarUrl;
    final persona = _PersonaCard(
      name: profile.person.name,
      image: picture == null ? null : NetworkImage(picture),
      premium: profile.premium,
      action: action,
      actionMaxWidth: wide ? ProfileFrame.buttonMaxWidth : null,
    );
    if (wide) {
      return TwoPane(
        startWidth: ProfileFrame.personaWidth,
        breakpoint: ProfileFrame.twoColumnsFrom,
        stackedGap: 24,
        start: FocusTraversalGroup(child: persona),
        end: FocusTraversalGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _layers(),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [persona, const SizedBox(height: 24), ..._layers()],
    );
  }

  List<Widget> _layers() {
    return [
      const _Overview(),
      const SizedBox(height: 24),
      _publicCard(),
      const SizedBox(height: 24),
      _friendsOnlyCard(),
    ];
  }

  Widget _publicCard() {
    return AccessLayerCard(
      iconAsset: 'assets/icons/globe_20.svg',
      iconColor: AppColors.statusSuccess,
      pill: StatusPill(
        text: 'Everyone',
        background: AppColors.surfaceSuccessTint,
        color: AppColors.statusSuccess,
        leading: const StatusPillIcon(
          'assets/icons/globe_12.svg',
          AppColors.statusSuccess,
        ),
      ),
      title: 'Public information',
      children: [
        _copy(profile.publicBio, empty: 'No bio yet.'),
        if (profile.genres.isEmpty)
          Text(
            'No genres yet.',
            style: AppText.body12.copyWith(color: AppColors.textMuted),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final genre in profile.genres)
                StatusPill(
                  text: genre,
                  background: AppColors.surfaceChip,
                  color: AppColors.textSoft,
                ),
            ],
          ),
      ],
    );
  }

  Widget _friendsOnlyCard() {
    final text = profile.friendsOnlyBio;
    return AccessLayerCard(
      iconAsset: 'assets/icons/users_20.svg',
      iconColor: AppColors.accentCyan,
      pill: StatusPill(
        text: 'Friends only',
        background: AppColors.surfaceTealTint,
        color: AppColors.accentCyan,
        leading: const StatusPillIcon(
          'assets/icons/users_12.svg',
          AppColors.accentCyan,
        ),
      ),
      title: 'Friends-only circle',
      children: [
        if (text == null)
          const _LockedMessage()
        else
          _copy(text, empty: 'No friends-only text yet.'),
      ],
    );
  }

  Widget _copy(String text, {required String empty}) {
    final isEmpty = text.trim().isEmpty;
    return Text(
      isEmpty ? empty : text,
      style: AppText.body14.copyWith(
        color: isEmpty ? AppColors.textMuted : AppColors.textSoft,
      ),
    );
  }
}

class _PersonaCard extends StatelessWidget {
  const _PersonaCard({
    required this.name,
    required this.image,
    this.premium = false,
    this.action,
    this.actionMaxWidth,
  });

  final String name;
  final ImageProvider? image;

  final bool premium;
  final Widget? action;

  final double? actionMaxWidth;

  @override
  Widget build(BuildContext context) {
    final maxWidth = actionMaxWidth;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: premium
                  ? PremiumRing(
                      width: 4,
                      child: AppAvatar(size: 96, image: image),
                    )
                  : DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceTealTint,
                        shape: BoxShape.circle,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: AppAvatar(size: 96, image: image),
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            Text(
              name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.title22,
            ),
            if (premium) ...[
              const SizedBox(height: 8),
              const Center(child: PremiumBadge()),
            ],
            if (action != null) ...[
              const SizedBox(height: 12),
              Center(
                child: maxWidth == null
                    ? action
                    : ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxWidth),
                        child: action,
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'PRIVACY ARCHITECTURE',
          style: AppText.body12Medium.copyWith(color: AppColors.accentCyan),
        ),
        const SizedBox(height: 4),
        Text('Information access layers', style: AppText.title18),
      ],
    );
  }
}

class _LockedMessage extends StatelessWidget {
  const _LockedMessage();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          SvgPicture.asset(
            'assets/icons/lock_keyhole_24.svg',
            width: 24,
            height: 24,
            colorFilter: const ColorFilter.mode(
              AppColors.accentCyan,
              BlendMode.srcIn,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Become friends to see this.',
              style: AppText.body14.copyWith(color: AppColors.textSoft),
            ),
          ),
        ],
      ),
    );
  }
}
