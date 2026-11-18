import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../core/api/api_exception.dart';
import '../../core/clock/clock.dart';
import '../../core/format/duration_text.dart';
import '../../data/events_controller.dart';
import '../../data/live_room_controller.dart';
import '../../data/live_room_link.dart';
import '../../data/live_room_sync.dart';
import '../../data/my_profile_controller.dart';
import '../../data/player_controller.dart';
import '../../data/room_playback_controller.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/back_top_bar.dart';
import '../../shared/widgets/empty_state.dart';
import '../player/mini_player_bar.dart';
import '../player/mini_player_dock.dart';
import '../profile/my_avatar.dart';
import '../search/track_search_host.dart';
import '../search/track_search_sheet.dart';
import 'live_room_data.dart';
import 'invite_friends_sheet.dart';
import 'live_room_header.dart';
import 'live_room_invite_button.dart';
import 'live_room_now_card.dart';
import 'live_room_queue.dart';
import 'live_room_suggest_button.dart';
import 'live_room_toast.dart';

class LiveRoomPage extends ConsumerStatefulWidget {
  const LiveRoomPage({super.key, required this.eventId});

  final String eventId;

  static String problemText(Object error) {
    final problem = ApiException.from(error);
    if (problem.kind == ApiErrorKind.notFound) {
      return 'This room does not exist, or it is private and you are not invited.';
    }
    return problem.message;
  }

  static const Duration toastTime = Duration(seconds: 5);

  @override
  ConsumerState<LiveRoomPage> createState() => _LiveRoomPageState();
}

class _LiveRoomPageState extends ConsumerState<LiveRoomPage> {
  String? _toast;

  bool _toastIsError = true;
  Timer? _timer;

