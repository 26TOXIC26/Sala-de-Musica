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
import '../../data/live_room_playback.dart';
import '../../data/my_profile_controller.dart';
import '../../data/player_controller.dart';
import '../../data/track.dart';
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

/// The live room of one event (`/events/<id>`): the name of the room, the song with the
/// most votes, the button *Suggest a track*, and the queue with the vote buttons.
///
/// Figma: "Live Room Session & Live Voting" (`1:1355`), 390 wide. It scrolls **under** the
/// frosted [BackTopBar] (64 high): the content starts under it, the header and the
/// two big blocks have 20 on the sides, the blocks are 16 and 24 apart, and the page ends
/// with 32. It is not a tab (no bottom bar).
///
/// **It loads the room each time that it opens** ([liveRoomProvider]: `GET events/{id}/`
/// and `GET events/{id}/queue/`, so the votes of the user are fresh): a cyan spinner while
/// the calls run; when they fail, the error banner with *Try again* (a room that does not
/// exist, or a private room that the user is not invited to, is a 404: the banner says
/// so); and the room when it is there. A queue with no song shows *No songs yet*.
///
/// **The vote buttons work** (4.15, see [LiveRoomController.vote]): a tap votes up at
/// once and a second tap takes the vote back; the queue is ranked again. When the
/// backend says no (*You are outside the event perimeter...*), the song goes back to what
/// it was and the sentence shows in a [LiveRoomToast] under the bar for a few seconds.
///
/// **The button *Suggest a track* opens the search** (4.17): the sheet *Add a track* with
/// *Adding to:* and the name of the room. A song that is chosen goes to the queue and shows
/// in every phone (the socket tells them); a song that is in the queue already shows as
/// added, and one that somebody suggested a moment ago gets the warning banner *This track
/// is already in the queue*. The heart and the play button do nothing yet: 4.19 plays the
/// preview.
///
/// **The top song plays** (4.19, decision D1: every phone plays the 30 second preview of the
/// top song, alone): see [LiveRoomPlayback]. The round button of the big card plays and
/// pauses it, the line and the times follow it, and the mini player is at the bottom (its
/// card opens Now Playing). A preview that cannot be played is told under the bar.
///
/// **The host can invite friends** (4.18): in a room that needs invitations (a private room,
/// or one where only invited people vote) the host sees a second button, *Invite*, next to
/// *Suggest a track* (Figma has a button of the same size there); it opens the sheet *Invite
/// friends* ([InviteFriendsHost]), and a message under the bar says how many friends were
/// invited.
///
/// **It follows the other users in real time** (4.16, see [LiveRoomLink]): the page keeps
/// the socket of the room open, and when somebody votes or suggests a song the queue is
/// ranked again by itself (the votes of the user are kept). While the socket is lost the
/// pill *Reconnecting…* shows under the bar, above the toast (if there is one).
///
/// **Not drawn, because the backend has nothing for them:** the toast *Julian just voted
/// for Borderline*, the number of listeners (*34 listening*) and the button with their
/// faces, the second host, the badge *ON AIR*, the button *Suggest Skip 2/5*, *LIVE
/// SYNC*, the lines *+3 votes in last 2m* and *Queued by*, and the note *Dynamic Rooftop
/// Crossfade*.
///
/// **It follows the size of the window** (bonus VI.1, see [_RoomLayout]): the Figma
/// column on a phone, the same column in the middle of a tablet, and on a computer the
/// room and the queue side by side, each pane scrolling by itself.
class LiveRoomPage extends ConsumerStatefulWidget {
  const LiveRoomPage({super.key, required this.eventId});

  /// The id of the event.
  final String eventId;

  /// The sentence for a problem. A 404 is the answer for a room that does not exist and
  /// also for a private room that the user cannot see: the backend does not say which.
  static String problemText(Object error) {
    final problem = ApiException.from(error);
    if (problem.kind == ApiErrorKind.notFound) {
      return 'This room does not exist, or it is private and you are not invited.';
    }
    return problem.message;
  }

  /// How long a message stays under the bar.
  static const Duration toastTime = Duration(seconds: 5);

  @override
  ConsumerState<LiveRoomPage> createState() => _LiveRoomPageState();
}

