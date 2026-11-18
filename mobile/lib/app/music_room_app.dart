import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/action_log.dart';
import '../data/device_link.dart';
import '../data/theme_controller.dart';
import '../shared/widgets/connection_strip.dart';
import '../shared/widgets/reconnecting_pill.dart';
import '../shared/widgets/sync_problems_card.dart';
import 'connection_strip_layer.dart';
import 'router/app_router.dart';
import 'theme/app_colors.dart';
import 'theme/app_layout.dart';
import 'theme/app_theme.dart';

class MusicRoomApp extends ConsumerWidget {
  const MusicRoomApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeControllerProvider);

    ref.listen(deviceLinkProvider, (previous, next) {});
    ref.listen(appOpenLogProvider, (previous, next) {});

    return MaterialApp.router(
      title: 'Sala de Musica',
      color: AppColors.backgroundPage,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      themeAnimationDuration: Duration.zero,
      builder: (context, page) {
        Widget content = ConnectionStripLayer(
          edge: WindowSize.of(context).isCompact
              ? StripEdge.bottom
              : StripEdge.top,
          child: SyncProblemsLayer(child: ReconnectingLayer(child: page!)),
        );
        if (!WindowSize.of(context).isCompact) {
          final theme = Theme.of(context);
          content = Theme(
            data: theme.copyWith(
              snackBarTheme: theme.snackBarTheme.copyWith(
                width: AppLayout.sheetMaxWidth,
              ),
            ),
            child: content,
          );
        }
        if (themeMode == ThemeMode.light) {
          content = ColorFiltered(
            colorFilter: const ColorFilter.matrix(
              AppTheme.lightColorFilterMatrix,
            ),
            child: content,
          );
        }
        return content;
      },
      routerConfig: router,
    );
  }
}
