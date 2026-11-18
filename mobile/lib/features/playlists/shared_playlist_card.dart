import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/profile_link.dart';
import '../events/event_cover_placeholder.dart';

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

  final String curatorName;

  final String? curatorId;

  final int? collaborators;

  final bool everyoneCanEdit;

  final String metricsText;

  final ImageProvider? thumbnail;

  final bool topAligned;

  final VoidCallback? onTap;
  final VoidCallback? onMenu;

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