class _LiveRoomPageState extends ConsumerState<LiveRoomPage> {
  /// The message under the bar, or `null`.
  String? _toast;

  /// Is the message a problem (a red dot) or good news (a cyan dot)?
  bool _toastIsError = true;
  Timer? _timer;
  String? _lastTopTrackId;
  String? _activeTrackId;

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

  /// Shows a message for a few seconds (a new one takes the place of the old one).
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

  /// *Suggest a track*: the search sheet opens with this room as the target. A song
  /// that is chosen goes to the queue ([LiveRoomController.suggest]); the songs that are
  /// in the queue already show as added, and a song that somebody else suggested a
  /// moment ago gets the warning banner (with a link that closes the sheet and shows the
  /// queue).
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

  /// *Invite*: the sheet *Invite friends* opens. When invitations were sent, a message
  /// under the bar says how many.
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

  /// The round button of the big card: plays the preview of the top song, or pauses it.
  void _play(Track song) {
    ref.read(playerControllerProvider.notifier).toggle(song);
  }

  /// A tap on the vote button of a song.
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
    // What plays in this room: the top song (decision D1). Watching it starts it.
    ref.watch(liveRoomPlaybackProvider(eventId));
    final player = ref.watch(playerControllerProvider);
    // A preview that cannot be played is told under the bar (the player only says it).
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
      // The room is not a tab: its space is the whole window. Its layout follows that
      // space (bonus VI.1, see [_RoomLayout]).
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
                    final topTrack = state.queue.isEmpty
                        ? null
                        : state.queue.first;
                    final topTrackId = topTrack?.trackId ?? topTrack?.id;
                    final currentPlayingId = player.track?.id;
                    final isPlayingOrLoading =
                        player.status == PlayStatus.playing ||
                        player.status == PlayStatus.loading;
                    final isTrackInQueue =
                        currentPlayingId != null &&
                        state.queue.any(
                          (q) =>
                              q.trackId == currentPlayingId ||
                              q.id == currentPlayingId,
                        );

                    if (topTrackId != _lastTopTrackId) {
                      _lastTopTrackId = topTrackId;
                      if (player.status == PlayStatus.paused ||
                          !isTrackInQueue) {
                        _activeTrackId = topTrackId;
                      }
                    }

                    if (isTrackInQueue &&
                        (isPlayingOrLoading || _activeTrackId == null)) {
                      _activeTrackId = currentPlayingId;
                    }

