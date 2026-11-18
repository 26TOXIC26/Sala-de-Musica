import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../core/api/api_exception.dart';
import '../../core/clock/clock.dart';
import '../../data/event_room.dart';
import '../../data/events_controller.dart';
import '../../data/my_profile_controller.dart';
import '../../data/player_controller.dart';
import '../../data/playlist.dart';
import '../../data/playlists_controller.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/header_actions.dart';
import '../../shared/widgets/list_states.dart';
import '../../shared/widgets/responsive_layout.dart';
import '../playlists/new_playlist_sheet.dart';
import '../playlists/playlist_text.dart';
import 'beacon_card.dart';
import 'community_queue_card.dart';
import 'home_empty_card.dart';
import 'home_event_card.dart';
import 'home_greeting.dart';
import 'home_queue.dart';
import 'home_section_heading.dart';
import 'home_text.dart';
import 'home_view.dart';
import 'quick_actions.dart';
import 'taste_row.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  static const double minCardWidth = 350;

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  static const _noRooms = 'No live rooms right now.';

  Future<void> _newPlaylist() async {
    final created = await showNewPlaylistSheet(context);
    if (created == null || !mounted) return;
    await ref.read(playlistsProvider.notifier).created(created);
    if (mounted) context.go(AppRoutes.playlistEditorFor(created.id));
  }

  void _openEvents() => context.go(AppRoutes.events);

  void _openRoom(EventRoom room) =>
      context.push(AppRoutes.eventRoomFor(room.id));

  void _openPlaylist(Playlist playlist) =>
      context.go(AppRoutes.playlistEditorFor(playlist.id));

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(clockProvider)();
    final name = ref.watch(myProfileProvider).value?.displayName;
    final events = ref.watch(eventsProvider);
    final playlists = ref.watch(playlistsProvider);
    final queue = ref.watch(homeQueueProvider).value;
    final data = events.value;
    final view = data == null ? null : HomeView(events: data.events, now: now);
    final beacon = view?.beacon;
    final picks = tastePicks(playlists.value ?? const []);
    final syncState = events.hasError || playlists.hasError
        ? SyncState.offline
        : (events.hasValue && playlists.hasValue
              ? SyncState.synced
              : SyncState.syncing);
    final rooms = view?.curated ?? const <EventRoom>[];
    final parts = _HomeParts(
      greeting: HomeGreeting(
        day: dayLine(now),
        greeting: greetingLine(now, name),
        highlight: firstName(name),
        status: SyncChip(state: syncState),
      ),
      beacon: beacon == null
          ? null
          : BeaconCard(
              badge: 'Live now',
              title: beacon.title,
              hostName: beacon.creatorName,
              hostId: beacon.creatorId,
              onJoin: () => _openRoom(beacon),
            ),
      actions: _quickActions(),
      stretchedActions: _quickActions(stretch: true),
      wideActions: _quickActions(wide: true),
      queue: queue == null
          ? null
          : (
              heading: HomeSectionHeading(
                title: 'Community Queue In Play',
                iconAsset: 'assets/icons/queue_music_13.svg',
                trailing: HomeLink(
                  label: 'Live Room',
                  strong: true,
                  onTap: () => _openRoom(queue.room),
                ),
              ),
              card: CommunityQueueCard(
                roomName: queue.room.title,
                title: queue.top.title,
                artist: queue.top.artist,
                coverUrl: queue.top.artworkUrl,
                score: queue.top.score,
              ),
            ),
      curatedHeading: HomeSectionHeading(
        title: 'Curated Active Events',
        subtitle: 'Live social rooms in your network',
        trailing: HomeLink(
          label: 'Explore all',
          chevron: true,
          onTap: _openEvents,
        ),
      ),
      roomCards: [
        for (final room in rooms) _roomCard(room, now: now, queue: queue),
      ],
      roomsState: events.when(
        data: (_) => rooms.isEmpty
            ? HomeEmptyCard(
                iconAsset: 'assets/icons/broadcast_15.svg',
                message: _noRooms,
                hint: 'Start one and let your friends vote.',
                actionLabel: 'Create a room',
                onAction: () => context.push(AppRoutes.createRoom),
              )
            : null,
        loading: () => const ListSpinner('Loading the rooms'),
        error: (error, stackTrace) => _problem(
          error,
          onRetry: () => ref.read(eventsProvider.notifier).reload(),
        ),
      ),
      tasteHeading: HomeSectionHeading(
        title: 'Based on Your Taste',
        subtitle: 'Community crates woven for your rotation',
        trailing: SvgPicture.asset(
          'assets/icons/sparkles_22.svg',
          height: 22,
          colorFilter: const ColorFilter.mode(
            AppColors.textSoft,
            BlendMode.srcIn,
          ),
        ),
      ),
      picksState: playlists.when(
        data: (_) => picks.isEmpty
            ? HomeEmptyCard(
                iconAsset: 'assets/icons/list_plus_14.svg',
                message: 'No public playlists yet.',
                hint: 'Make one and it shows up here.',
                actionLabel: 'New playlist',
                onAction: _newPlaylist,
              )
            : null,
        loading: () => const ListSpinner('Loading the playlists'),
        error: (error, stackTrace) => _problem(
          error,
          onRetry: () => ref.read(playlistsProvider.notifier).reload(),
        ),
      ),
      picks: [for (final playlist in picks) _pick(playlist)],
    );
    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final phone =
              !constraints.hasBoundedWidth ||
              WindowSize.forWidth(constraints.maxWidth).isCompact;
          if (phone) return _PhoneHome(parts: parts);
          return _WideHome(
            parts: parts,
            width: constraints.maxWidth,
            short: AppLayout.isShort(constraints.maxHeight),
          );
        },
      ),
    );
  }

  QuickActions _quickActions({bool stretch = false, bool wide = false}) =>
      QuickActions(
        onJoinEvent: _openEvents,
        onCreateRoom: () => context.push(AppRoutes.createRoom),
        onNewPlaylist: _newPlaylist,
        stretch: stretch,
        wide: wide,
      );

  Widget _problem(Object error, {required VoidCallback onRetry}) => AppBanner(
    kind: AppBannerKind.error,
    message: ApiException.from(error).message,
    linkLabel: 'Try again',
    onLinkPressed: onRetry,
  );

  HomeEventCard _roomCard(
    EventRoom room, {
    required DateTime now,
    required HomeQueue? queue,
  }) {
    return HomeEventCard(
      key: ValueKey(room.id),
      title: room.title,
      subtitle: room.description.isEmpty ? null : room.description,
      isLive: room.isLive(now),
      timeText: badgeTimeText(room, now),
      isPublic: !room.isInviteOnly,
      nowPlaying: queue != null && queue.room.id == room.id
          ? '${queue.top.title} · ${queue.top.artist}'
          : null,
      hostName: room.creatorName,
      hostId: room.creatorId,
      hostAvatar: avatarImage(room.creatorAvatarUrl),
      hostPremium: room.creatorPremium,
      onTuneIn: () => _openRoom(room),
    );
  }

  TastePick _pick(Playlist playlist) {
    final song = firstPlayable(playlist);
    return TastePick(
      title: playlist.title,
      subtitle: tasteLine(playlist),
      tracksCount: playlist.tracksCount,
      cover: playlistCover(playlist),
      onTap: () => _openPlaylist(playlist),
      onPlay: song == null
          ? null
          : () => ref.read(playerControllerProvider.notifier).toggle(song),
    );
  }
}

