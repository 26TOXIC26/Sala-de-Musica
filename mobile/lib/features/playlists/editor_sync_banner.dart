import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../core/realtime/socket_link.dart';

class EditorSyncBanner extends StatelessWidget {
  const EditorSyncBanner({
    super.key,
    this.status = RoomLinkStatus.live,
    this.text,
  });

  final RoomLinkStatus status;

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
