import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_avatar.dart';
import 'event_cover_placeholder.dart';
import 'review_card.dart';

/// The first card of the review page: the cover with two small pills on it, the name
/// of the room, who hosts it, and the description.
///
/// Figma: `1:305`, 350 wide. The cover is 176 high and fades to the card color at the
/// bottom; the pills are 8 from the top and the sides. Under it, 16 around the content
/// and 8 between its blocks: the small cyan line and the title (22, a line of 30) on the
/// left, a tile of 40 with the waveform on the right; the host line (36 high: a face of
/// 28 with a green check, then *Hosted by Name*); and the quote box.
///
/// **Not drawn:** the chip *Master Host* (the backend has no such role) and the photo of
/// the cover (the form has no cover picker yet): a dark tile with a music note shows.
/// The line above the title is the weekday and not *Sunday Rooftop Session*.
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

  /// The words of the pill on the left of the cover (`Public Room`).
  final String badge;

  /// The words of the pill on the right (`50 m Perimeter`), or `null` for no pill.
  final String? perimeter;

  /// The small cyan line above the title.
  final String eyebrow;

  /// The name of the room.
  final String title;

  /// The name of the person who hosts it: the user.
  final String hostName;

  /// The picture of the host (the picture of the user: a photo that they chose, or the one of their Google
  /// account), or `null`: a face with the first letters of the name.
  final ImageProvider? hostPicture;

  /// `true` when the host is on the Premium offer: the ring of the primary color around the picture.
  final bool hostPremium;

  /// What the user wrote about the room. Nothing is drawn when it is empty.
  final String description;

  /// The first letter of the first two words: `Maya Lin` is `ML`.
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

/// The cover, the fade at its bottom and the two pills.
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
          // Figma: from the card color at the bottom, to nothing at the top, with 60
          // percent in the middle.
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

/// The pill on the left of the cover: a green dot and a word, on the page color.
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
              // Inter Medium 12, a line of 16, tracking 0.24.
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

/// The pill on the right of the cover: the radius of the rule, on the card color.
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
          // Inter SemiBold 14, a line of 16, tracking 0.28, soft.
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

/// The small line, the title, and the tile with the waveform.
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
                // Inter Medium 12, a line of 16, tracking 0.3, cyan.
                style: AppText.body12Medium.copyWith(
                  color: AppColors.actionPrimary,
                  height: 16 / 12,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                // Plus Jakarta Sans SemiBold 22, a line of 30, tracking -0.55.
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
                // The same waveform as the heading of the form, a little bigger.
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

/// The host line: the picture of the host, or a face with the first letters of the name, and a green check,
/// then *Hosted by Name*.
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
              // Inter Regular 14, a line of 22 (the name is SemiBold).
              style: AppText.body14,
            ),
          ),
        ],
      ),
    );
  }
}

/// A round face of 28 and the green check of 12 on its corner: the picture of the host when there is one,
/// else a cyan circle with letters.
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
            // The picture of the host (28, the ring of a Premium account inside it), with the same shadow.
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
                        // Inter Bold 12 in Figma; the app has no Bold file, so SemiBold.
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

/// What the user wrote about the room, in quotes, on a chip-colored box with a cyan
/// quote mark.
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
            // The mark is 11 high and the first line of the text is 18: 3.5 under the
            // top of the line puts them on the same middle (Figma: the box is 8 around).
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
                // Inter Italic 12, a line of 18, tracking 0.12, soft. (The app has no
                // Italic file: Flutter slants the Regular one.)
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
