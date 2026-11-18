import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/profile_link.dart';
import '../events/event_cover_placeholder.dart';

/// The card at the top of the playlist editor: the cover, the title with round buttons,
/// who made it and how long it is, and the faces of the collaborators.
///
/// Figma: *Playlist Header & Meta Card* (`1:5`), 350 x 128. The card color, corners of 12,
/// 16 inside, the shadow of the mini player (`0 10 15` and `0 4 6`, both with a negative
/// spread), and **a soft cyan glow** in the top right corner (a circle of 176, 40 outside the
/// card, the cyan at 10 percent, blurred).
///
/// **Left:** the cover of 96 (corners of 8, a dark fade at the bottom, and a small pill in
/// the bottom left corner: a dot and *Public* in green, or *Private* in grey). **Right**
/// (16 after the cover, 96 high, the top and the bottom apart): the title (Plus Jakarta Sans
/// Semi Bold 22, a line of 30, tracking -0.55) with the round buttons *play* and *settings*
/// (32 each, 4 apart); under it *Curated by **Maya** · 28 tracks · 1 hr 54 min* (Inter 12,
/// a line of 18, up to 2 lines); and at the bottom the stack of faces and the button
/// *5 Members*.
///
/// **Not drawn, because the backend has nothing for them:** none; but the faces are letters
/// (the first letter of the name), like Figma.
class EditorHeaderCard extends StatelessWidget {
  const EditorHeaderCard({
    super.key,
    required this.title,
    required this.isPublic,
    required this.curatorName,
    this.curatorId,
    required this.tracksText,
    this.durationText,
    this.cover,
    this.initials = const [],
    this.pictures = const [],
    this.premiums = const [],
    this.moreCount = 0,
    required this.membersText,
    this.onSettings,
    this.showSettings = true,
    this.onMembers,
    this.onPlay,
    this.isPlaying = false,
  });

  final String title;

  /// `true`: the pill on the cover says *Public* in green. `false`: *Private*.
  final bool isPublic;

  /// The name after *Curated by*.
  final String curatorName;

  /// The id of the curator. With it the line is a link to their profile, and the name is
  /// cyan (mini phase 8.5); without it the name is white, as Figma has it.
  final String? curatorId;

  /// For example *28 tracks*, and *1 hr 54 min*. Without [durationText] there is no second
  /// number.
  final String tracksText;
  final String? durationText;

  /// The picture of the cover. `null` shows the music note.
  final ImageProvider? cover;

  /// The first letters of the names of the collaborators that have a face (4 in Figma).
  final List<String> initials;

  /// The pictures of the same collaborators, in the same order as [initials] (a list that is shorter, or a
  /// `null`, leaves the letter): a collaborator who has a picture shows it in place of the letter.
  final List<ImageProvider?> pictures;

  /// `true` for each collaborator on the Premium offer, in the same order as [initials]: the ring of the
  /// primary color around the picture.
  final List<bool> premiums;

  /// How many more collaborators there are (*+2*). 0 draws no bubble.
  final int moreCount;

  /// The words of the button under the title, for example *5 Members*.
  final String membersText;

  /// What the buttons do. `null` means that it does nothing yet.
  final VoidCallback? onSettings;

  /// `false`: the button *Playlist settings* is not drawn (only the owner may change the
  /// settings). The title then has the room of the button.
  final bool showSettings;
  final VoidCallback? onMembers;

