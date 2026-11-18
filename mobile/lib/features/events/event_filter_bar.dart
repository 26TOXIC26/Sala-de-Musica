import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/mouse_drag_scroll.dart';

enum EventFilter {
  liveNow('Live now'),

  nearby('Nearby'),

  startingSoon('Starting soon'),

  public('Public'),

  inviteOnly('Invite-only');

  const EventFilter(this.label);

  final String label;
}

class EventFilterBar extends StatelessWidget {
  const EventFilterBar({
    super.key,
    required this.selected,
    required this.onToggle,
    this.padding = 20,
  });

  final Set<EventFilter> selected;

  final ValueChanged<EventFilter> onToggle;

  final double padding;

  static const double _gap = 6;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= AppLayout.mediumWidth) {
          return Padding(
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
      container: true,
      button: true,
      selected: isOn,
      label: filter.label,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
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
