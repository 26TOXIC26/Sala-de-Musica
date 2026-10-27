import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../core/realtime/socket_link.dart';

/// The bar under the header card of the editor that tells the state of the live link: while
/// it is live the changes of the others come by themselves (a green pulse, *Real-time sync
/// active*, and *Live* on the right).
///
/// Figma: *Real-Time Sync & Presence Banner* (`1:57`), 350 x 40: the text field color,
/// corners of 8, 8 inside, a very light shadow. On the left a box of 24 with a green dot of
/// 8 (and a ring of 12 at 75 percent), 8, and the words (Inter Medium 12, a line of 18,
/// tracking 0.12, green). On the right a cyan dot of 8, 6, and *Live* (Inter Medium 12, a line
/// of 16, tracking 0.24, soft).
///
/// Figma goes on with *· Sara is editing*; the backend does not say who is online, so the
/// words are only [text]. **Figma draws only the live state.** The app also draws the two
/// others with the same bar, so the page does not jump when the link opens: *Connecting…*
/// (the first connection is on its way) and *Reconnecting…* (the link was lost): the pulse and
/// the words are in the warning color, and *Live* is not there. A screen reader is told when
/// the state changes.
class EditorSyncBanner extends StatelessWidget {
  const EditorSyncBanner({
    super.key,
    this.status = RoomLinkStatus.live,
    this.text,
  });

  /// The state of the live link.
  final RoomLinkStatus status;

  /// The words, when they are not the ones of [status].
  final String? text;

  @override
  Widget build(BuildContext context) {
    final live = status == RoomLinkStatus.live;
    final color = live ? AppColors.statusSuccess : AppColors.statusWarning;
    final words =
        text ??
        switch (status) {
          RoomLinkStatus.live => 'Real-time sync active',
          RoomLinkStatus.connecting => 'Connecting…',
          RoomLinkStatus.reconnecting => 'Reconnecting…',
        };
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceTextField,
          borderRadius: BorderRadius.circular(8),
          boxShadow: AppShadows.subtle,
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              _Pulse(color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  words,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  // Inter Medium 12, a line of 18, tracking 0.12, green.
                  style: AppText.body12Medium.copyWith(
                    color: color,
                    letterSpacing: 0.12,
                  ),
                ),
              ),
              if (live) ...[
                const SizedBox(width: 8),
                const _Dot(size: 8, color: AppColors.actionPrimary),
                const SizedBox(width: 6),
                Text(
                  'Live',
                  style: AppText.body12Medium.copyWith(
                    color: AppColors.textSoft,
                    height: 16 / 12,
                    letterSpacing: 0.24,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A green dot of 8 with a ring of 12 around it (at 75 percent), in a box of 24.
class _Pulse extends StatelessWidget {
  const _Pulse({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 24,
        height: 24,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Opacity(opacity: 0.75, child: _Dot(size: 12, color: color)),
            _Dot(size: 8, color: color),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
