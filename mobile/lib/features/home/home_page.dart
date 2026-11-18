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
///
/// **A wider page** (bonus VI.1: a tablet, a computer; inside the tabs the page is the window
/// minus their side bar) keeps the same parts and gaps, in a column at most
/// [AppLayout.wideMaxWidth] wide in the middle of the page; the header lines up with it. When
/// two cards of at least [minCardWidth] fit side by side (wider with a bigger text), the card
/// of the live room and the three buttons sit on the left of *Community Queue In Play* (the
/// two sides as high as each other) and the curated rooms go in two columns. The playlists
/// become a shelf: bigger cards that fill the width of the column
/// ([TasteRow.cardWidthToFill]), the first one under the headings. On a window that is not
/// high (a phone held sideways) the header goes up with the page, so the cards get the whole
/// height; the columns stay as on a high window (two columns there show more without
/// scrolling).
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  /// The width of a card in Figma (350: a phone of 390 with 20 on each side). A wide page
  /// puts two cards side by side only when each one gets at least this width, so a card is
  /// never narrower than on a phone.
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
      // The bottom bar (see `MainShell`) is under the page: the page scrolls behind it,
      // and keeps its own space at the end.
      bottom: false,
      // The layout follows the width of the page, not of the window (the tabs take a part
      // of a wide window).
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

  /// The three buttons; with [stretch] as high as the space that they get, with [wide] lying
  /// down (for a page that gives them the whole width).
  QuickActions _quickActions({bool stretch = false, bool wide = false}) =>
      QuickActions(
        onJoinEvent: _openEvents,
        onCreateRoom: () => context.push(AppRoutes.createRoom),
        onNewPlaylist: _newPlaylist,
        stretch: stretch,
        wide: wide,
      );

  /// The red banner of a list that could not be read, with *Try again*.
  Widget _problem(Object error, {required VoidCallback onRetry}) => AppBanner(
    kind: AppBannerKind.error,
    message: ApiException.from(error).message,
    linkLabel: 'Try again',
    onLinkPressed: onRetry,
  );

  /// The card of a curated room; the room of the queue card says the song that leads its
  /// queue.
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

/// The parts of the Home page, made once for each build: the phone layout ([_PhoneHome]) and
/// the wide layout ([_WideHome]) only place them.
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

  /// The card of the live room, or `null`: no live room.
  final Widget? beacon;

  /// The three buttons, as high as their content.
  final Widget actions;

  /// The three buttons, as high as the space that they get ([QuickActions.stretch]).
  final Widget stretchedActions;

  /// The three buttons lying down ([QuickActions.wide]), for the whole width of a wide page.
  final Widget wideActions;

  /// *Community Queue In Play*: its heading and its card, or `null`: no song in play.
  final ({Widget heading, Widget card})? queue;

  final Widget curatedHeading;

  /// The cards of the curated rooms (shown when [roomsState] is `null`).
  final List<Widget> roomCards;

  /// What *Curated Active Events* shows instead of cards: a spinner, a red banner or a short
  /// sentence; `null` when there are cards.
  final Widget? roomsState;

  final Widget tasteHeading;

  /// What *Based on Your Taste* shows above the row: a spinner, a red banner or a short
  /// sentence; `null`: nothing.
  final Widget? picksState;

  /// The cards of the row (none: no row).
  final List<TastePick> picks;
}

/// The Home page of a phone: the Figma frame, one column (see [HomePage]).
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
                    // The sentences, the banners and the spinners are as wide as the
                    // cards.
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
                        // The event cards, 8 apart.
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

/// The Home page of a tablet or a computer (see [HomePage]): the same parts in a column at
/// most [AppLayout.wideMaxWidth] wide, in the middle of the page.
class _WideHome extends StatelessWidget {
  const _WideHome({
    required this.parts,
    required this.width,
    required this.short,
  });

  final _HomeParts parts;

  /// The width of the page (inside the tabs: the window minus their side bar).
  final double width;

  /// `true` on a window that is not high (a phone held sideways).
  final bool short;

  @override
  Widget build(BuildContext context) {
    final side = AppLayout.sideInset(width, maxWidth: AppLayout.wideMaxWidth);
    final content = width - 2 * side;
    // A bigger text (asked for in the settings of the device) needs wider cards: the
    // narrowest card grows with it, so a big text goes back to one column instead of cutting
    // every name short. A smaller text keeps the cards of Figma.
    final minCardWidth =
        HomePage.minCardWidth *
        math.max(1.0, MediaQuery.textScalerOf(context).scale(1));
    // Two cards side by side, as in the grid of the rooms.
    final twoColumns =
        ResponsiveGrid.columnsFor(
          content,
          minItemWidth: minCardWidth,
          maxColumns: 2,
        ) ==
        2;
    // The names and the buttons of the header line up with the column.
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
                    // The two cards of a row end at the same line, also when only one of
                    // them has the song that plays.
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
        // The shelf scrolls over the whole width of the page (its cards beyond the column
        // come in from the edge), and its first card is under the headings.
        if (parts.picks.isNotEmpty)
          TasteRow(
            picks: parts.picks,
            cardWidth: TasteRow.cardWidthToFill(content, maxCards: tasteLimit),
            padding: EdgeInsets.symmetric(horizontal: side),
          ),
      ],
    );
    final bottom = 24 + MediaQuery.paddingOf(context).bottom;
    // A window that is not high (a phone held sideways): the header goes up with the page,
    // so the cards get the whole height.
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

  /// The card of the live room, the three buttons and *Community Queue In Play*: one under
  /// the other as on a phone, or in two columns when two cards fit side by side. The two
  /// columns are as high as each other: the buttons or the queue card take the free room.
  /// The buttons alone take the whole width of the column: three tiles that lie down when the
  /// column has [QuickActions.wideMinWidth] ([content] is its width), three small tiles
  /// otherwise.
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
      // The buttons alone take the whole width: the three tiles lie down when they have
      // the room for it.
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

/// Two parts of a wide Home page side by side: they share the width, 24 apart, and are as
/// high as each other (the higher one decides), so their edges line up.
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
