import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../data/connection_strip.dart';
import 'preserve_image_colors.dart';

/// Where the strip is: at the top of the app, under the status bar (a wide window), or at the bottom
/// (a phone: the top is for the header of the page).
enum StripEdge { top, bottom }

/// The small header that says whether the app can reach the server (bonus VI.4, *Offline Mode*):
///
/// - **Red**, *You're offline* (and what it means: *2 changes waiting to sync*, *showing saved
///   data*), as long as the connection is lost. A tap, or *Retry*, asks the server now.
/// - **Green**, *Back online* (*sending 2 changes…*, *2 changes synced*), when the connection is
///   back; it goes away five seconds later ([backOnlineStays]).
///
/// It is one line, [height] high, at the top of the app under the status bar (a wide window) or at
/// the bottom (a phone), see [StripEdge]. What it says is `connectionStripProvider`;
/// `ConnectionStripLayer` (`lib/app`) puts it there.
///
/// The colors are the same in light mode: a red strip must stay red (the filter of light mode
/// would turn it, so [PreserveImageColors] turns it back, as for a photo).
class ConnectionStrip extends StatelessWidget {
  const ConnectionStrip({
    super.key,
    required this.content,
    required this.inset,
    this.edge = StripEdge.top,
    this.onRetry,
  });

  /// The height of the strip under the status bar.
  static const double height = 28;

  final StripContent content;

  /// The room that the phone keeps at the edge where the strip is: the status bar at the top, the
  /// bar of gestures at the bottom. The color of the strip goes behind it, so the strip reaches the
  /// edge of the screen and its line stays clear of the clock or of the gesture bar.
  final double inset;

  /// The edge of the screen where the strip is.
  final StripEdge edge;

  /// What *Retry* and a tap do. `null`: nothing (the green strip).
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final offline = content.offline;
    final style = AppText.body12Medium.copyWith(color: AppColors.textOnStatus);
    return PreserveImageColors(
      // The strip is above the pages, so no `Material` is over it: this one gives the text its style.
      child: Material(
        type: MaterialType.transparency,
        child: Semantics(
          container: true,
          liveRegion: true,
          button: onRetry != null,
          label: onRetry == null
              ? content.message
              : '${content.message}. Retry',
          onTap: onRetry,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onRetry,
            child: ColoredBox(
              color: offline ? AppColors.statusOffline : AppColors.statusOnline,
              child: Padding(
                padding: edge == StripEdge.top
                    ? EdgeInsets.only(top: inset)
                    : EdgeInsets.only(bottom: inset),
                child: SizedBox(
                  height: height,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgPicture.asset(
                          offline
                              ? 'assets/icons/cloud_off_40.svg'
                              : 'assets/icons/cloud_check_13.svg',
                          height: 14,
                          colorFilter: const ColorFilter.mode(
                            AppColors.textOnStatus,
                            BlendMode.srcIn,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            content.message,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: style,
                          ),
                        ),
                        if (onRetry != null) ...[
                          const SizedBox(width: 12),
                          Text(
                            'Retry',
                            style: style.copyWith(
                              decoration: TextDecoration.underline,
                              decorationColor: AppColors.textOnStatus,
                            ),
                          ),
                        ],
                      ],
                    ),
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
