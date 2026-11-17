import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/profile_link.dart';
import '../events/event_cover_placeholder.dart';

/// A playlist of the section *Shared With You*: a wide card with a small picture on the left
/// (Figma `1:2253`, 350 x 135).
///
/// The chip color, corners of 12, 16 inside and 8 between the two parts, a very light
/// shadow. **Top:** the picture of 64 (the card color, corners of 8, the cyan at 5 percent
/// over it) and, 16 after it, the title (Plus Jakarta Sans Semi Bold 18, a line of 24,
/// tracking -0.09) with the round menu button of 32 (three dots) at the right end, the line
/// *Curated by Julian K. · 3 collaborators* (Inter Regular 12, a line of 18, soft; the name
/// is Inter Medium in the main color) and, 4 under it, the green pill *Everyone can edit*.
/// **Foot:** the numbers at the right (Inter Semi Bold 14, a line of 16, tracking 0.28,
/// soft), 4 from the edge and 4 under the top part.
///
/// **Not drawn, because the backend has nothing for it:** *Downloaded for offline* (a green
/// cloud, on the left of the numbers).
class SharedPlaylistCard extends StatelessWidget {
  const SharedPlaylistCard({
    super.key,
    required this.title,
    required this.curatorName,
    this.curatorId,
    this.collaborators,
    this.everyoneCanEdit = false,
    required this.metricsText,
    this.thumbnail,
    this.topAligned = false,
    this.onTap,
    this.onMenu,
  });

  final String title;

  /// The name after *Curated by*.
  final String curatorName;

  /// The id of the curator. With it the line is a link to their profile, and the name is
  /// cyan (mini phase 8.5); without it the name is white, as Figma has it.
  final String? curatorId;

  /// The number after the name (*3 collaborators*). `null` hides it.
  final int? collaborators;

  /// `true` shows the green pill *Everyone can edit*.
  final bool everyoneCanEdit;

  /// For example *54 tracks · 3h 12m*.
  final String metricsText;

  /// The small picture. `null` shows the music note.
  final ImageProvider? thumbnail;

  /// `true`: the picture and the title start at the top edge of the card. `false`: the
  /// shorter of the two is in the middle of the other (Figma). Cards side by side in a grid
  /// use `true`, so that their titles line up whether they have the green pill or not.
  final bool topAligned;

  /// What a tap on the card and on the three dots do. `null` means that it does nothing
  /// yet.
  final VoidCallback? onTap;
  final VoidCallback? onMenu;

  /// *Curated by Name · 3 collaborators*. With a [curatorId] the whole line is a link and
  /// the name is cyan.
  Widget _curatedBy(TextStyle soft, int? count) {
    final id = curatorId;
    final isLink = id != null && id.isNotEmpty;
    final line = Text.rich(
      TextSpan(
        style: soft,
        children: [
          const TextSpan(text: 'Curated by '),
          TextSpan(
            text: curatorName,
            style: isLink
                ? linkNameStyle(soft)
                : AppText.body12Medium.copyWith(
                    color: AppColors.textPrimary,
                    letterSpacing: 0.12,
                  ),
          ),
          if (count != null)
            TextSpan(text: ' · $count collaborator${count == 1 ? '' : 's'}'),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    return isLink ? ProfileLink(userId: id, child: line) : line;
  }

  @override
  Widget build(BuildContext context) {
    final count = collaborators;
    final soft = AppText.body12.copyWith(
      color: AppColors.textSoft,
      letterSpacing: 0.12,
    );
    final content = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        // A card made higher than its content (in a row of cards of the same height, on a
        // wide page) keeps the numbers at its foot.
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: topAligned
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              _Thumbnail(thumbnail),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            // Plus Jakarta Sans Semi Bold 18, a line of 24.
                            style: AppText.title18.copyWith(
                              height: 24 / 18,
                              letterSpacing: -0.09,
                            ),
                          ),
                        ),
                        _MenuButton(title: title, onPressed: onMenu),
                      ],
                    ),
                    _curatedBy(soft, count),
                    if (everyoneCanEdit)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSuccessDeep,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            child: Text(
                              'Everyone can edit',
                              maxLines: 1,
                              style: AppText.body11Medium.copyWith(
                                color: AppColors.textSuccessSoft,
                                height: 16.5 / 11,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                metricsText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body14SemiBold.copyWith(
                  color: AppColors.textSoft,
                  height: 16 / 14,
                  letterSpacing: 0.28,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppShadows.subtle,
      ),
      child: onTap == null
          ? content
          : Semantics(
              button: true,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(12),
                  child: content,
                ),
              ),
            ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail(this.image);

  final ImageProvider? image;

  @override
  Widget build(BuildContext context) {
    const note = EventCoverPlaceholder(noteHeight: 20);
    return SizedBox(
      width: 64,
      height: 64,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: ColoredBox(
          color: AppColors.surfaceCard,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (image == null)
                note
              else
                AppImage(
                  image: image!,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => note,
                ),
              ColoredBox(
                color: AppColors.actionPrimary.withValues(alpha: 0.05),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The three dots: a round button of 32 with no color.
class _MenuButton extends StatelessWidget {
  const _MenuButton({required this.title, required this.onPressed});

  final String title;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: 'More options for $title',
      onTap: onPressed,
      child: ExcludeSemantics(
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          child: InkWell(
            // A button that does nothing yet still takes the tap: it must not reach the card.
            onTap: onPressed ?? () {},
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 32,
              height: 32,
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/dots_13.svg',
                  width: 13.3333,
                  height: 3.33333,
                  colorFilter: const ColorFilter.mode(
                    AppColors.textSoft,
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
