import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/offline/offline_cache.dart';
import '../../core/offline/server_reachability.dart';
import '../../core/realtime/link_health.dart';
import '../../data/login_status.dart';
import '../../data/offline_sync.dart';
import '../../data/pending_queue.dart';
import 'pressable_surface.dart';
import 'reconnecting_pill.dart';

/// What the pill says (bonus VI.4, *Offline Mode*).
enum OfflinePillKind {
  /// The server cannot be reached: the app shows what the phone saved.
  offline,

  /// The server answered again and the waiting changes are going out.
  syncing,

  /// The waiting changes were all taken by the server.
  done,

  /// The server refused some of the changes (see [OfflinePill.lines]).
  problems,
}

/// A small card that tells the user the app works **offline**: that what they see is a saved
/// copy, how many of their changes wait on the phone, and, after the server is back, what
/// happened to those changes. One tap: *Try again* when offline, close when it is a report.
///
/// The surface and the colors are the ones of [ReconnectingPill] (the warning tint on the page
/// color) so the app has one language for *the connection is not good*; a report that went
/// well uses the teal tint. Nothing in it turns: a card that animates for ever would keep
/// `pumpAndSettle` of the tests from ending.
class OfflinePill extends StatelessWidget {
  const OfflinePill({
    super.key,
    required this.kind,
    required this.lines,
    this.onTap,
  });

  final OfflinePillKind kind;

  /// The sentences, one under the other. The first one is the main one.
  final List<String> lines;

  /// The tap (*Try again*, or close the report).
  final VoidCallback? onTap;

  /// The widest the card gets.
  static const double maxWidth = 340;

  @override
  Widget build(BuildContext context) {
    final good =
        kind == OfflinePillKind.done || kind == OfflinePillKind.syncing;
    final color = good ? AppColors.actionPrimary : AppColors.textWarning;
    final asset = switch (kind) {
      OfflinePillKind.offline => 'assets/icons/cloud_off_40.svg',
      OfflinePillKind.syncing => 'assets/icons/synced_12.svg',
      OfflinePillKind.done => 'assets/icons/cloud_check_13.svg',
      OfflinePillKind.problems => 'assets/icons/cloud_off_40.svg',
    };
    const shape = BorderRadius.all(Radius.circular(18));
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
              color: good
                  ? AppColors.surfaceTealTint
                  : AppColors.surfaceWarningTint,
              borderColor: color.withValues(alpha: 0.35),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: SvgPicture.asset(
                      asset,
                      height: 14,
                      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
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

/// What the pill of the app should show now, or `null` for nothing: a report that waits for
/// the user, the changes going out, or the offline state (only when it matters: the phone has
/// changes that wait, or a saved copy on the screen).
final offlinePillProvider =
    Provider<({OfflinePillKind kind, List<String> lines})?>((ref) {
      final reachability = ref.watch(serverReachabilityProvider);
      final sync = ref.watch(offlineSyncProvider);
      final waiting = ref.watch(pendingQueueProvider).length;
      final plural = waiting == 1 ? 'change' : 'changes';

      if (sync.syncing) {
        return (
          kind: OfflinePillKind.syncing,
          lines: ['Sending $waiting $plural…'],
        );
      }
      if (reachability.offline &&
          (waiting > 0 || ref.watch(offlineCacheProvider).hasData)) {
        return (
          kind: OfflinePillKind.offline,
          lines: [
            waiting > 0
                ? 'Offline · $waiting $plural waiting to sync'
                : 'Offline · showing saved data',
            'Tap to try again. Your changes are kept on this phone.',
          ],
        );
      }
      final report = sync.report;
      if (report != null) {
        if (report.clean) {
          final sent = report.sent;
          return (
            kind: OfflinePillKind.done,
            lines: [
              'Back online · $sent ${sent == 1 ? 'change' : 'changes'} synced',
            ],
          );
        }
        final shown = report.problems.take(3).toList();
        final more = report.problems.length - shown.length;
        return (
          kind: OfflinePillKind.problems,
          lines: [
            report.sent > 0
                ? 'Back online · ${report.sent} synced, '
                      '${report.problems.length} not applied'
                : 'Back online · ${report.problems.length} not applied',
            ...shown,
            if (more > 0) '+ $more more',
          ],
        );
      }
      return null;
    });

/// The layer over every page that shows the [OfflinePill]: in the middle, under the header of
/// the page, where [ReconnectingLayer] puts its pill (and under that pill when both show).
///
/// It is in the `builder` of the app, so it also keeps [offlineSyncProvider] alive: the
/// changes of the user are sent whatever page is open.
class OfflineLayer extends ConsumerWidget {
  const OfflineLayer({super.key, required this.child});

  /// The pages of the app.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The page *Can't reach the server* already says it all (and offers *Continue offline*).
    final unreachable =
        ref.watch(loginStatusProvider) == LoginStatus.unreachable;
    final pill = unreachable ? null : ref.watch(offlinePillProvider);
    final health = ref.watch(linkHealthProvider);
    // `ListenableBuilder`: the health of the links is a `ChangeNotifier` that tells its
    // listeners, and `ref.watch` would not draw the layer again when a link is lost.
    return ListenableBuilder(
      listenable: health,
      builder: (context, _) => Stack(
        children: [
          Positioned.fill(child: child),
          if (pill != null)
            Positioned(
              // Under the *Reconnecting…* pill (36 high, 8 under it) when it shows.
              top:
                  MediaQuery.paddingOf(context).top +
                  ReconnectingLayer.top +
                  (health.anyLost ? 44 : 0),
              left: 16,
              right: 16,
              child: Center(
                child: OfflinePill(
                  kind: pill.kind,
                  lines: pill.lines,
                  onTap: switch (pill.kind) {
                    OfflinePillKind.offline =>
                      () => ref.read(offlineSyncProvider.notifier).retry(),
                    OfflinePillKind.syncing => null,
                    _ =>
                      () => ref
                          .read(offlineSyncProvider.notifier)
                          .dismissReport(),
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
