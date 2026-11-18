import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_text.dart';
import 'app_side_navigation.dart';

class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.title,
    this.trailing,
    this.contentMaxWidth,
  });

  final String title;

  final Widget? trailing;

  final double? contentMaxWidth;

  @override
  Widget build(BuildContext context) {
    final brandShown = SideBarBrandScope.shownOf(context);
    final maxWidth = contentMaxWidth;
    if (maxWidth == null) return _header(20, brandShown);
    return LayoutBuilder(
      builder: (context, constraints) => _header(
        AppLayout.sideInset(constraints.maxWidth, maxWidth: maxWidth),
        brandShown,
      ),
    );
  }

  Widget _header(double side, bool brandShown) {
    return SizedBox(
      height: 64,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          brandShown ? title : 'Sala de Musica',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.title18.copyWith(
                            height: 24 / 18,
                            letterSpacing: -0.45,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10.56),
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
                    ],
                  ),
                  if (!brandShown)
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body12Medium.copyWith(
                        height: 16 / 12,
                        letterSpacing: 0.24,
                        color: AppColors.textSoft,
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
      ),
    );
  }
}
