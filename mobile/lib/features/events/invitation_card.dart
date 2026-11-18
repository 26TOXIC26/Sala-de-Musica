import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_tappable.dart';
import '../../shared/widgets/name_line.dart';
import '../../shared/widgets/person_avatar.dart';
import 'event_button.dart';

class InvitationCard extends StatelessWidget {
  const InvitationCard({
    super.key,
    required this.inviterName,
    this.inviterAvatar,
    this.inviterPremium = false,
    this.inviterId,
    required this.eventTitle,
    required this.when,
    this.onAccept,
    this.onDecline,
    this.onTapRoom,
  });

  final String inviterName;

  final ImageProvider? inviterAvatar;

  final bool inviterPremium;

  final String? inviterId;

  final String eventTitle;

  final String when;

  final VoidCallback? onAccept;

  final VoidCallback? onDecline;

  final VoidCallback? onTapRoom;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppShadows.floating,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Photo(
                  image: inviterAvatar,
                  premium: inviterPremium,
                  name: inviterName,
                  userId: inviterId,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Texts(
                    inviterName: inviterName,
                    inviterId: inviterId,
                    eventTitle: eventTitle,
                    when: when,
                    onTapRoom: onTapRoom,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Expanded(
                    child: EventButton(
                      label: 'Accept',
                      onPressed: onAccept ?? () {},
                      height: 40,
                      background: AppColors.actionPrimary,
                      foreground: AppColors.textOnPrimary,
                      textStyle: _buttonText,
                      iconAsset: 'assets/icons/check_11.svg',
                      iconSize: const Size(10.8667, 8.0167),
                    ),
                  ),
                  const SizedBox(width: 8),
                  EventButton(
                    label: 'Decline',
                    onPressed: onDecline ?? () {},
                    height: 40,
                    background: AppColors.surfaceChip,
                    foreground: AppColors.textSoft,
                    textStyle: _buttonText,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static TextStyle get _buttonText =>
      AppText.body12Medium.copyWith(height: 16 / 12, letterSpacing: 0.24);
}

class _Photo extends StatelessWidget {
  const _Photo({
    required this.image,
    required this.premium,
    required this.name,
    required this.userId,
  });

  final ImageProvider? image;
  final bool premium;
  final String name;
  final String? userId;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: AppShadows.subtle,
            ),
            child: PersonAvatar(
              name: name,
              size: 40,
              image: image,
              userId: userId,
              premium: premium,
            ),
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: SizedBox(
              width: 14,
              height: 14,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.actionPrimary,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/invite_badge_8.svg',
                    width: 8.3333,
                    height: 6.6667,
                    colorFilter: const ColorFilter.mode(
                      AppColors.textOnPrimary,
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

class _Texts extends StatelessWidget {
  const _Texts({
    required this.inviterName,
    required this.inviterId,
    required this.eventTitle,
    required this.when,
    this.onTapRoom,
  });

  final String inviterName;
  final String? inviterId;
  final String eventTitle;
  final String when;
  final VoidCallback? onTapRoom;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NameLine(
          name: inviterName,
          after: ' invited you',
          userId: inviterId,
          style: AppText.body14SemiBold.copyWith(
            height: 20 / 14,
            letterSpacing: 0.14,
          ),
        ),
        AppTappable(
          onTap: onTapRoom,
          borderRadius: BorderRadius.circular(4),
          child: Text(
            '“$eventTitle”',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body14Medium.copyWith(
              color: AppColors.actionPrimary,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 1.5),
          child: Row(
            children: [
              SvgPicture.asset(
                'assets/icons/clock_10.svg',
                width: 10,
                height: 10,
                colorFilter: const ColorFilter.mode(
                  AppColors.textSoft,
                  BlendMode.srcIn,
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  when,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body12.copyWith(
                    color: AppColors.textSoft,
                    letterSpacing: 0.12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
