import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

class NowPlayingRoom {
  const NowPlayingRoom({
    required this.name,
    required this.status,
    required this.listeners,
    this.faces = const [],
    this.moreFaces = 0,
  });

  final String name;

  final String status;

  final int listeners;

  final List<String> faces;

  final int moreFaces;

  String get listenersText =>
      listeners == 1 ? '1 listener' : '$listeners listeners';
}

class RoomContextBar extends StatelessWidget {
  const RoomContextBar({super.key, required this.room});

  final NowPlayingRoom room;

  @override
  Widget build(BuildContext context) {
    final line = AppText.body12.copyWith(
      color: AppColors.textSoft,
      letterSpacing: 0.12,
    );
    return Semantics(
      label: '${room.name}, ${room.status}, ${room.listenersText}',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceTextField,
            borderRadius: BorderRadius.circular(12),
            boxShadow: AppShadows.subtle,
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: SizedBox(
              height: 34,
              child: Row(
                children: [
                  const _LiveDot(),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          room.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body12Medium.copyWith(
                            height: 16 / 12,
                            letterSpacing: 0.24,
                          ),
                        ),
                        Row(
                          children: [
                            Text(room.status, style: line),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4),
                              child: SizedBox(
                                width: 4,
                                height: 4,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceRaised,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ),
                            Flexible(
                              child: Text(
                                room.listenersText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: line,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (room.faces.isNotEmpty || room.moreFaces > 0)
                    _Faces(faces: room.faces, more: room.moreFaces),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 12,
      height: 12,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.statusSuccess,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _Faces extends StatelessWidget {
  const _Faces({required this.faces, required this.more});

  final List<String> faces;
  final int more;

  static const _looks = [
    (AppColors.surfaceRaised, AppColors.textPrimary),
    (AppColors.statusWarning, AppColors.textOnPrimary),
    (AppColors.actionPrimary, AppColors.textOnPrimary),
  ];

  @override
  Widget build(BuildContext context) {
    final faceTexts = faces.take(_looks.length).toList();
    final count = faceTexts.length + (more > 0 ? 1 : 0);
    return SizedBox(
      width: 24.0 + 16 * (count - 1),
      height: 24,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < faceTexts.length; i++)
            Positioned(
              left: i * 16.0,
              child: _Face(
                text: faceTexts[i],
                background: _looks[i].$1,
                foreground: _looks[i].$2,
              ),
            ),
          if (more > 0)
            Positioned(
              left: faceTexts.length * 16.0,
              child: _Face(
                text: '+$more',
                background: AppColors.surfaceCard,
                foreground: AppColors.textSoft,
              ),
            ),
        ],
      ),
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({
    required this.text,
    required this.background,
    required this.foreground,
  });

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        boxShadow: AppShadows.faceRing,
      ),
      child: SizedBox(
        width: 24,
        height: 24,
        child: Center(
          child: Text(
            text,
            maxLines: 1,
            style: AppText.body10.copyWith(color: foreground),
          ),
        ),
      ),
    );
  }
}
