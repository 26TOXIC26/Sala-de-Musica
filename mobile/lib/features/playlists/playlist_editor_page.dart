import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../core/clock/clock.dart';
import '../../core/format/duration_text.dart';
import '../../core/format/time_ago.dart';
import '../../data/my_profile_controller.dart';
import '../../data/player_controller.dart';
import '../../data/playlist.dart';
import '../../core/realtime/socket_link.dart';
import '../../data/playlist_detail_controller.dart';
import '../../data/playlist_link.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_header.dart';
import '../profile/my_avatar.dart';
import '../search/track_search_host.dart';
import '../search/track_search_sheet.dart';
import 'editor_command_bar.dart';
import 'editor_conflict_card.dart';
import 'editor_header_card.dart';
import 'editor_queue_heading.dart';
import 'editor_sync_banner.dart';
import 'editor_text.dart';
import 'editor_track_row.dart';
import 'playlist_settings_sheet.dart';
import 'playlist_text.dart';
import 'remove_track_sheet.dart';

class PlaylistEditorPage extends ConsumerWidget {
  const PlaylistEditorPage({super.key, required this.playlistId});

  final String playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(playlistDetailProvider(playlistId));
    final link = ref.watch(playlistLinkProvider(playlistId));
    final now = ref.watch(clockProvider)();
    final myId = ref.watch(myProfileProvider).value?.id;
    final player = ref.watch(playerControllerProvider);
    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = _EditorLayout.of(
            constraints.maxWidth,
            windowHeight: MediaQuery.sizeOf(context).height,
          );
          final side = layout.side;
          return Column(
            children: [
              AppHeader(
                title: 'Playlists',
                trailing: const MyAvatar(),
                contentMaxWidth: layout.headerMaxWidth,
              ),
              Expanded(
                child: detail.when(
                  data: (data) {
                    final parts = _parts(
                      context,
                      ref,
                      data,
                      link,
                      now: now,
                      myId: myId,
                      player: player,
                    );
                    return layout.twoPanes
                        ? _twoPanes(context, parts, layout)
                        : _scrollView(context, _column(parts, side));
                  },
                  loading: () => _scrollView(context, [
                    _padded(
                      side,
                      const Padding(
                        padding: EdgeInsets.only(top: 48),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.accentCyan,
                            semanticsLabel: 'Loading playlist',
                          ),
                        ),
                      ),
                    ),
                  ]),
                  error: (error, stackTrace) => _scrollView(context, [
                    _padded(
                      side,
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: AppBanner(
                          kind: AppBannerKind.error,
                          message: ApiException.from(error).message,
                          linkLabel: 'Try again',
                          onLinkPressed: ref
                              .read(playlistDetailProvider(playlistId).notifier)
                              .reload,
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _scrollView(BuildContext context, List<Widget> slivers) {
    return CustomScrollView(
      slivers: [
        ...slivers,
        SliverToBoxAdapter(
          child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom),
        ),
      ],
    );
  }

  Widget _padded(double side, Widget child) {
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: side),
      sliver: SliverToBoxAdapter(child: child),
    );
  }

  List<Widget> _column(_EditorParts parts, double side) {
    final songs = parts.songs;
    return [
      _padded(
        side,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            parts.headerCard,
            const SizedBox(height: 8),
            parts.syncBanner,
            const SizedBox(height: 16),
            parts.queueHeading,
            const SizedBox(height: 4),
            if (songs == null) const _NoSongs(),
          ],
        ),
      ),
      if (songs != null)
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: side),
          sliver: songs,
        ),
      if (parts.problem != null) _padded(side, parts.problem!),
      if (parts.conflict != null) _padded(side, parts.conflict!),
      _padded(
        side,
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: parts.commandBar,
        ),
      ),
    ];
  }

  Widget _twoPanes(
    BuildContext context,
    _EditorParts parts,
    _EditorLayout layout,
  ) {
    final side = layout.side;
    final songs = parts.songs;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: side + layout.paneWidth,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              side,
              16,
              0,
              24 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                parts.headerCard,
                const SizedBox(height: 8),
                parts.syncBanner,
                const SizedBox(height: 16),
                parts.commandBar,
                ?parts.problem,
                ?parts.conflict,
              ],
            ),
          ),
        ),
        Expanded(
          child: _scrollView(context, [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(AppLayout.columnGap, 16, side, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    parts.queueHeading,
                    const SizedBox(height: 4),
                    if (songs == null)
                      const _NoSongs(
                        message:
                            'Add the first song with the button Add Track.',
                      ),
                  ],
                ),
              ),
            ),
            if (songs != null)
              SliverPadding(
                padding: EdgeInsets.only(
                  left: AppLayout.columnGap,
                  right: side,
                ),
                sliver: songs,
              ),
          ]),
        ),
      ],
    );
  }

  _EditorParts _parts(
    BuildContext context,
    WidgetRef ref,
    PlaylistDetail data,
    RoomLinkStatus link, {
    required DateTime now,
    required String? myId,
    required PlayerState player,
  }) {
    final playlist = data.playlist;
    final members = data.members;
    final canChange = playlist.canEdit || !playlist.requiresLicense;
    final tracks = playlist.tracks;
    final controller = ref.read(playlistDetailProvider(playlistId).notifier);
    final playerController = ref.read(playerControllerProvider.notifier);
    final playlistTracks = [for (final t in tracks) t.toTrack()];
    final isPlaylistActive =
        playlistTracks.isNotEmpty &&
        playlistTracks.any((t) => t.id == player.track?.id);
    final isPlaylistPlaying =
        isPlaylistActive && player.status == PlayStatus.playing;

    Widget row(int i) {
      final track = tracks[i];
      final song = playlistTracks[i];
      final isCurrentSong = player.track?.id == song.id;
      final isPlayingSong =
          isCurrentSong && player.status == PlayStatus.playing;
      final added = addedByParts(track, now: now, myId: myId);
      return Padding(
        key: ValueKey(track.id),
        padding: EdgeInsets.only(bottom: i < tracks.length - 1 ? 4 : 0),
        child: EditorTrackRow(
          title: track.title,
          artist: track.artist,
          lengthText: trackLengthText(track),
          addedText: track.isPending
              ? 'Waiting to sync'
              : addedByText(track, now: now, myId: myId),
          addedName: track.isPending ? null : added?.name,
          addedAfter: added?.after ?? '',
          addedById: track.addedById == myId ? null : track.addedById,
          isRecent: !track.isPending && isRecentlyAdded(track, now),
          cover: _cover(track),
          showMore: canChange,
          onMore: () => _removeTrack(context, ref, track),
          showGrip: canChange,
          dragIndex: canChange ? i : null,
          onTap: () {
            playerController.playTrack(
              song,
              queue: playlistTracks,
              index: i,
              playlistId: playlistId,
            );
          },
          isPlaying: isPlayingSong,
          isCurrent: isCurrentSong,
        ),
      );
    }

    return _EditorParts(
      headerCard: EditorHeaderCard(
        title: playlist.title,
        isPublic: playlist.isPublic,
        curatorName: playlist.creatorName,
        curatorId: playlist.creatorId,
        tracksText: tracksCountText(playlist.tracksCount),
        durationText: playlist.totalSeconds > 0
            ? longDurationText(playlist.totalSeconds)
            : null,
        cover: playlistCover(playlist),
        initials: [for (final member in members.take(4)) member.initial],
        pictures: [
          for (final member in members.take(4)) avatarImage(member.avatarUrl),
        ],
        premiums: [for (final member in members.take(4)) member.premium],
        moreCount: members.length > 4 ? members.length - 4 : 0,
        membersText: membersButtonText(members.length),
        onMembers: () => _openMembers(context, playlist),
        showSettings: playlist.isMine,
        onSettings: () => showPlaylistSettingsSheet(
          context,
          playlist: playlist,
          onSave: controller.saveSettings,
        ),
        onPlay: tracks.isEmpty
            ? null
            : () {
                if (isPlaylistActive) {
                  if (player.status == PlayStatus.playing) {
                    playerController.pause();
                  } else {
                    playerController.resume();
                  }
                } else {
                  playerController.playQueue(
                    playlistTracks,
                    startIndex: 0,
                    playlistId: playlistId,
                  );
                }
              },
        isPlaying: isPlaylistPlaying,
      ),
      syncBanner: EditorSyncBanner(status: link),
      queueHeading: EditorQueueHeading(
        hint: canChange ? 'Press & drag handles to reorder' : '',
      ),
      songs: tracks.isEmpty
          ? null
          : canChange
          ? SliverReorderableList(
              itemCount: tracks.length,
              itemBuilder: (context, i) => row(i),
              onReorderStart: controller.dragStarted,
              onReorderEnd: controller.dragEnded,
              onReorderItem: controller.move,
              proxyDecorator: _liftedRow,
            )
          : SliverList.builder(
              itemCount: tracks.length,
              itemBuilder: (context, i) => row(i),
            ),
      problem: data.problem == null
          ? null
          : _Revealed(
              key: ValueKey('problem ${data.problem}'),
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: AppBanner(
                  kind: AppBannerKind.error,
                  message: data.problem!,
                  linkLabel: 'Dismiss',
                  onLinkPressed: controller.dismissProblem,
                ),
              ),
            ),
      conflict: data.conflictAt == null
          ? null
          : _Revealed(
              key: ValueKey('conflict ${data.conflictAt}'),
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: EditorConflictCard(
                  timeText: timeAgo(data.conflictAt, now: now),
                  onAcknowledge: controller.acknowledgeConflict,
                ),
              ),
            ),
      commandBar: EditorCommandBar(
        onCollaborators: () => _openMembers(context, playlist),
        showAddTrack: canChange,
        onAddTrack: () => _addTrack(context, ref, playlist),
      ),
    );
  }

  Widget _liftedRow(Widget child, int index, Animation<double> animation) {
    return Material(
      type: MaterialType.transparency,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: AppShadows.floating,
        ),
        child: child,
      ),
    );
  }

  void _openMembers(BuildContext context, Playlist playlist) {
    context.push(AppRoutes.playlistMembersFor(playlist.id));
  }

  Future<void> _addTrack(
    BuildContext context,
    WidgetRef ref,
    Playlist playlist,
  ) {
    final controller = ref.read(playlistDetailProvider(playlistId).notifier);
    return showTrackSearchSheet(
      context,
      targetName: playlist.title,
      addedIds: {for (final track in playlist.tracks) track.trackId},
      onAdd: (track) async {
        await controller.addTrack(track);
        return AddOutcome.added;
      },
    );
  }

  Future<void> _removeTrack(
    BuildContext context,
    WidgetRef ref,
    PlaylistTrack track,
  ) {
    final controller = ref.read(playlistDetailProvider(playlistId).notifier);
    return showRemoveTrackSheet(
      context,
      title: track.title,
      artist: track.artist,
      onRemove: () => controller.removeTrack(track.id),
    );
  }

  ImageProvider? _cover(PlaylistTrack track) {
    final url = track.artworkUrl;
    return url == null ? null : NetworkImage(url);
  }
}

