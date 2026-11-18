import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_text.dart';
import 'app_tabs.dart';
import 'logo_mark.dart';

class AppSideNavigation extends StatelessWidget {
  const AppSideNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.extended = false,
  });

  final int currentIndex;

  final ValueChanged<int> onTap;

  final bool extended;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: extended ? AppLayout.sideBarWidth : AppLayout.railWidth,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surfaceTextField,
          border: Border(right: BorderSide(color: AppColors.borderSubtle)),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: SafeArea(
            right: false,
            bottom: false,
            child: SingleChildScrollView(
              primary: false,
              padding: EdgeInsets.symmetric(
                horizontal: extended ? 16 : 8,
                vertical: 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Brand(extended: extended),
                  SizedBox(height: extended ? 32 : 24),
                  for (var i = 0; i < appTabs.length; i++) ...[
                    if (i > 0) const SizedBox(height: 4),
                    _SideItem(
                      tab: appTabs[i],
                      selected: i == currentIndex,
                      extended: extended,
                      onTap: () => onTap(i),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.extended});

  final bool extended;

  @override
  Widget build(BuildContext context) {
    const sign = LogoMark(size: 40, radius: 12);
    if (!extended) {
      return ExcludeSemantics(child: Center(child: sign));
    }
    return Semantics(
      header: true,
      label: 'Sala de Musica',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            sign,
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Sala de Musica',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.title18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SideItem extends StatelessWidget {
  const _SideItem({
    required this.tab,
    required this.selected,
    required this.extended,
    required this.onTap,
  });

  final AppTab tab;
  final bool selected;
  final bool extended;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.actionPrimary : AppColors.textSoft;
    final icon = SizedBox(
      width: 24,
      height: 24,
      child: Center(
        child: SvgPicture.asset(
          tab.icon,
          width: tab.iconWidth,
          height: tab.iconHeight,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        ),
      ),
    );

    final Widget content;
    if (extended) {
      content = SizedBox(
        height: 48,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              icon,
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tab.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      (selected ? AppText.body14SemiBold : AppText.body14Medium)
                          .copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      content = SizedBox(
        height: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(height: 4),
            Text(
              tab.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body12Medium.copyWith(
                color: color,
                height: 16 / 12,
                letterSpacing: 0.24,
              ),
            ),
          ],
        ),
      );
    }

    final radius = BorderRadius.circular(12);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      onTap: onTap,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: selected
              ? AppColors.surfaceTealTint
              : AppColors.surfaceTransparent,
          borderRadius: radius,
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: selected
                ? AppColors.actionPrimary.withValues(alpha: 0.28)
                : AppColors.surfaceTransparent,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            hoverColor: AppColors.surfaceCard.withValues(alpha: 0.7),
            highlightColor: AppColors.surfaceTealTint,
            splashColor: AppColors.surfaceTealTint,
            child: Stack(
              children: [
                content,
                if (extended)
                  Positioned(
                    left: 0,
                    top: 14,
                    bottom: 14,
                    child: AnimatedContainer(
                      duration: duration,
                      curve: Curves.easeOut,
                      width: 3,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.actionPrimary
                            : AppColors.surfaceTransparent,
                        borderRadius: const BorderRadius.horizontal(
                          right: Radius.circular(3),
                        ),
                      ),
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

class SideBarBrandScope extends InheritedWidget {
  const SideBarBrandScope({
    super.key,
    required this.shown,
    required super.child,
  });

  final bool shown;

  static bool shownOf(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<SideBarBrandScope>()
            ?.shown ??
        false;
  }

  @override
  bool updateShouldNotify(SideBarBrandScope oldWidget) {
    return oldWidget.shown != shown;
  }
}
