import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/realtime/link_health.dart';
import '../../data/offline_sync.dart';
import 'pressable_surface.dart';
import 'reconnecting_pill.dart';

/// The card that tells the user which of their changes the server **refused** when the phone sent
/// what it had kept offline (bonus VI.4, *Offline Mode*): *1 change could not be applied*, then one
/// sentence for each (*Could not add “Blinding Lights” to “Gym”: ...*). The strip at the top of the
/// app says that the connection is back; this card is for what the user must read, so it stays
/// until they tap it.
///
/// The surface and the colors are the ones of [ReconnectingPill] (the warning tint on the page
/// color): the app has one language for *the connection is not good*.
class SyncProblemsCard extends StatelessWidget {
  const SyncProblemsCard({super.key, required this.lines, this.onTap});

  /// The sentences, one under the other. The first one is the main one.
  final List<String> lines;

  /// The tap (it closes the card).
  final VoidCallback? onTap;

  /// The widest the card gets.
  static const double maxWidth = 340;

  @override
  Widget build(BuildContext context) {
    const shape = BorderRadius.all(Radius.circular(18));
    const color = AppColors.textWarning;
    return Semantics(
      container: true,
      liveRegion: true,
      button: onTap != null,
      label: lines.join('. '),
      onTap: onTap,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth, minHeight: 36),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.backgroundPage,
            borderRadius: shape,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: PressableSurface(
              onTap: onTap,
              borderRadius: shape,
              color: AppColors.surfaceWarningTint,
              borderColor: color.withValues(alpha: 0.35),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: SvgPicture.asset(
                      'assets/icons/triangle_alert.svg',
                      height: 14,
                      colorFilter: const ColorFilter.mode(
                        color,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < lines.length; i++)
                          Text(
                            lines[i],
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style:
                                (i == 0 ? AppText.body12Medium : AppText.body12)
                                    .copyWith(
                                      color: i == 0
                                          ? color
                                          : AppColors.textSoft,
                                    ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The sentences of the card, or `null` for no card: only when the last synchronisation had changes
/// that the server refused. (It watches the synchronisation, so the app keeps it alive.)
final syncProblemsProvider = Provider<List<String>?>((ref) {
  final report = ref.watch(offlineSyncProvider).report;
  if (report == null || report.clean) return null;
  final count = report.problems.length;
  final shown = report.problems.take(3).toList();
  final more = count - shown.length;
  return [
    '$count ${count == 1 ? 'change' : 'changes'} could not be applied'
        '${report.sent > 0 ? ' (${report.sent} synced)' : ''}',
    ...shown,
    if (more > 0) '+ $more more',
  ];
});

/// The layer over every page that shows the [SyncProblemsCard]: in the middle, under the header of
/// the page, where [ReconnectingLayer] puts its pill (and under that pill when both show).
///
/// It is in the `builder` of the app, so it also keeps [offlineSyncProvider] alive: the changes of
/// the user are sent whatever page is open.
class SyncProblemsLayer extends ConsumerWidget {
  const SyncProblemsLayer({super.key, required this.child});

  /// The pages of the app.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lines = ref.watch(syncProblemsProvider);
    final health = ref.watch(linkHealthProvider);
    // `ListenableBuilder`: the health of the links is a `ChangeNotifier` that tells its
    // listeners, and `ref.watch` would not draw the layer again when a link is lost.
    return ListenableBuilder(
      listenable: health,
      builder: (context, _) => Stack(
        children: [
          Positioned.fill(child: child),
          if (lines != null)
            Positioned(
              // Under the *Reconnecting…* pill (36 high, 8 under it) when it shows.
              top:
                  MediaQuery.paddingOf(context).top +
                  ReconnectingLayer.top +
                  (health.anyLost ? 44 : 0),
              left: 16,
              right: 16,
              child: Center(
                child: SyncProblemsCard(
                  lines: lines,
                  onTap: () =>
                      ref.read(offlineSyncProvider.notifier).dismissReport(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
