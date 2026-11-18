import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/offline/device_network.dart';
import '../core/offline/live_connection.dart';
import '../core/offline/server_reachability.dart';
import '../data/connection_strip.dart';
import '../data/offline_sync.dart';
import '../shared/widgets/connection_strip.dart';

class ConnectionStripLayer extends ConsumerStatefulWidget {
  const ConnectionStripLayer({
    super.key,
    required this.edge,
    required this.child,
  });

  final StripEdge edge;

  final Widget child;

  @override
  ConsumerState<ConnectionStripLayer> createState() =>
      _ConnectionStripLayerState();
}

class _ConnectionStripLayerState extends ConsumerState<ConnectionStripLayer>
    with WidgetsBindingObserver {
  StripContent? _last;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!ref.read(announceConnectionProvider)) return;
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        ref.read(liveConnectionProvider).stop();
      case AppLifecycleState.resumed:
        ref.read(deviceWatcherProvider).refresh();
        ref.invalidate(liveConnectionProvider);
      case AppLifecycleState.inactive:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(announceConnectionProvider)) return widget.child;
    ref.watch(liveConnectionProvider);
    ref.watch(deviceWatcherProvider);
    final content = ref.watch(connectionStripProvider);
    if (content != null) _last = content;
    final media = MediaQuery.of(context);
    final atTop = widget.edge == StripEdge.top;
    final inset = atTop ? media.padding.top : media.padding.bottom;
    final full = inset + ConnectionStrip.height;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: content == null ? 0 : full),
      duration: media.disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, shown, _) {
        final strip = _last;
        final slot = strip == null || shown <= 0
            ? null
            : ClipRect(
                child: OverflowBox(
                  alignment: atTop
                      ? Alignment.bottomCenter
                      : Alignment.topCenter,
                  minHeight: full,
                  maxHeight: full,
                  child: ConnectionStrip(
                    content: strip,
                    inset: inset,
                    edge: widget.edge,
                    onRetry: strip.offline
                        ? () => ref.read(offlineSyncProvider.notifier).retry()
                        : null,
                  ),
                ),
              );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: atTop ? shown : 0, child: atTop ? slot : null),
            Expanded(
              child: MediaQuery(
                data: media.copyWith(
                  size: Size(
                    media.size.width,
                    math.max(0, media.size.height - shown),
                  ),
                  padding: atTop
                      ? media.padding.copyWith(
                          top: math.max(0, media.padding.top - shown),
                        )
                      : media.padding.copyWith(
                          bottom: math.max(0, media.padding.bottom - shown),
                        ),
                  viewPadding: atTop
                      ? media.viewPadding.copyWith(
                          top: math.max(0, media.viewPadding.top - shown),
                        )
                      : media.viewPadding.copyWith(
                          bottom: math.max(0, media.viewPadding.bottom - shown),
                        ),
                  viewInsets: atTop
                      ? media.viewInsets
                      : media.viewInsets.copyWith(
                          bottom: math.max(0, media.viewInsets.bottom - shown),
                        ),
                ),
                child: widget.child,
              ),
            ),
            SizedBox(height: atTop ? 0 : shown, child: atTop ? null : slot),
          ],
        );
      },
    );
  }
}