class _HomeParts {
  const _HomeParts({
    required this.greeting,
    required this.beacon,
    required this.actions,
    required this.stretchedActions,
    required this.wideActions,
    required this.queue,
    required this.curatedHeading,
    required this.roomCards,
    required this.roomsState,
    required this.tasteHeading,
    required this.picksState,
    required this.picks,
  });

  final Widget greeting;

  final Widget? beacon;

  final Widget actions;

  final Widget stretchedActions;

  final Widget wideActions;

  final ({Widget heading, Widget card})? queue;

  final Widget curatedHeading;

  final List<Widget> roomCards;

  final Widget? roomsState;

  final Widget tasteHeading;

  final Widget? picksState;

  final List<TastePick> picks;
}

class _PhoneHome extends StatelessWidget {
  const _PhoneHome({required this.parts});

  final _HomeParts parts;

  @override
  Widget build(BuildContext context) {
    final queue = parts.queue;
    return Column(
      children: [
        const AppHeader(title: 'Home', trailing: HeaderActions()),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              top: 16,
              bottom: 24 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      parts.greeting,
                      if (parts.beacon case final beacon?) ...[
                        const SizedBox(height: 12),
                        beacon,
                      ],
                      const SizedBox(height: 12),
                      parts.actions,
                      if (queue != null) ...[
                        const SizedBox(height: 20),
                        queue.heading,
                        const SizedBox(height: 4),
                        queue.card,
                      ],
                      const SizedBox(height: 24),
                      parts.curatedHeading,
                      const SizedBox(height: 8),
                      if (parts.roomsState case final state?)
                        state
                      else
                        for (var i = 0; i < parts.roomCards.length; i++) ...[
                          if (i > 0) const SizedBox(height: 8),
                          parts.roomCards[i],
                        ],
                      const SizedBox(height: 24),
                      parts.tasteHeading,
                      const SizedBox(height: 8),
                      ?parts.picksState,
                    ],
                  ),
                ),
                if (parts.picks.isNotEmpty) TasteRow(picks: parts.picks),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _WideHome extends StatelessWidget {
  const _WideHome({
    required this.parts,
    required this.width,
    required this.short,
  });

  final _HomeParts parts;

  final double width;

  final bool short;

  @override
  Widget build(BuildContext context) {
    final side = AppLayout.sideInset(width, maxWidth: AppLayout.wideMaxWidth);
    final content = width - 2 * side;
    final minCardWidth =
        HomePage.minCardWidth *
        math.max(1.0, MediaQuery.textScalerOf(context).scale(1));
    final twoColumns =
        ResponsiveGrid.columnsFor(
          content,
          minItemWidth: minCardWidth,
          maxColumns: 2,
        ) ==
        2;
    const header = AppHeader(
      title: 'Home',
      trailing: HeaderActions(),
      contentMaxWidth: AppLayout.wideMaxWidth,
    );
    final page = Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: side),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              parts.greeting,
              const SizedBox(height: 12),
              _top(twoColumns: twoColumns, content: content),
              const SizedBox(height: 24),
              parts.curatedHeading,
              const SizedBox(height: 8),
              parts.roomsState ??
                  ResponsiveGrid(
                    minItemWidth: minCardWidth,
                    maxColumns: HomeView.curatedLimit,
                    runSpacing: 8,
                    equalHeight: true,
                    children: parts.roomCards,
                  ),
              const SizedBox(height: 24),
              parts.tasteHeading,
              const SizedBox(height: 8),
              ?parts.picksState,
            ],
          ),
        ),
        if (parts.picks.isNotEmpty)
          TasteRow(
            picks: parts.picks,
            cardWidth: TasteRow.cardWidthToFill(content, maxCards: tasteLimit),
            padding: EdgeInsets.symmetric(horizontal: side),
          ),
      ],
    );
    final bottom = 24 + MediaQuery.paddingOf(context).bottom;
    if (short) {
      return SingleChildScrollView(
        padding: EdgeInsets.only(bottom: bottom),
        child: Column(children: [header, const SizedBox(height: 16), page]),
      );
    }
    return Column(
      children: [
        header,
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(top: 16, bottom: bottom),
            child: page,
          ),
        ),
      ],
    );
  }

  Widget _top({required bool twoColumns, required double content}) {
    final beacon = parts.beacon;
    final queue = parts.queue;
    if (!twoColumns) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (beacon != null) ...[beacon, const SizedBox(height: 12)],
          parts.actions,
          if (queue != null) ...[
            const SizedBox(height: 20),
            queue.heading,
            const SizedBox(height: 4),
            queue.card,
          ],
        ],
      );
    }
    if (queue == null) {
      if (beacon == null) {
        return content >= QuickActions.wideMinWidth
            ? parts.wideActions
            : parts.actions;
      }
      return _SideBySide(start: beacon, end: parts.stretchedActions);
    }
    return _SideBySide(
      start: beacon == null
          ? parts.stretchedActions
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                beacon,
                const SizedBox(height: 12),
                Expanded(child: parts.stretchedActions),
              ],
            ),
      end: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          queue.heading,
          const SizedBox(height: 4),
          Expanded(child: queue.card),
        ],
      ),
    );
  }
}

class _SideBySide extends StatelessWidget {
  const _SideBySide({required this.start, required this.end});

  final Widget start;
  final Widget end;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: start),
          const SizedBox(width: AppLayout.columnGap),
          Expanded(child: end),
        ],
      ),
    );
  }
}