                    final queueTrackToPlay = state.queue
                        .where(
                          (q) =>
                              q.trackId == _activeTrackId ||
                              q.id == _activeTrackId,
                        )
                        .firstOrNull;
                    final activeSong =
                        queueTrackToPlay?.toTrack() ??
                        (state.queue.isEmpty
                            ? null
                            : state.queue.first.toTrack());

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
                      activeSong: activeSong,
                      activeTrackId: _activeTrackId,
                      onPlay: _play,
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
                        // A wide window keeps the sentence short enough to read.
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
              // The mini player: the same one as in the tabs, so the preview that plays
              // can be paused or opened (Now Playing) from the room too. It is there only
              // while a song is loaded.
              if (phone)
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: inset.bottom + 4,
                  child: const MiniPlayerBar(),
                )
              else
                // A wide window floats the card of the tabs ([MiniPlayerDock]): in the
                // middle of the column, or under the queue when the room has two panes.
                Positioned(
                  left: frame.dockLeft,
                  right: frame.dockRight,
                  bottom: 0,
                  child: frame.layout == _RoomLayout.panes
                      // The place of the queue already keeps the room of a notch.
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
                  // The pill is above the message, 8 apart.
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // The place of the pill of the app (`ReconnectingLayer`), which
                      // shows while the link is lost: the message goes under it.
                      if (link == RoomLinkStatus.reconnecting)
                        const SizedBox(height: 36),
                      if (link == RoomLinkStatus.reconnecting && toast != null)
                        const SizedBox(height: 8),
                      if (toast != null)
                        // On a wide window a long message takes a few lines in the
                        // middle (under the pill) instead of one line across it.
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
                  // The arrow and the picture stand at the edges of the content (of
                  // the sentence, while the room is not there).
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

/// The height of the frosted bar at the top of the room ([BackTopBar]), under the
/// notch.
const double _barHeight = 64;

/// How the room is laid out, from the size of its space (bonus VI.1).
enum _RoomLayout {
  /// A phone (under 600 wide): the page of Figma, one column with 20 on the sides.
  phone,

  /// A tablet held upright, a narrow window, or a small phone held sideways: the
  /// same column, in the middle, at most [AppLayout.readingMaxWidth] wide.
  column,

  /// A big tablet or a computer (or a phone held sideways that is wide enough):
  /// the room on the left (the header, the big card and the buttons) and the queue
  /// on the right. Each pane scrolls by itself, so the song that plays stays in
  /// sight beside a long queue.
  panes,
}

/// Where the parts of the room go in a space of [size] (the window, under a notch
/// of [inset]): the layout, the side room of the content, and the places of the
/// overlays (the mini player, the messages).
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
    // The space between the notches; the content is in its middle.
    final usable = width - inset.left - inset.right;
    final contentSize = WindowSize.forWidth(usable);
    final startWidth = short
        ? shortStartWidth
        : (contentSize == WindowSize.large ? largeStartWidth : startPaneWidth);
    // The two panes are as wide as the room pane, the space between them and the
    // queue at its widest.
    final maxWidth = panes
        ? startWidth + AppLayout.columnGap + queueMaxWidth
        : AppLayout.readingMaxWidth;
    return _RoomFrame._(
      layout: panes ? _RoomLayout.panes : _RoomLayout.column,
      short: short,
      // A room pane that is too low for the Figma card (a laptop, with the bars
      // of the browser) gets the low card too, so *Suggest a track* stays in sight.
      lowCard: short || (panes && size.height < roomyHeight),
      inset: inset,
      side: AppLayout.sideInset(usable, maxWidth: maxWidth),
      startWidth: startWidth,
      // The messages stay in the middle of the window, under the pill of the
      // app (which does not know the notches).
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

  /// `true`: a low window (a phone held sideways). The buttons come before the big
  /// card, so *Suggest a track* is in sight without a scroll.
  final bool short;

  /// `true`: the big card is the low one ([LiveRoomNowCard.short]): on a low
  /// window (a phone held sideways), and in a room pane lower than [roomyHeight].
  final bool lowCard;

  /// The notches and the bars of the system.
  final EdgeInsets inset;

  /// The room on each side of the content, inside the notches.
  final double side;

  /// The width of the room pane on the left ([_RoomLayout.panes] only).
  final double startWidth;

  /// The room on each side of the messages under the bar.
  final double messageSide;

  /// The widest that the content gets: the arrow and the picture of the bar stand
  /// at its edges. `null` on a phone (the bar of Figma).
  final double? contentMaxWidth;

  /// From this width a low window (a phone held sideways) shows the two panes; a
  /// narrower one keeps one column.
  static const double shortPanesWidth = 720;

  /// The width of the room pane: on a big tablet or a small window of a computer,
  /// on a big window of a computer ([WindowSize.large]), and on a phone held
  /// sideways (narrower, so the queue keeps the room for its rows).
  static const double startPaneWidth = 400;
  static const double largeStartWidth = 440;
  static const double shortStartWidth = 340;

  /// The widest that the queue gets. A row that is wider than this puts the vote
  /// button too far from the title, so a big window keeps the two panes together in
  /// the middle instead.
  static const double queueMaxWidth = 640;

  /// The lowest window whose room pane holds the bar, the header, the Figma card
  /// (428 high at most), *Suggest a track* and the gaps without scrolling.
  static const double roomyHeight = 740;

  /// The room that the floating mini player takes at the bottom while a song is
  /// loaded: the card (64) and the space under it.
  static const double dockHeight = 64 + MiniPlayerDock.bottomPadding;

  /// The width of the content when the room does not show (the spinner and the
  /// problem): the sentence is a form-wide block, so the bar stands at its edges.
  double? get messageMaxWidth =>
      contentMaxWidth == null ? null : AppLayout.formMaxWidth;

  /// The left and the right edge of the content.
  double get left => inset.left + side;
  double get right => inset.right + side;

  /// Where the queue pane starts ([_RoomLayout.panes]).
  double get queueLeft => left + startWidth + AppLayout.columnGap;

  /// The left and the right of the floating mini player: the whole width in a
  /// column (the card is in the middle), and the width of the queue with two panes
  /// (the dock keeps its own room on the sides of the card).
  double get dockLeft =>
      layout == _RoomLayout.panes ? queueLeft - MiniPlayerDock.sidePadding : 0;
  double get dockRight =>
      layout == _RoomLayout.panes ? right - MiniPlayerDock.sidePadding : 0;
}

/// The room, when it is loaded, laid out by [frame]: the Figma column of a phone,
/// the same column in the middle of a tablet, or two panes side by side.
class _Room extends StatelessWidget {
  const _Room({
    required this.frame,
    required this.data,
    required this.onVote,
    required this.onSuggest,
    required this.player,
    required this.activeSong,
    this.activeTrackId,
    required this.onPlay,
    this.onInvite,
  });

  /// Where the parts go (the layout of the window).
  final _RoomFrame frame;

  final LiveRoomData data;

  /// What the player of the app does now.
  final PlayerState player;

  /// The song of the big card (to play or pause), or `null` when the queue is
  /// empty.
  final Track? activeSong;

  /// The Deezer id or row id of the track that the card displays.
  final String? activeTrackId;

  /// A tap on the round button of the big card.
  final void Function(Track song) onPlay;

  /// A tap on *Invite*. `null`: the user cannot invite, and there is no button.
  final VoidCallback? onInvite;

  /// A tap on *Suggest a track*.
  final VoidCallback onSuggest;

  /// A tap on the vote button of the song with this id.
  final void Function(String rowId) onVote;

  @override
  Widget build(BuildContext context) {
    final top = data.top;
    final inset = MediaQuery.paddingOf(context);

    final activeQueueTrack = activeTrackId == null
        ? null
        : data.queue
              .where((t) => t.trackId == activeTrackId || t.id == activeTrackId)
              .firstOrNull;
    final activeTrack = activeQueueTrack ?? top;
    final onActive =
        activeTrack != null &&
        player.track != null &&
        (player.track!.id == activeTrack.trackId ||
            player.track!.id == activeTrack.id);
    final isUpcoming = data.statusLabel == 'UPCOMING';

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
            // The line, the times and the button follow the preview when it is the
            // active track in the player; otherwise the card waits for a tap on play.
            progress: onActive ? player.progress : 0,
            elapsed: onActive
                ? durationText(player.position.inSeconds)
                : '0:00',
            length: onActive ? durationText(player.duration.inSeconds) : '0:30',
            isPlaying: onActive && player.status == PlayStatus.playing,
            isPreparing: onActive && player.status == PlayStatus.loading,
            onPlay: isUpcoming || activeSong == null
                ? null
                : () => onPlay(activeSong!),
            onHeart: data.canVote ? () => onVote(activeTrack.id) : null,
            short: frame.lowCard,
          );
    // Figma: *Suggest a track* and a second button, 8 apart; the second one is
    // 129.67 wide.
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
    // The room: the header, the big card and the buttons, 16 and 24 apart. A low
    // window (a phone held sideways) has the buttons before the card, so *Suggest a
    // track* is in sight without a scroll.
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

    // 64 for the bar (and the notch), then a little air; 32 at the end.
    final contentTop = _barHeight + inset.top + 16;
    // On a wide window the floating mini player hides the end of the queue while a
    // song is loaded.
    final queueEnd =
        32 + inset.bottom + (player.track == null ? 0 : _RoomFrame.dockHeight);
    switch (frame.layout) {
      case _RoomLayout.phone:
        return SingleChildScrollView(
          padding: EdgeInsets.only(
            top: contentTop,
            // The mini player (64 and 4 under it, 4 above the foot) hides the end of
            // the page while a song is loaded.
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
        // The same blocks, in a column in the middle of the window. The scroll view
        // keeps the whole width (the wheel of the mouse works on the sides too).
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
        // The room on the left and the queue on the right, each in its own scroll
        // view: a long queue scrolls while the song that plays stays in sight.
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: frame.left + frame.startWidth,
              child: SingleChildScrollView(
                // The queue is the main list of the page (a tap on the status bar of
                // an iPhone scrolls it to the top).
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
