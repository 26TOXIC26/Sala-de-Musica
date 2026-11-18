import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/name_line.dart';
import '../../shared/widgets/person_avatar.dart';
import '../events/event_cover_placeholder.dart';

/// One card of *Curated Active Events* on the Home page: a room that is live or that starts
/// soon.
///
/// Figma: *Card 1: Lo-Fi Loft Sanctuary* (`1:908`) and *Card 2: Golden Hour Vinyl Club*
/// (`1:943`), 350 wide: the chip color, corners of 12, 16 inside, the shadow of a floating
/// thing, 8 between the two rows. **The first row** (16 apart): the cover of 80 (corners of 8,
/// the small shadow; an event has no picture, so the music note) with a small badge at the
/// bottom left (the page color, corners of 4, 6 and 2 inside): a green dot of 6 and *Live*
/// (Inter Semi Bold 10, a line of 15, green), or a muted clock of 8.33 and *in 15m*; then the
/// pill *PUBLIC* (the raised color) or *INVITE-ONLY* with a lock (Inter Semi Bold 10 in capital
/// letters, soft), 4 under it the name (Plus Jakarta Sans Semi Bold 16, a line of 24), the line
/// under it (Inter Regular 12, a line of 18, soft), and 8 under them the song that plays (the
/// text field color, corners of 6, 8 and 4 inside: a cyan note of 6 x 9 and 6 after it the
/// words in Inter Medium 12, a line of 16). **The second row** (4 above): the face of the
/// host (16) and *Hosted by ...* (Inter Regular 12, soft), and the button *Tune In* (the raised
/// color, corners of 8, 12 and 6 inside, Inter Semi Bold 12).
///
/// **Not drawn, because the backend has nothing for them:** the number of listeners (*42*)
/// and *18 RSVP* (the button says *Tune In* for every room).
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

  /// The line under the name (the description of the room). `null`: no line.
  final String? subtitle;

  /// `true`: the badge says *Live* with a green dot; `false`: a clock and [timeText].
  final bool isLive;

  /// The words of the badge when the room is not live (*in 15m*).
  final String timeText;

  /// *PUBLIC*, or *INVITE-ONLY* with a lock.
  final bool isPublic;

  /// The song that plays (*Melancholy Hill · Gorillaz*). `null`: no pill.
  final String? nowPlaying;

  final String hostName;
  final ImageProvider? hostAvatar;

  /// `true` when the host is on the Premium offer (bonus VI.3): the ring around their picture.
  final bool hostPremium;

  /// The id of the host. With it the picture and the name open the profile of the host
  /// (mini phase 8.5); without it they are only a picture and words.
  final String? hostId;

  /// What *Tune In* does.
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
          // A wide Home page makes the cards of a row as high as each other: the free room
          // of a lower card goes above the host row, so the hosts and the Tune In buttons
          // of the row line up. On a phone there is no free room, so no change.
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

  /// What a screen reader hears for the first row.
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
          // Figma writes this title with no tracking (the style has -0.45).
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
