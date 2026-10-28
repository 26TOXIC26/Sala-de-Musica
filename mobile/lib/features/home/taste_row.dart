import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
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
/// Figma: *Horizontal scrollable taste modules* (`1:990`).
class TasteRow extends StatelessWidget {
  const TasteRow({super.key, required this.picks});

  final List<TastePick> picks;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 214,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context)
            .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: picks.length,
          separatorBuilder: (context, index) => const SizedBox(width: 16),
          itemBuilder: (context, index) => TasteCard(pick: picks[index]),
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
class TasteCard extends StatelessWidget {
  const TasteCard({super.key, required this.pick});

  final TastePick pick;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    final cover = pick.cover;
    // The whole card is one button (the picture and the words under it, like the cards of
    // the Library); for a screen reader it says its words once, and the play button inside it
    // is a stop of its own (rule 18 of 4.4), so the card does not hide what is in it.
    return Semantics(
      // A node of its own, also under a parent with words (a button alone would take
      // the words of the parent in its label).
      container: true,
      button: true,
      label: '${pick.title}, ${pick.subtitle}, ${_tracks(pick.tracksCount)}',
      onTap: pick.onTap,
      child: GestureDetector(
        onTap: pick.onTap,
        // The 8 between the picture and the name opens the card too.
        behavior: HitTestBehavior.opaque,
        // A screen reader taps the card with the Semantics above (no second node).
        excludeFromSemantics: true,
        child: SizedBox(
          width: 160,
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
                    height: 160,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // The words of the card say what the picture is.
                        ExcludeSemantics(
                          child: cover == null
                              ? const EventCoverPlaceholder(noteHeight: 32)
                              : Image(
                                  image: cover,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const EventCoverPlaceholder(
                                        noteHeight: 32,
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
                          height: 24,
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
              const SizedBox(height: 8),
              ExcludeSemantics(
                child: Text(
                  pick.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body14SemiBold.copyWith(
                    height: 20 / 14,
                    letterSpacing: 0.14,
                  ),
                ),
              ),
              ExcludeSemantics(
                child: Text(
                  pick.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body12.copyWith(
                    letterSpacing: 0.12,
                    color: AppColors.textSoft,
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

  final String title;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Play $title',
      onTap: onPressed,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPressed,
        child: SizedBox(
          width: 24,
          height: 24,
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