  /// Plays or pauses the entire playlist.
  final VoidCallback? onPlay;
  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.miniPlayer,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            // The glow is behind everything and goes out of the card (the card clips it).
            Positioned(
              right: -40,
              top: -40,
              width: 176,
              height: 176,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceTealTint,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Cover(
                    isPublic: isPublic,
                    cover: cover,
                    onPlay: onPlay,
                    isPlaying: isPlaying,
                  ),
                  const SizedBox(width: 16),
                  Expanded(child: _Details(card: this)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({
    required this.isPublic,
    required this.cover,
    this.onPlay,
    this.isPlaying = false,
  });

  final bool isPublic;
  final ImageProvider? cover;
  final VoidCallback? onPlay;
  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    const note = EventCoverPlaceholder(noteHeight: 36);
    final color = isPublic ? AppColors.statusSuccess : AppColors.textSoft;
    return SizedBox(
      width: 96,
      height: 96,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(8),
          boxShadow: AppShadows.floating,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (cover == null)
                note
              else
                AppImage(
                  image: cover!,
                  fit: BoxFit.cover,
                  // A cover that cannot be loaded is the same as no cover.
                  errorBuilder: (context, error, stackTrace) => note,
                ),
              if (onPlay != null)
                Center(
                  child: Semantics(
                    button: true,
                    label: isPlaying ? 'Pause playlist' : 'Play playlist',
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        onTap: onPlay,
                        customBorder: const CircleBorder(),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: isPlaying
                                ? AppColors.actionPrimary
                                : AppColors.backgroundPage.withValues(
                                    alpha: 0.65,
                                  ),
                            shape: BoxShape.circle,
                            boxShadow: AppShadows.floating,
                          ),
                          child: SizedBox(
                            width: 36,
                            height: 36,
                            child: Center(
                              child: SvgPicture.asset(
                                isPlaying
                                    ? 'assets/icons/pause_20.svg'
                                    : 'assets/icons/play_20.svg',
                                width: 16,
                                height: 16,
                                colorFilter: ColorFilter.mode(
                                  isPlaying
                                      ? AppColors.textOnPrimary
                                      : AppColors.textPrimary,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              // A fade to the page color at the bottom, so the pill can be read.
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      AppColors.backgroundPage.withValues(alpha: 0.8),
                      AppColors.backgroundPage.withValues(alpha: 0),
                      AppColors.backgroundPage.withValues(alpha: 0),
                    ],
                    stops: const [0, 0.5, 1],
                  ),
                ),
              ),
              Positioned(
                left: 6,
                bottom: 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.backgroundPage,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 6,
                          height: 6,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Text(
                          isPublic ? 'Public' : 'Private',
                          maxLines: 1,
                          // Inter Medium 12, a line of 16, tracking 0.24.
                          style: AppText.body12Medium.copyWith(
                            color: color,
                            height: 16 / 12,
                            letterSpacing: 0.24,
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

class _Details extends StatelessWidget {
  const _Details({required this.card});

  final EditorHeaderCard card;

  /// *Curated by Name · 28 tracks · 1 hr 54 min*. With a [EditorHeaderCard.curatorId] the
  /// whole line is a link and the name is cyan.
  Widget _curatedBy(TextStyle soft, String? length) {
    final id = card.curatorId;
    final isLink = id != null && id.isNotEmpty;
    final line = Text.rich(
      TextSpan(
        style: soft,
        children: [
          const TextSpan(text: 'Curated by '),
          TextSpan(
            text: card.curatorName,
            style: isLink
                ? linkNameStyle(soft)
                : AppText.body12Medium.copyWith(
                    color: AppColors.textPrimary,
                    letterSpacing: 0.12,
                  ),
          ),
          TextSpan(
            text:
                ' · ${card.tracksText}'
                '${length == null ? '' : ' · $length'}',
          ),
        ],
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
    return isLink ? ProfileLink(userId: id, child: line) : line;
  }

  @override
  Widget build(BuildContext context) {
    final soft = AppText.body12.copyWith(
      color: AppColors.textSoft,
      letterSpacing: 0.12,
    );
    final length = card.durationText;
    // The right part is 96 high, like the cover. Figma puts the top part (70) and the row
    // of the faces (24, from y 74) in it, and the row goes 2 under the bottom: so the places
    // are fixed, and nothing makes the card higher than 128.
    return SizedBox(
      height: 96,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The round buttons are 32 high: a title without any button keeps that
                // height, so the lines under it do not move.
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 32),
                  child: Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 11.52),
                          child: Text(
                            card.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            // Plus Jakarta Sans Semi Bold 22, a line of 30, tracking -0.55.
                            style: AppText.title22.copyWith(
                              height: 30 / 22,
                              letterSpacing: -0.55,
                            ),
                          ),
                        ),
                      ),
                      if (card.onPlay != null)
                        _RoundButton(
                          label: card.isPlaying
                              ? 'Pause playlist'
                              : 'Play playlist',
                          iconAsset: card.isPlaying
                              ? 'assets/icons/pause_20.svg'
                              : 'assets/icons/play_20.svg',
                          iconSize: const Size(14, 14),
                          onPressed: card.onPlay,
                          backgroundColor: AppColors.actionPrimary,
                          iconColor: AppColors.textOnPrimary,
                        ),
                      if (card.showSettings) ...[
                        if (card.onPlay != null) const SizedBox(width: 4),
                        _RoundButton(
                          label: 'Playlist settings',
                          iconAsset: 'assets/icons/sliders_14.svg',
                          iconSize: const Size(13.5, 13.5),
                          onPressed: card.onSettings,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                _curatedBy(soft, length),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 74,
            height: 24,
            // The button keeps its size; the faces get the room that is left, and show fewer
            // faces (and a bigger *+N*) on a narrow phone.
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _FaceStack(
                      initials: card.initials,
                      pictures: card.pictures,
                      premiums: card.premiums,
                      moreCount: card.moreCount,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _MembersButton(
                  text: card.membersText,
                  onPressed: card.onMembers,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A round button of 32 (the chip color) with an icon in the middle.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.label,
    required this.iconAsset,
    required this.iconSize,
    required this.onPressed,
    this.backgroundColor,
    this.iconColor,
  });

  final String label;
  final String iconAsset;
  final Size iconSize;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: label,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: Material(
          color: backgroundColor ?? AppColors.surfaceChip,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 32,
              height: 32,
              child: Center(
                child: SvgPicture.asset(
                  iconAsset,
                  width: iconSize.width,
                  height: iconSize.height,
                  colorFilter: ColorFilter.mode(
                    iconColor ?? AppColors.textSoft,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The small round faces that overlap by 8: letters on 4 colors, and a last bubble with
/// *+2*. It uses the room that it is given: when the faces do not all fit, it shows fewer of
/// them and the last bubble counts everybody who is hidden (*+4*); with room for no bubble it
/// draws nothing.
class _FaceStack extends StatelessWidget {
  const _FaceStack({
    required this.initials,
    this.pictures = const [],
    this.premiums = const [],
    required this.moreCount,
  });

  final List<String> initials;
  final List<ImageProvider?> pictures;
  final List<bool> premiums;
  final int moreCount;

  /// The background and the letter color of each face, in order (then it starts again).
  static const _tones = [
    (AppColors.actionPrimary, AppColors.textOnPrimary),
    (AppColors.statusSuccess, AppColors.textOnSuccess),
    (AppColors.statusWarning, AppColors.textOnPrimary),
    (AppColors.surfaceRaised, AppColors.textPrimary),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wanted = initials.length + (moreCount > 0 ? 1 : 0);
        // How many bubbles of 24 that overlap by 8 fit in the room.
        final room = constraints.maxWidth;
        final fits = room.isFinite
            ? (room < 24 ? 0 : (room - 24) ~/ 16 + 1)
            : wanted;
        var faces = initials.length;
        var more = moreCount;
        if (wanted > fits) {
          // One bubble is kept for the count of everybody who is hidden.
          faces = fits == 0 ? 0 : fits - 1;
          more = fits == 0 ? 0 : initials.length - faces + moreCount;
        }
        final bubbles = faces + (more > 0 ? 1 : 0);
        if (bubbles == 0) return const SizedBox(height: 24);
        return SizedBox(
          width: 24.0 + 16 * (bubbles - 1),
          height: 24,
          child: Stack(
            children: [
              for (var i = 0; i < faces; i++)
                Positioned(
                  left: 16.0 * i,
                  child: _Face(
                    text: initials[i],
                    picture: i < pictures.length ? pictures[i] : null,
                    premium: i < premiums.length && premiums[i],
                    background: _tones[i % _tones.length].$1,
                    foreground: _tones[i % _tones.length].$2,
                    shadows: AppShadows.collaboratorFace,
                  ),
                ),
              if (more > 0)
                Positioned(
                  left: 16.0 * faces,
                  child: _Face(
                    text: '+$more',
                    background: AppColors.backgroundPage,
                    foreground: AppColors.textSoft,
                    shadows: AppShadows.collaboratorMore,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({
    required this.text,
    this.picture,
    this.premium = false,
    required this.background,
    required this.foreground,
    required this.shadows,
  });

  final String text;

  /// The picture of the person, or `null`: the letter on [background].
  final ImageProvider? picture;
  final bool premium;
  final Color background;
  final Color foreground;
  final List<BoxShadow> shadows;

  @override
  Widget build(BuildContext context) {
    final photo = picture;
    if (photo != null) {
      // The same bubble (24 and the same shadow) with the picture of the person (the ring of a Premium
      // account inside it).
      return SizedBox(
        width: 24,
        height: 24,
        child: DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: shadows),
          child: AppAvatar(size: 24, image: photo, premium: premium),
        ),
      );
    }
    return SizedBox(
      width: 24,
      height: 24,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
          boxShadow: shadows,
        ),
        child: Center(
          child: Text(
            text,
            maxLines: 1,
            // Inter Bold 10, a line of 15 (the app has the Semi Bold file: the nearest).
            style: AppText.body10.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
              height: 15 / 10,
            ),
          ),
        ),
      ),
    );
  }
}

class _MembersButton extends StatelessWidget {
  const _MembersButton({required this.text, required this.onPressed});

  final String text;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: text,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: Material(
          color: AppColors.surfaceChip,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    text,
                    maxLines: 1,
                    // Inter Medium 12, a line of 16, tracking 0.24, cyan.
                    style: AppText.body12Medium.copyWith(
                      color: AppColors.actionPrimary,
                      height: 16 / 12,
                      letterSpacing: 0.24,
                    ),
                  ),
                  const SizedBox(width: 3.99),
                  SvgPicture.asset(
                    'assets/icons/members_12.svg',
                    width: 11.5792,
                    height: 9.91667,
                    colorFilter: const ColorFilter.mode(
                      AppColors.actionPrimary,
                      BlendMode.srcIn,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
