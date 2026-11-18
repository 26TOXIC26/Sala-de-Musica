import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/app_tappable.dart';
import '../../shared/widgets/mouse_drag_scroll.dart';
import '../../shared/widgets/responsive_layout.dart';
import '../events/event_cover_placeholder.dart';

class TastePick {
  const TastePick({
    required this.title,
    required this.subtitle,
    required this.tracksCount,
    this.cover,
    this.onTap,
    this.onPlay,
  });

  final String title;

  final String subtitle;

  final int tracksCount;

  final ImageProvider? cover;

  final VoidCallback? onTap;

  final VoidCallback? onPlay;
}

class TasteRow extends StatelessWidget {
  const TasteRow({
    super.key,
    required this.picks,
    this.cardWidth = phoneCardWidth,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  static const double phoneCardWidth = 160;

  static const double gap = 16;

  final List<TastePick> picks;

  final double cardWidth;

  final EdgeInsets padding;

  static double cardWidthToFill(double width, {required int maxCards}) {
    final count = ResponsiveGrid.columnsFor(
      width,
      minItemWidth: phoneCardWidth,
      maxColumns: maxCards,
      spacing: gap,
    );
    return (width - gap * (count - 1)) / count;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: TasteCard.heightFor(cardWidth, MediaQuery.textScalerOf(context)),
      child: MouseDragScroll(
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: padding,
          itemCount: picks.length,
          separatorBuilder: (context, index) => const SizedBox(width: gap),
          itemBuilder: (context, index) =>
              TasteCard(pick: picks[index], width: cardWidth),
        ),
      ),
    );
  }
}

class TasteCard extends StatefulWidget {
  const TasteCard({
    super.key,
    required this.pick,
    this.width = TasteRow.phoneCardWidth,
  });

  final TastePick pick;

  final double width;

  static const double _wordsGap = 8;

  static const double _roomUnder = 8;

  static const double _radius = 16;

  static TextStyle get _nameStyle =>
      AppText.body14SemiBold.copyWith(height: 20 / 14, letterSpacing: 0.14);

  static TextStyle get _lineStyle =>
      AppText.body12.copyWith(letterSpacing: 0.12, color: AppColors.textSoft);

  static double heightFor(double width, TextScaler textScaler) {
    return width +
        _wordsGap +
        _lineHeight(_nameStyle, textScaler) +
        _lineHeight(_lineStyle, textScaler) +
        _roomUnder;
  }

  static double _lineHeight(TextStyle style, TextScaler textScaler) =>
      textScaler.scale(style.fontSize!) * style.height!;

  @override
  State<TasteCard> createState() => _TasteCardState();
}

class _TasteCardState extends State<TasteCard> {
  bool _hovered = false;

  void _hover(bool value) {
    if (_hovered != value) setState(() => _hovered = value);
  }

  @override
  Widget build(BuildContext context) {
    final pick = widget.pick;
    final width = widget.width;
    final radius = BorderRadius.circular(TasteCard._radius);
    final cover = pick.cover;
    final noteHeight = width * 32 / TasteRow.phoneCardWidth;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return Semantics(
      container: true,
      button: true,
      label: '${pick.title}, ${pick.subtitle}, ${_tracks(pick.tracksCount)}',
      child: AppTappable(
        onTap: pick.onTap,
        borderRadius: radius,
        child: MouseRegion(
          onEnter: (_) => _hover(true),
          onExit: (_) => _hover(false),
          child: SizedBox(
            width: width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    boxShadow: AppShadows.floating,
                  ),
                  child: ClipRRect(
                    borderRadius: radius,
                    child: SizedBox(
                      height: width,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ExcludeSemantics(
                            child: AnimatedScale(
                              scale: _hovered ? 1.04 : 1,
                              duration: duration,
                              curve: Curves.easeOut,
                              child: cover == null
                                  ? EventCoverPlaceholder(
                                      noteHeight: noteHeight,
                                    )
                                  : AppImage(
                                      image: cover,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              EventCoverPlaceholder(
                                                noteHeight: noteHeight,
                                              ),
                                    ),
                            ),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  AppColors.backgroundPage.withValues(
                                    alpha: 0.9,
                                  ),
                                  AppColors.surfaceTransparent,
                                ],
                                stops: const [0, 0.62],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 10,
                            right: 10,
                            bottom: 10,
                            height: _PlayRound.size,
                            child: Row(
                              children: [
                                ExcludeSemantics(
                                  child: _CountPill(count: pick.tracksCount),
                                ),
                                const Spacer(),
                                if (pick.onPlay case final onPlay?)
                                  _PlayRound(
                                    title: pick.title,
                                    onPressed: onPlay,
                                  ),
                              ],
                            ),
                          ),
                          IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: radius,
                                border: Border.all(
                                  color: AppColors.textPrimary.withValues(
                                    alpha: 0.08,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: TasteCard._wordsGap),
                ExcludeSemantics(
                  child: TweenAnimationBuilder<Color?>(
                    tween: ColorTween(
                      end: _hovered
                          ? AppColors.actionPrimary
                          : AppColors.textPrimary,
                    ),
                    duration: duration,
                    builder: (context, color, _) => Text(
                      pick.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TasteCard._nameStyle.copyWith(color: color),
                    ),
                  ),
                ),
                ExcludeSemantics(
                  child: Text(
                    pick.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TasteCard._lineStyle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _tracks(int count) => count == 1 ? '1 Track' : '$count Tracks';

class _CountPill extends StatelessWidget {
  const _CountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.backgroundPage.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.textPrimary.withValues(alpha: 0.1)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          _tracks(count),
          style: AppText.body10.copyWith(
            fontWeight: FontWeight.w600,
            height: 15 / 10,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _PlayRound extends StatelessWidget {
  const _PlayRound({required this.title, required this.onPressed});

  static const double size = 32;

  final String title;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Play $title',
      onTap: onPressed,
      excludeSemantics: true,
      child: AppTappable(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(size / 2),
        child: SizedBox(
          width: size,
          height: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.actionPrimary,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.backgroundPage.withValues(alpha: 0.4),
                width: 2,
              ),
              boxShadow: AppShadows.subtle,
            ),
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/play_outline_7.svg',
                height: 9,
                colorFilter: const ColorFilter.mode(
                  AppColors.textOnPrimary,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
