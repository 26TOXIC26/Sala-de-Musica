import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_avatar.dart';
import 'event_cover_placeholder.dart';
import 'review_card.dart';

class ReviewHeroCard extends StatelessWidget {
  const ReviewHeroCard({
    super.key,
    required this.badge,
    this.perimeter,
    required this.eyebrow,
    required this.title,
    required this.hostName,
    this.hostPicture,
    this.hostPremium = false,
    this.description = '',
  });

  final String badge;

  final String? perimeter;

  final String eyebrow;

  final String title;

  final String hostName;

  final ImageProvider? hostPicture;

  final bool hostPremium;

  final String description;

  static String initialsOf(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    return words
        .take(2)
        .map((word) => String.fromCharCode(word.runes.first))
        .join()
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return ReviewCard(
      shadows: AppShadows.reviewHero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Cover(badge: badge, perimeter: perimeter),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Heading(eyebrow: eyebrow, title: title),
                const SizedBox(height: 8),
                _Host(
                  name: hostName,
                  picture: hostPicture,
                  premium: hostPremium,
                ),
                if (description.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _Quote(text: description.trim()),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.badge, required this.perimeter});

  final String badge;
  final String? perimeter;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 176,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const EventCoverPlaceholder(noteHeight: 60),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  AppColors.surfaceTextField,
                  AppColors.surfaceTextField.withValues(alpha: 0.6),
                  AppColors.surfaceTextField.withValues(alpha: 0),
                ],
                stops: const [0, 0.5, 1],
              ),
            ),
          ),
          Positioned(left: 8, top: 8, child: _Badge(text: badge)),
          if (perimeter != null)
            Positioned(
              right: 8,
              top: 8,
              child: _PerimeterPill(text: perimeter!),
            ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.backgroundPage,
        borderRadius: BorderRadius.circular(999),
        boxShadow: AppShadows.subtle,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 8,
              height: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.statusSuccess,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              text,
              maxLines: 1,
              style: AppText.body12Medium.copyWith(
                height: 16 / 12,
                letterSpacing: 0.24,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PerimeterPill extends StatelessWidget {
  const _PerimeterPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          text,
          maxLines: 1,
          style: AppText.body14SemiBold.copyWith(
            color: AppColors.textSoft,
            height: 16 / 14,
            letterSpacing: 0.28,
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.eyebrow, required this.title});

  final String eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body12Medium.copyWith(
                  color: AppColors.actionPrimary,
                  height: 16 / 12,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: AppText.title22.copyWith(
                  height: 30 / 22,
                  letterSpacing: -0.55,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(12),
            boxShadow: AppShadows.subtle,
          ),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/waveform_17.svg',
                width: 16.5,
                height: 18.3333,
                colorFilter: const ColorFilter.mode(
                  AppColors.actionPrimary,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Host extends StatelessWidget {
  const _Host({required this.name, this.picture, this.premium = false});

  final String name;
  final ImageProvider? picture;
  final bool premium;

  @override
  Widget build(BuildContext context) {
    final named = name.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          _Face(
            initials: named ? ReviewHeroCard.initialsOf(name) : '',
            picture: picture,
            premium: premium,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'Hosted by '),
                  TextSpan(
                    text: named ? '${name.trim()} (You)' : 'You',
                    style: AppText.body14SemiBold,
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body14,
            ),
          ),
        ],
      ),
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({required this.initials, this.picture, this.premium = false});

  final String initials;
  final ImageProvider? picture;
  final bool premium;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 28,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (picture != null)
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: AppShadows.subtle,
              ),
              child: AppAvatar(size: 28, image: picture, premium: premium),
            )
          else
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.actionPrimary,
                shape: BoxShape.circle,
                boxShadow: AppShadows.subtle,
              ),
              child: Center(
                child: initials.isEmpty
                    ? SvgPicture.asset(
                        'assets/icons/user_round.svg',
                        width: 14,
                        height: 14,
                        colorFilter: const ColorFilter.mode(
                          AppColors.textOnPrimary,
                          BlendMode.srcIn,
                        ),
                      )
                    : Text(
                        initials,
                        maxLines: 1,
                        style: AppText.body12SemiBold.copyWith(
                          color: AppColors.textOnPrimary,
                          height: 16 / 12,
                          letterSpacing: 0.24,
                        ),
                      ),
              ),
            ),
          Positioned(
            right: -2,
            bottom: -2,
            child: SizedBox(
              width: 12,
              height: 12,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.statusSuccess,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/check_7.svg',
                    width: 6.7125,
                    height: 5.11875,
                    colorFilter: const ColorFilter.mode(
                      AppColors.textOnSuccess,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Quote extends StatelessWidget {
  const _Quote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 3.5),
              child: SvgPicture.asset(
                'assets/icons/quote_13.svg',
                width: 12.75,
                height: 11,
                colorFilter: const ColorFilter.mode(
                  AppColors.actionPrimary,
                  BlendMode.srcIn,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '“$text”',
                style: AppText.body12.copyWith(
                  color: AppColors.textSoft,
                  fontStyle: FontStyle.italic,
                  height: 18 / 12,
                  letterSpacing: 0.12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
