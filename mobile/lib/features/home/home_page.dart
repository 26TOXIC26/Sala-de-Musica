import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../core/clock/clock.dart';
import '../../data/event_room.dart';
import '../../data/events_controller.dart';
import '../../data/my_profile_controller.dart';
import '../../data/player_controller.dart';
import '../../data/playlist.dart';
import '../../data/playlists_controller.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_header.dart';
import '../playlists/new_playlist_sheet.dart';
import '../playlists/playlist_text.dart';
import '../profile/my_avatar.dart';
import 'beacon_card.dart';
import 'community_queue_card.dart';
import 'home_event_card.dart';
import 'home_greeting.dart';
import 'home_queue.dart';
import 'home_section_heading.dart';
import 'home_text.dart';
import 'home_view.dart';
import 'quick_actions.dart';
import 'taste_row.dart';

/// The Home tab (`/home`): the header, then the Figma frame "Music Room — Home & Discovery"
/// (`1:779`), with the real rooms and playlists.
///
/// - **The greeting** (*Good evening, Maya*) follows the hour of the phone and the first
///   name of the user; the small line above it says the day. **The chip** says *Synced* when
///   the rooms and the playlists came, *Syncing* while they come, and *Offline* when one of
///   them could not be read.
/// - **The card *Live Beacon*** is the room that went live last ([HomeView.beacon]); its
///   badge says *Live now* (the Home page does not ask for the position, so it does not say
///   how far the room is) and *Join* opens the room. No live room: no card.
/// - **The three buttons:** *Join Event* opens the Events tab, *Create Room* opens the page
///   *Create Room*, and *New Playlist* opens the sheet *New playlist*; a playlist that is
///   made goes in the Library and its editor opens.
/// - ***Community Queue In Play*** shows the song that leads the queue of the busiest live
///   room ([homeQueueProvider]); *Live Room* opens that room. No such room or song: the part
///   is not there.
/// - ***Curated Active Events*** shows 2 rooms that are not over, the live ones first
///   ([HomeView.curated]); *Tune In* opens a room and *Explore all* the Events tab. The room
///   of the queue card says the song that leads its queue. While the rooms come: a spinner;
///   a problem: a red banner with *Try again*; no room: a short sentence.
/// - ***Based on Your Taste*** shows the public playlists, the newest first ([tastePicks]): a
///   tap opens the editor of the playlist, the round button plays the preview of its first
///   song (it is not there when no song has a preview). The same three states as the rooms.
///
/// From the top (Figma): 16 under the header the greeting (48 high), 12 under it the card
/// (91), 12 under it the buttons (81); 20 under them *Community Queue In Play* and 4 under its
/// heading its card; 24 under it *Curated Active Events* and 8 under its heading the cards, 8
/// apart; 24 under them *Based on Your Taste* and 8 under it the row that scrolls sideways. 20
/// at the sides, except the row, which goes to the edges of the screen.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  Future<void> _newPlaylist() async {
    final created = await showNewPlaylistSheet(context);
    if (created == null || !mounted) return;
    await ref.read(playlistsProvider.notifier).created(created);
    if (mounted) context.go(AppRoutes.playlistEditorFor(created.id));
  }

  void _openEvents() => context.go(AppRoutes.events);

  /// A room opens over the tab (its arrow comes back to Home), like from the Events tab.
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
    return SafeArea(
      // The bottom bar (see `MainShell`) is under the page: the page scrolls behind it,
      // and keeps its own space at the end.
      bottom: false,
      child: Column(
        children: [
          const AppHeader(title: 'Home', trailing: MyAvatar()),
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
                      // The sentences, the banners and the spinners are as wide as the
                      // cards.
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        HomeGreeting(
                          day: dayLine(now),
                          greeting: greetingLine(now, name),
                          status: SyncChip(state: syncState),
                        ),
                        if (beacon != null) ...[
                          const SizedBox(height: 12),
                          BeaconCard(
                            badge: 'Live now',
                            title: beacon.title,
                            subtitle: 'Hosted by ${beacon.creatorName}',
                            onJoin: () => _openRoom(beacon),
                          ),
                        ],
                        const SizedBox(height: 12),
                        QuickActions(
                          onJoinEvent: _openEvents,
                          onCreateRoom: () =>
                              context.push(AppRoutes.createRoom),
                          onNewPlaylist: _newPlaylist,
                        ),
                        if (queue != null) ...[
                          const SizedBox(height: 20),
                          HomeSectionHeading(
                            title: 'Community Queue In Play',
                            iconAsset: 'assets/icons/queue_music_13.svg',
                            trailing: HomeLink(
                              label: 'Live Room',
                              strong: true,
                              onTap: () => _openRoom(queue.room),
                            ),
                          ),
                          const SizedBox(height: 4),
                          CommunityQueueCard(
                            roomName: queue.room.title,
                            title: queue.top.title,
                            artist: queue.top.artist,
                            coverUrl: queue.top.artworkUrl,
                            score: queue.top.score,
                          ),
                        ],
                        const SizedBox(height: 24),
                        HomeSectionHeading(
                          title: 'Curated Active Events',
                          subtitle: 'Live social rooms in your network',
                          trailing: HomeLink(
                            label: 'Explore all',
                            chevron: true,
                            onTap: _openEvents,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...events.when(
                          data: (_) =>
                              _rooms(view!.curated, now: now, queue: queue),
                          loading: () => [const _Waiting('Loading the rooms')],
                          error: (error, stackTrace) => [
                            AppBanner(
                              kind: AppBannerKind.error,
                              message: ApiException.from(error).message,
                              linkLabel: 'Try again',
                              onLinkPressed: () =>
                                  ref.read(eventsProvider.notifier).reload(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        HomeSectionHeading(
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
                        const SizedBox(height: 8),
                        ...playlists.when(
                          data: (_) => picks.isEmpty
                              ? [const _Nothing('No public playlists yet.')]
                              : const <Widget>[],
                          loading: () => [
                            const _Waiting('Loading the playlists'),
                          ],
                          error: (error, stackTrace) => [
                            AppBanner(
                              kind: AppBannerKind.error,
                              message: ApiException.from(error).message,
                              linkLabel: 'Try again',
                              onLinkPressed: () =>
                                  ref.read(playlistsProvider.notifier).reload(),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (picks.isNotEmpty)
                    TasteRow(
                      picks: [for (final playlist in picks) _pick(playlist)],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The event cards, 8 apart, or a short sentence when there is none.
  List<Widget> _rooms(
    List<EventRoom> rooms, {
    required DateTime now,
    required HomeQueue? queue,
  }) {
    if (rooms.isEmpty) {
      return [const _Nothing('No rooms are live or coming up right now.')];
    }
    return [
      for (var i = 0; i < rooms.length; i++) ...[
        if (i > 0) const SizedBox(height: 8),
        HomeEventCard(
          key: ValueKey(rooms[i].id),
          title: rooms[i].title,
          subtitle: rooms[i].description.isEmpty ? null : rooms[i].description,
          isLive: rooms[i].isLive(now),
          timeText: badgeTimeText(rooms[i], now),
          isPublic: rooms[i].isPublic,
          nowPlaying: queue != null && queue.room.id == rooms[i].id
              ? '${queue.top.title} · ${queue.top.artist}'
              : null,
          hostName: rooms[i].creatorName,
          onTuneIn: () => _openRoom(rooms[i]),
        ),
      ],
    ];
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

/// A cyan spinner while a list comes.
class _Waiting extends StatelessWidget {
  const _Waiting(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: CircularProgressIndicator(
          color: AppColors.accentCyan,
          semanticsLabel: label,
        ),
      ),
    );
  }
}

/// A short sentence on the chip color when a list is empty.
class _Nothing extends StatelessWidget {
  const _Nothing(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppText.body14.copyWith(color: AppColors.textSoft),
        ),
      ),
    );
  }
}
