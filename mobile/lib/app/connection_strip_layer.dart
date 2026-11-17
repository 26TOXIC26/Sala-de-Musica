import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/offline/device_network.dart';
import '../core/offline/live_connection.dart';
import '../core/offline/server_reachability.dart';
import '../data/connection_strip.dart';
import '../data/offline_sync.dart';
import '../shared/widgets/connection_strip.dart';

/// Puts the [ConnectionStrip] at one edge of the app, and **pushes the pages away** while it is there
/// (a strip that covered a page would hide its header or its tabs).
///
/// - **A phone** ([StripEdge.bottom]): the strip is at the **bottom**, under the tabs. The top of a phone
///   is for the header of the page.
/// - **A wide window** ([StripEdge.top]): the strip is a small header at the top, under the status bar.
///
/// `MusicRoomApp` chooses the edge from the size of the window (it is the frame of the app, so it may
/// read it). The strip takes the place of the room that the phone keeps at that edge (the status bar,
/// or the bar of gestures): while it is out, the pages get a [MediaQuery] with the screen that is
/// left (shorter by the strip) and no room for that edge (the strip has it), so a page lays itself out
/// as on a screen that stops at the strip, and nothing is counted twice. The keyboard is counted too:
/// it covers the strip, so the pages only lose what goes over them.
///
/// The strip slides in and out ([MediaQuery.disableAnimationsOf] turns the slide off), and the room of
/// the pages follows it, frame by frame. The tree of the pages is the same with or without the strip,
/// and at either edge (only the numbers of its `MediaQuery` change), so the pages keep their state
/// when it comes and goes, or when the window changes its size.
///
/// **It is live.** While the strip is on duty, this layer keeps the live connection of the app
/// ([liveConnectionProvider]: a WebSocket `ws/live/` with a ping every few seconds) alive, and follows
/// the network of the device ([deviceWatcherProvider]: the WiFi turned off, the browser that says
/// *offline*), so the strip turns red when the server goes or the network goes, and green when it is
/// back, **without the user doing anything**. The connection rests while the app is in the
/// background (a phone does not keep a socket for an app that is not on the screen) and starts again,
/// with a new check, when the app comes back.
///
/// With `announceConnectionProvider` off (the tests) it is just the pages.
class ConnectionStripLayer extends ConsumerStatefulWidget {
  const ConnectionStripLayer({
    super.key,
    required this.edge,
    required this.child,
  });

  /// Where the strip is: the bottom on a phone, the top on a wide window.
  final StripEdge edge;

  /// The pages of the app.
  final Widget child;

  @override
  ConsumerState<ConnectionStripLayer> createState() =>
      _ConnectionStripLayerState();
}

class _ConnectionStripLayerState extends ConsumerState<ConnectionStripLayer>
    with WidgetsBindingObserver {
  /// What the strip said last: it keeps saying it while it slides away.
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

  /// The app goes to the background: the live connection rests. The app comes back: it starts again
  /// (a new connection, so the first thing that it does is to check that the server is there).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!ref.read(announceConnectionProvider)) return;
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        ref.read(liveConnectionProvider).stop();
      case AppLifecycleState.resumed:
        // The network may have changed while the app was away: look at it again, and start a new
        // connection (its first ping checks that the server is there).
        ref.read(deviceWatcherProvider).refresh();
        ref.invalidate(liveConnectionProvider);
      case AppLifecycleState.inactive:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(announceConnectionProvider)) return widget.child;
    // The live connection is on while the strip is: it is what makes the strip live. So is the
    // watcher of the network of the device (the WiFi turned off is *offline*, whatever the server says).
    ref.watch(liveConnectionProvider);
    ref.watch(deviceWatcherProvider);
    final content = ref.watch(connectionStripProvider);
    if (content != null) _last = content;
    final media = MediaQuery.of(context);
    final atTop = widget.edge == StripEdge.top;
    final inset = atTop ? media.padding.top : media.padding.bottom;
    final full = inset + ConnectionStrip.height;
    return TweenAnimationBuilder<double>(
      // How much of the strip is out: from nothing to all of it.
      tween: Tween<double>(end: content == null ? 0 : full),
      duration: media.disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, shown, _) {
        final strip = _last;
        // The strip is whole and slides in from its edge: its line shows first.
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
            // Both slots are always there, so the pages keep their place in the tree.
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
