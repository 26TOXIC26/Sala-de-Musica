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

/// One playlist of *Based on Your Taste*, for [TasteRow].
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

  /// The line under the name (the first artists of the playlist).
  final String subtitle;

  final int tracksCount;

  /// The picture (the cover of its first song). `null`: the music note.
  final ImageProvider? cover;

  /// A tap on the card.
  final VoidCallback? onTap;

  /// The small round play button. `null`: no button (nothing to play: a button that does
  /// nothing is not drawn).
  final VoidCallback? onPlay;
}

/// The row of *Based on Your Taste* that scrolls sideways: cards of 160, 16 apart, 20 from the
/// edges of the screen, 214 high. A finger drags it on a phone, and **a mouse drags it too in a
/// browser** (Flutter lets only a finger drag a list by default).
///
/// On a wide page (bonus VI.1) the page gives a [cardWidth] that fills the width of its column
/// ([cardWidthToFill]) and a [padding] that puts the first card under the headings; the row
/// is as high as its cards ([TasteCard.heightFor]).
///
/// Figma: *Horizontal scrollable taste modules* (`1:990`).
class TasteRow extends StatelessWidget {
  const TasteRow({
    super.key,
    required this.picks,
    this.cardWidth = phoneCardWidth,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  /// The width of a card on a phone (Figma), and the narrowest card of a wide page.
  static const double phoneCardWidth = 160;

  /// The space between two cards.
  static const double gap = 16;

  final List<TastePick> picks;

  /// How wide a card is (its picture is a square as wide).
  final double cardWidth;

  /// The space before the first card and after the last one.
  final EdgeInsets padding;

  /// The width of the cards when a row [width] wide shows as many of them as it holds,
  /// [maxCards] at most, each one at least [phoneCardWidth] wide and [gap] apart: the cards
  /// then fill the whole width.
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

/// A card of [TasteRow].
///
/// Figma: *Crate 1: Neo-Soul Warmth* (`1:991`), 160 wide: the picture of 160 (the chip color,
/// corners of 12, the shadow of a floating thing) with a dark fade at the bottom (the page
/// color from 80% at the bottom to nothing at the middle), and 8 from its bottom edges the pill
/// *18 Tracks* (the page color, corners of 4, 6 and 2 inside, Inter Semi Bold 10, a line of 15)
/// and a cyan round of 24 with a dark play of 5.5 x 7; 8 under the picture the name (Inter Semi
/// Bold 14, a line of 20, tracking 0.14) and the line under it (Inter Regular 12, a line of 18,
/// tracking 0.12, soft).
///
/// A wide page gives a bigger [width]: the picture stays a square, and its music note grows
/// with it (a fifth of the picture).
class TasteCard extends StatelessWidget {
  const TasteCard({
    super.key,
    required this.pick,
    this.width = TasteRow.phoneCardWidth,
  });

  final TastePick pick;

  /// How wide the card is (and how high its picture is).
  final double width;

  /// The space between the picture and the name.
  static const double _wordsGap = 8;

  /// The free space that the row keeps under the words of its cards.
  static const double _roomUnder = 8;

  /// The name of the playlist: Inter Semi Bold 14, a line of 20.
  static TextStyle get _nameStyle =>
      AppText.body14SemiBold.copyWith(height: 20 / 14, letterSpacing: 0.14);

  /// The line under the name: Inter Regular 12, a line of 18, soft.
  static TextStyle get _lineStyle =>
      AppText.body12.copyWith(letterSpacing: 0.12, color: AppColors.textSoft);

  /// How high a card [width] wide is: its square picture, 8, the name (a line of 20) and the
  /// line under it (18), and 8 under them: 214 for the card of 160 of Figma. The two lines
  /// grow with the size of the text that the phone asks for ([textScaler]), so a big text
  /// never comes out of the row. The lines are read from the styles of the two texts, so
  /// the row and the card always agree.
  static double heightFor(double width, TextScaler textScaler) {
    return width +
        _wordsGap +
        _lineHeight(_nameStyle, textScaler) +
        _lineHeight(_lineStyle, textScaler) +
        _roomUnder;
  }

  /// How high one line of text in [style] is, at the size of text of the phone.
  static double _lineHeight(TextStyle style, TextScaler textScaler) =>
      textScaler.scale(style.fontSize!) * style.height!;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    final cover = pick.cover;
    final noteHeight = width * 32 / TasteRow.phoneCardWidth;
    // The whole card is one button (the picture and the words under it, like the cards of
    // the Library); for a screen reader it says its words once, and the play button inside it
    // is a stop of its own (rule 18 of 4.4), so the card does not hide what is in it.
    return Semantics(
      // A node of its own, also under a parent with words (a button alone would take
      // the words of the parent in its label). Its tap comes from the AppTappable under it
      // (one tap for a screen reader, no second node).
      container: true,
      button: true,
      label: '${pick.title}, ${pick.subtitle}, ${_tracks(pick.tracksCount)}',
      child: AppTappable(
        onTap: pick.onTap,
        // The focus ring of the keyboard goes around the whole card (its corners are the
        // corners of the picture). The 8 between the picture and the name opens the card
        // too (the whole box counts).
        borderRadius: radius,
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
                        // The words of the card say what the picture is.
                        ExcludeSemantics(
                          child: cover == null
                              ? EventCoverPlaceholder(noteHeight: noteHeight)
                              : AppImage(
                                  image: cover,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      EventCoverPlaceholder(
                                        noteHeight: noteHeight,
                                      ),
                                ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                AppColors.backgroundPage.withValues(alpha: 0.8),
                                AppColors.surfaceTransparent,
                              ],
                              stops: const [0, 0.5],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 8,
                          right: 8,
                          bottom: 8,
                          // As high as the play round, also without it: the pill stays
                          // at the same place on every card.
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
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: _wordsGap),
              ExcludeSemantics(
                child: Text(
                  pick.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _nameStyle,
                ),
              ),
              ExcludeSemantics(
                child: Text(
                  pick.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _lineStyle,
                ),
              ),
            ],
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
        color: AppColors.backgroundPage,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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

  /// The width and the height of the round (Figma).
  static const double size = 24;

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
        // The focus ring of the keyboard is a circle around the round.
        borderRadius: BorderRadius.circular(size / 2),
        child: SizedBox(
          width: size,
          height: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.actionPrimary,
              shape: BoxShape.circle,
              boxShadow: AppShadows.subtle,
            ),
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/play_outline_7.svg',
                height: 7,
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