  String get eventId => widget.eventId;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.events);
    }
  }

  void _showToast(String message, {bool isError = true}) {
    _timer?.cancel();
    setState(() {
      _toast = message;
      _toastIsError = isError;
    });
    _timer = Timer(LiveRoomPage.toastTime, _hideToast);
  }

  void _hideToast() {
    _timer?.cancel();
    if (mounted) setState(() => _toast = null);
  }

  Future<void> _suggest() async {
    final room = ref.read(liveRoomProvider(eventId)).value;
    if (room == null) return;
    final controller = ref.read(liveRoomProvider(eventId).notifier);
    await showTrackSearchSheet(
      context,
      targetName: room.event.title,
      addedIds: {for (final track in room.queue) track.trackId},
      onAdd: (track) async {
        final outcome = await controller.suggest(track);
        return outcome == SuggestOutcome.added
            ? AddOutcome.added
            : AddOutcome.alreadyQueued;
      },
      onGoToQueue: () => Navigator.of(context).pop(),
    );
  }

  Future<void> _invite() async {
    final room = ref.read(liveRoomProvider(eventId)).value;
    if (room == null) return;
    final invited = await showInviteFriendsSheet(
      context,
      eventId: eventId,
      isPrivate: !room.event.isPublic,
    );
    if (invited != null && invited > 0 && mounted) {
      _showToast(
        invited == 1 ? 'Invited 1 friend.' : 'Invited $invited friends.',
        isError: false,
      );
    }
  }

  Future<void> _vote(String rowId) async {
    final message = await ref
        .read(liveRoomProvider(eventId).notifier)
        .vote(rowId);
    if (message != null && mounted) _showToast(message);
  }

  @override
  Widget build(BuildContext context) {
    final room = ref.watch(liveRoomProvider(eventId));
    final link = ref.watch(liveRoomLinkProvider(eventId));
    final myId = ref.watch(myProfileProvider.select((p) => p.value?.id));
    ref.watch(liveRoomSyncProvider(eventId));
    final clock = ref.watch(roomPlaybackProvider(eventId));
    ref.listen(roomClockProblemProvider(eventId), (previous, problem) {
      if (problem != null && previous == null && mounted) _showToast(problem);
    });
    final player = ref.watch(playerControllerProvider);
    ref.listen(playerControllerProvider.select((state) => state.problem), (
      previous,
      problem,
    ) {
      if (problem != null && mounted) _showToast(problem);
    });
    final now = ref.watch(clockProvider)();
    final isAccepted = ref.watch(
      eventsProvider.select(
        (e) => e.value?.accepted.contains(eventId) ?? false,
      ),
    );
    final inset = MediaQuery.paddingOf(context);
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final frame = _RoomFrame(constraints.biggest, inset);
          final phone = frame.layout == _RoomLayout.phone;
          final showsRoom = room.maybeWhen(
            data: (_) => true,
            orElse: () => false,
          );
          final toast = _toast == null
              ? null
              : LiveRoomToast(
                  message: _toast!,
                  isError: _toastIsError,
                  onTap: _hideToast,
                );
          return Stack(
            children: [
              Positioned.fill(
                child: room.when(
                  data: (state) {
                    final playingRow = clock?.isPlaying == true
                        ? clock!.track!.id
                        : null;

                    return _Room(
                      frame: frame,
                      data: LiveRoomData.fromRoom(
                        state.event,
                        state.queue,
                        now: now,
                        myUserId: myId,
                        isAcceptedOverride: isAccepted,
                      ),
                      onVote: _vote,
                      onSuggest: _suggest,
                      player: player,
                      playingRowId: playingRow,
                      onInvite:
                          myId != null &&
                              state.event.creatorId == myId &&
                              (!state.event.isPublic ||
                                  state.event.requiresInviteLicense)
                          ? _invite
                          : null,
                    );
                  },
                  loading: () => Padding(
                    padding: EdgeInsets.only(top: _barHeight + inset.top),
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.accentCyan,
                        semanticsLabel: 'Loading room',
                      ),
                    ),
                  ),
                  error: (error, stackTrace) {
                    final banner = AppBanner(
                      kind: AppBannerKind.error,
                      message: LiveRoomPage.problemText(error),
                      linkLabel: 'Try again',
                      onLinkPressed: () =>
                          ref.read(liveRoomProvider(eventId).notifier).reload(),
                    );
                    return Padding(
                      padding: EdgeInsets.fromLTRB(
                        frame.messageSide,
                        _barHeight + inset.top + 16,
                        frame.messageSide,
                        0,
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: phone
                            ? banner
                            : ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: AppLayout.formMaxWidth,
                                ),
                                child: banner,
                              ),
                      ),
                    );
                  },
                ),
              ),
              if (phone)
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: inset.bottom + 4,
                  child: const MiniPlayerBar(),
                )
              else
                Positioned(
                  left: frame.dockLeft,
                  right: frame.dockRight,
                  bottom: 0,
                  child: frame.layout == _RoomLayout.panes
                      ? MediaQuery.removePadding(
                          context: context,
                          removeLeft: true,
                          removeRight: true,
                          child: const MiniPlayerDock(),
                        )
                      : const MiniPlayerDock(),
                ),
              if (toast != null || link == RoomLinkStatus.reconnecting)
                Positioned(
                  top: _barHeight + inset.top + 8,
                  left: frame.messageSide,
                  right: frame.messageSide,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (link == RoomLinkStatus.reconnecting)
                        const SizedBox(height: 36),
                      if (link == RoomLinkStatus.reconnecting && toast != null)
                        const SizedBox(height: 8),
                      if (toast != null)
                        phone
                            ? toast
                            : ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: AppLayout.formMaxWidth,
                                ),
                                child: toast,
                              ),
                    ],
                  ),
                ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: BackTopBar(
                  title: 'Live Room Session',
                  onBack: () => _back(context),
                  trailing: const MyAvatar(),
                  contentMaxWidth: showsRoom
                      ? frame.contentMaxWidth
                      : frame.messageMaxWidth,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

const double _barHeight = 64;

enum _RoomLayout { phone, column, panes }

class _RoomFrame {
  factory _RoomFrame(Size size, EdgeInsets inset) {
    final width = size.width;
    if (WindowSize.forWidth(width).isCompact) {
      return _RoomFrame._(
        layout: _RoomLayout.phone,
        short: false,
        lowCard: false,
        inset: inset,
        side: 20,
        startWidth: 0,
        messageSide: 20,
        contentMaxWidth: null,
      );
    }
    final short = AppLayout.isShort(size.height);
    final panes = width >= (short ? shortPanesWidth : AppLayout.expandedWidth);
    final usable = width - inset.left - inset.right;
    final contentSize = WindowSize.forWidth(usable);
    final startWidth = short
        ? shortStartWidth
        : (contentSize == WindowSize.large ? largeStartWidth : startPaneWidth);
    final maxWidth = panes
        ? startWidth + AppLayout.columnGap + queueMaxWidth
        : AppLayout.readingMaxWidth;
    return _RoomFrame._(
      layout: panes ? _RoomLayout.panes : _RoomLayout.column,
      short: short,
      lowCard: short || (panes && size.height < roomyHeight),
      inset: inset,
      side: AppLayout.sideInset(usable, maxWidth: maxWidth),
      startWidth: startWidth,
      messageSide:
          AppLayout.pagePadding(WindowSize.forWidth(width)) +
          math.max(inset.left, inset.right),
      contentMaxWidth: maxWidth,
    );
  }

  const _RoomFrame._({
    required this.layout,
    required this.short,
    required this.lowCard,
    required this.inset,
    required this.side,
    required this.startWidth,
    required this.messageSide,
    required this.contentMaxWidth,
  });

  final _RoomLayout layout;

  final bool short;

  final bool lowCard;

  final EdgeInsets inset;

  final double side;

  final double startWidth;

  final double messageSide;

  final double? contentMaxWidth;

  static const double shortPanesWidth = 720;

  static const double startPaneWidth = 400;
  static const double largeStartWidth = 440;
  static const double shortStartWidth = 340;

  static const double queueMaxWidth = 640;

  static const double roomyHeight = 740;

  static const double dockHeight = 64 + MiniPlayerDock.bottomPadding;

  double? get messageMaxWidth =>
      contentMaxWidth == null ? null : AppLayout.formMaxWidth;

  double get left => inset.left + side;
  double get right => inset.right + side;

  double get queueLeft => left + startWidth + AppLayout.columnGap;

  double get dockLeft =>
      layout == _RoomLayout.panes ? queueLeft - MiniPlayerDock.sidePadding : 0;
  double get dockRight =>
      layout == _RoomLayout.panes ? right - MiniPlayerDock.sidePadding : 0;
}

class _Room extends StatelessWidget {
  const _Room({
    required this.frame,
    required this.data,
    required this.onVote,
    required this.onSuggest,
    required this.player,
    this.playingRowId,
    this.onInvite,
  });

  final _RoomFrame frame;

  final LiveRoomData data;

  final PlayerState player;

  final String? playingRowId;

  final VoidCallback? onInvite;

  final VoidCallback onSuggest;

  final void Function(String rowId) onVote;

  @override
  Widget build(BuildContext context) {
    final top = data.top;
    final inset = MediaQuery.paddingOf(context);

    final playing = playingRowId == null
        ? null
        : data.queue.where((t) => t.id == playingRowId).firstOrNull;
    final activeTrack = playing ?? top;
    final onActive =
        playing != null &&
        player.track != null &&
        (player.track!.id == playing.trackId || player.track!.id == playing.id);

    final header = LiveRoomHeader(
      chipLabel: data.statusLabel,
      title: data.title,
      hostName: data.hostName,
      hostId: data.hostId,
      isPublic: data.isPublic,
      votingLabel: data.votingLabel,
    );
    final card = activeTrack == null
        ? null
        : LiveRoomNowCard(
            title: activeTrack.title,
            artist: activeTrack.artist,
            cover: activeTrack.cover,
            progress: onActive ? player.progress : 0,
            elapsed: onActive
                ? durationText(player.position.inSeconds)
                : '0:00',
            length: onActive ? durationText(player.duration.inSeconds) : '0:30',
            isPlaying: onActive && player.status == PlayStatus.playing,
            isPreparing: onActive && player.status == PlayStatus.loading,
            playButton: false,
            isLive: playing != null,
            onHeart: data.canVote ? () => onVote(activeTrack.id) : null,
            short: frame.lowCard,
          );
    final actions = onInvite == null
        ? LiveRoomSuggestButton(onPressed: onSuggest)
        : Row(
            children: [
              Expanded(child: LiveRoomSuggestButton(onPressed: onSuggest)),
              const SizedBox(width: 8),
              SizedBox(
                width: LiveRoomInviteButton.width,
                child: LiveRoomInviteButton(onPressed: onInvite),
              ),
            ],
          );
    final roomBlocks = frame.short
        ? [
            header,
            const SizedBox(height: 16),
            actions,
            if (card != null) ...[const SizedBox(height: 16), card],
          ]
        : [
            header,
            const SizedBox(height: 16),
            if (card != null) ...[card, const SizedBox(height: 24)],
            actions,
          ];
    final queue = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LiveRoomQueueHeading(),
        const SizedBox(height: 12),
        if (data.queue.isEmpty)
          const EmptyState(
            iconAsset: 'assets/icons/list_music_16.svg',
            title: 'No songs yet',
            message: 'Suggest the first one.',
          )
        else
          for (var i = 0; i < data.queue.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            LiveRoomTrackRow(
              rank: i + 1,
              track: data.queue[i],
              onVote: data.canVote ? () => onVote(data.queue[i].id) : null,
            ),
          ],
      ],
    );

    final contentTop = _barHeight + inset.top + 16;
    final queueEnd =
        32 + inset.bottom + (player.track == null ? 0 : _RoomFrame.dockHeight);
    switch (frame.layout) {
      case _RoomLayout.phone:
        return SingleChildScrollView(
          padding: EdgeInsets.only(
            top: contentTop,
            bottom: 32 + inset.bottom + (player.track == null ? 0 : 76),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: header,
              ),
              const SizedBox(height: 16),
              if (card != null) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: card,
                ),
                const SizedBox(height: 24),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: actions,
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: queue,
              ),
            ],
          ),
        );
      case _RoomLayout.column:
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            frame.left,
            contentTop,
            frame.right,
            queueEnd,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [...roomBlocks, const SizedBox(height: 24), queue],
          ),
        );
      case _RoomLayout.panes:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: frame.left + frame.startWidth,
              child: SingleChildScrollView(
                primary: false,
                padding: EdgeInsets.only(
                  left: frame.left,
                  top: contentTop,
                  bottom: 32 + inset.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: roomBlocks,
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  AppLayout.columnGap,
                  contentTop,
                  frame.right,
                  queueEnd,
                ),
                child: queue,
              ),
            ),
          ],
        );
    }
  }
}
