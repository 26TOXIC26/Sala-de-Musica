import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/name_line.dart';
import '../../shared/widgets/person_avatar.dart';
import '../events/event_cover_placeholder.dart';

class HomeEventCard extends StatelessWidget {
  const HomeEventCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.isLive,
    required this.timeText,
    required this.isPublic,
    this.nowPlaying,
    required this.hostName,
    this.hostAvatar,
    this.hostPremium = false,
    this.hostId,
    this.onTuneIn,
  });

  final String title;

  final String? subtitle;

  final bool isLive;

  final String timeText;

  final bool isPublic;

  final String? nowPlaying;

  final String hostName;
  final ImageProvider? hostAvatar;

  final bool hostPremium;

  final String? hostId;

  final VoidCallback? onTuneIn;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Semantics(
              container: true,
              label: _summary(),
              excludeSemantics: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Cover(isLive: isLive, timeText: timeText),
                  const SizedBox(width: 16),
                  Expanded(child: _words()),
                ],
              ),
            ),
            const SizedBox(height: 8 + 4),
            Row(
              children: [
                PersonAvatar(
                  name: hostName,
                  size: 16,
                  image: hostAvatar,
                  userId: hostId,
                  premium: hostPremium,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: NameLine(
                    before: 'Hosted by ',
                    name: hostName,
                    userId: hostId,
                    style: AppText.body12.copyWith(
                      letterSpacing: 0.12,
                      color: AppColors.textSoft,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _TuneIn(title: title, onPressed: onTuneIn),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _summary() => [
    title,
    ?subtitle,
    isLive ? 'Live' : timeText,
    isPublic ? 'Public' : 'Invite-only',
    if (nowPlaying != null) 'Playing $nowPlaying',
  ].join(', ');

  Widget _words() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AccessPill(isPublic: isPublic),
        const SizedBox(height: 4),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.title16.copyWith(letterSpacing: 0),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body12.copyWith(
              letterSpacing: 0.12,
              color: AppColors.textSoft,
            ),
          ),
        if (nowPlaying != null) ...[
          const SizedBox(height: 8),
          _NowPlaying(words: nowPlaying!),
        ],
      ],
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.isLive, required this.timeText});

  final bool isLive;
  final String timeText;

  @override
  Widget build(BuildContext context) {
    final color = isLive ? AppColors.statusSuccess : AppColors.textSoft;
    return SizedBox(
      width: 80,
      height: 80,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          boxShadow: AppShadows.subtle,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            children: [
              const EventCoverPlaceholder(noteHeight: 24),
              Positioned(
                left: 4,
                bottom: 4,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.backgroundPage,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    child: Row(
                      children: [
                        if (isLive)
                          const SizedBox(
                            width: 6,
                            height: 6,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.statusSuccess,
                                shape: BoxShape.circle,
                              ),
                            ),
                          )
                        else
                          SvgPicture.asset(
                            'assets/icons/clock_10.svg',
                            height: 8.33333,
                            colorFilter: const ColorFilter.mode(
                              AppColors.textSoft,
                              BlendMode.srcIn,
                            ),
                          ),
                        const SizedBox(width: 4),
                        Text(
                          isLive ? 'Live' : timeText,
                          style: AppText.body10.copyWith(
                            fontWeight: FontWeight.w600,
                            height: 15 / 10,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccessPill extends StatelessWidget {
  const _AccessPill({required this.isPublic});

  final bool isPublic;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isPublic) ...[
              SvgPicture.asset(
                'assets/icons/lock_closed_11.svg',
                height: 8.75,
                colorFilter: const ColorFilter.mode(
                  AppColors.textSoft,
                  BlendMode.srcIn,
                ),
              ),
              const SizedBox(width: 2),
            ],
            Text(
              isPublic ? 'PUBLIC' : 'INVITE-ONLY',
              style: AppText.body10.copyWith(
                fontWeight: FontWeight.w600,
                height: 15 / 10,
                color: AppColors.textSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NowPlaying extends StatelessWidget {
  const _NowPlaying({required this.words});

  final String words;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceTextField,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            SvgPicture.asset(
              'assets/icons/music_note_13.svg',
              height: 9,
              colorFilter: const ColorFilter.mode(
                AppColors.accentCyan,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                words,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body12Medium.copyWith(
                  height: 16 / 12,
                  letterSpacing: 0.24,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TuneIn extends StatelessWidget {
  const _TuneIn({required this.title, required this.onPressed});

  final String title;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8);
    return Semantics(
      button: true,
      label: 'Tune in to $title',
      onTap: onPressed,
      excludeSemantics: true,
      child: Material(
        color: AppColors.surfaceRaised,
        borderRadius: radius,
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              'Tune In',
              style: AppText.body12SemiBold.copyWith(
                height: 16 / 12,
                letterSpacing: 0.24,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
