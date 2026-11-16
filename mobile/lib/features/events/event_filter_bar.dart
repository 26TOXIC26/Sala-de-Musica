import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/mouse_drag_scroll.dart';

/// The filters of the Events list. A user can turn several on together.
enum EventFilter {
  /// Inside the time window of the event.
  liveNow('Live now'),

  /// Close to the user (the distance from the GPS).
  nearby('Nearby'),

  /// Starts in the next hour.
  startingSoon('Starting soon'),

  /// Open to everybody (`is_public`).
  public('Public'),

  /// For the invited only.
  inviteOnly('Invite-only');

  const EventFilter(this.label);

  /// The word on the chip.
  final String label;
}

/// The row of filter chips under the search box of the Events tab. It scrolls
/// sideways, from one edge of the screen to the other, and starts 20 pixels from the
/// left like the rest of the page.
///
/// Figma: `1:521`, 36 high; each chip is 32 high, a pill, 12 on the sides, 6 apart.
/// A chip that is on is cyan with a dark word; the others are the card color with a
/// soft word. *Live now* has a small green dot and *Nearby* a small radar.
///
/// (Figma also has the style chips *Vinyl Session* and *Lo-Fi*, and writes *Nearby
/// (IoT)*: an event has no style in the API, so those two are not drawn.)
///
/// A mouse can drag the row too ([MouseDragScroll]). On a wide space (a tablet, a
/// computer: [AppLayout.mediumWidth] or more) every chip has room, so the row does
/// not scroll: the chips stand in lines from the left ([Wrap]), and go on a second
/// line only when the words are very big.
class EventFilterBar extends StatelessWidget {
  const EventFilterBar({
    super.key,
    required this.selected,
    required this.onToggle,
    this.padding = 20,
  });

  /// The filters that are on.
  final Set<EventFilter> selected;

  /// Called with the filter that the user taps (to turn it on or off).
  final ValueChanged<EventFilter> onToggle;

  /// The space before the first chip and after the last one: the side space of
  /// the page (20 on a phone, like Figma).
  final double padding;

  /// The space between two chips, side by side and line under line.
  static const double _gap = 6;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= AppLayout.mediumWidth) {
          return Padding(
            // 2 pixels over and under the chips of 32: one line is 36 high, like
            // the row of a phone.
            padding: EdgeInsets.symmetric(horizontal: padding, vertical: 2),
            child: Wrap(
              spacing: _gap,
              runSpacing: _gap,
              children: [
                for (final filter in EventFilter.values) _chip(filter),
              ],
            ),
          );
        }
        return MouseDragScroll(
          child: SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: padding),
              itemCount: EventFilter.values.length,
              separatorBuilder: (context, index) => const SizedBox(width: _gap),
              itemBuilder: (context, index) {
                return Align(
                  // 2 pixels over and under the chip of 32.
                  alignment: Alignment.center,
                  child: _chip(EventFilter.values[index]),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _chip(EventFilter filter) {
    return _FilterChip(
      filter: filter,
      isOn: selected.contains(filter),
      onTap: () => onToggle(filter),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.filter,
    required this.isOn,
    required this.onTap,
  });

  final EventFilter filter;
  final bool isOn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = isOn ? AppColors.textOnPrimary : AppColors.textSoft;
    return Semantics(
      // A screen reader says "Live now, button, selected".
      container: true,
      button: true,
      selected: isOn,
      label: filter.label,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            // Figma: only the chip that is on has the light shadow.
            boxShadow: isOn ? AppShadows.subtle : null,
          ),
          child: Material(
            color: isOn ? AppColors.actionPrimary : AppColors.surfaceCard,
            shape: const StadiumBorder(),
            child: InkWell(
              onTap: onTap,
              customBorder: const StadiumBorder(),
              child: SizedBox(
                height: 32,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ..._leading(),
                      Text(
                        filter.label,
                        maxLines: 1,
                        // Figma: Inter Medium 12, a line of 16, tracking 0.24.
                        style: AppText.body12Medium.copyWith(
                          color: textColor,
                          height: 16 / 12,
                          letterSpacing: 0.24,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// What is before the word: a green dot for *Live now*, a radar for *Nearby*.
  List<Widget> _leading() {
    switch (filter) {
      case EventFilter.liveNow:
        return const [
          SizedBox(
            width: 8,
            height: 8,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.statusSuccess,
                shape: BoxShape.circle,
              ),
            ),
          ),
          SizedBox(width: 6),
        ];
      case EventFilter.nearby:
        return [
          SvgPicture.asset(
            'assets/icons/radar_13.svg',
            width: 13.3333,
            height: 13.3333,
            colorFilter: const ColorFilter.mode(
              AppColors.statusSuccess,
              BlendMode.srcIn,
            ),
          ),
          const SizedBox(width: 4),
        ];
      case EventFilter.startingSoon:
      case EventFilter.public:
      case EventFilter.inviteOnly:
        return const [];
    }
  }
}