class _EditorParts {
  const _EditorParts({
    required this.headerCard,
    required this.syncBanner,
    required this.queueHeading,
    required this.songs,
    required this.problem,
    required this.conflict,
    required this.commandBar,
  });

  final Widget headerCard;
  final Widget syncBanner;
  final Widget queueHeading;

  final Widget? songs;

  final Widget? problem;

  final Widget? conflict;

  final Widget commandBar;
}

class _EditorLayout {
  const _EditorLayout._({
    required this.side,
    this.headerMaxWidth,
    this.twoPanes = false,
    this.paneWidth = 0,
  });

  factory _EditorLayout.of(double width, {required double windowHeight}) {
    final size = WindowSize.forWidth(width);
    if (size.isCompact) {
      return _EditorLayout._(side: AppLayout.pagePadding(size));
    }
    if (!size.atLeast(WindowSize.expanded) || AppLayout.isShort(windowHeight)) {
      return _EditorLayout._(
        side: AppLayout.sideInset(width, maxWidth: columnMaxWidth),
        headerMaxWidth: columnMaxWidth,
      );
    }
    final side = AppLayout.sideInset(width, maxWidth: AppLayout.wideMaxWidth);
    return _EditorLayout._(
      side: side,
      headerMaxWidth: AppLayout.wideMaxWidth,
      twoPanes: true,
      paneWidth: _detailsWidth(width - 2 * side),
    );
  }

  static const double columnMaxWidth = 640;

  static const List<double> detailsWidths = [480, 400, 360];

  static const double minSongsWidth = 416;

  static double _detailsWidth(double content) {
    for (final width in detailsWidths) {
      if (content - width - AppLayout.columnGap >= minSongsWidth) return width;
    }
    return detailsWidths.last;
  }

  final double side;

  final double? headerMaxWidth;

  final bool twoPanes;

  final double paneWidth;
}

class _Revealed extends StatefulWidget {
  const _Revealed({super.key, required this.child});

  final Widget child;

  @override
  State<_Revealed> createState() => _RevealedState();
}

class _RevealedState extends State<_Revealed> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _NoSongs extends StatelessWidget {
  const _NoSongs({this.message = 'Add the first song with the button below.'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.subtle,
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'No songs yet',
              textAlign: TextAlign.center,
              style: AppText.body14SemiBold.copyWith(
                height: 20 / 14,
                letterSpacing: 0.14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppText.body12.copyWith(
                color: AppColors.textSoft,
                letterSpacing: 0.12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
