import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/clock/clock.dart';
import '../../data/my_profile_controller.dart';
import '../../data/playlists_controller.dart';
import '../../shared/widgets/app_header.dart';
import '../playlists/new_playlist_sheet.dart';
import '../profile/my_avatar.dart';
import 'beacon_card.dart';
import 'community_queue_card.dart';
import 'home_event_card.dart';
import 'home_greeting.dart';
import 'home_section_heading.dart';
import 'home_text.dart';
import 'quick_actions.dart';
import 'taste_row.dart';

/// The Home tab (`/home`): the header, then the Figma frame "Music Room — Home & Discovery"
/// (`1:779`).
///
/// - **The greeting** (*Good evening, Maya*) follows the hour of the phone and the first
///   name of the user; the small line above it says the day (Figma writes a place, which the
///   backend does not have). The chip *Synced* is on the right.
/// - **The card of a live room** (the *Live Beacon*), **the card of the community queue**,
///   **the two event cards** and **the playlists of *Based on Your Taste*** show sample words
///   for now: mini phase 6.3 gives them the real rooms, songs and playlists. *Join*, *Live
///   Room*, *Explore all* and *Tune In* open the Events tab.
/// - **The three buttons:** *Join Event* opens the Events tab, *Create Room* opens the page
///   *Create Room*, and *New Playlist* opens the sheet *New playlist*; a playlist that is
///   made goes in the Library and its editor opens.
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

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(clockProvider)();
    final name = ref.watch(myProfileProvider).value?.displayName;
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
                      children: [
                        HomeGreeting(
                          day: dayLine(now),
                          greeting: greetingLine(now, name),
                          status: const SyncChip(),
                        ),
                        const SizedBox(height: 12),
                        // Sample words until mini phase 6.3 (the live rooms).
                        BeaconCard(
                          badge: '120 m away',
                          title: 'Sunday Rooftop Session',
                          subtitle: 'Playing: Tom Misch',
                          onJoin: _openEvents,
                        ),
                        const SizedBox(height: 12),
                        QuickActions(
                          onJoinEvent: _openEvents,
                          onCreateRoom: () =>
                              context.push(AppRoutes.createRoom),
                          onNewPlaylist: _newPlaylist,
                        ),
                        const SizedBox(height: 20),
                        HomeSectionHeading(
                          title: 'Community Queue In Play',
                          iconAsset: 'assets/icons/queue_music_13.svg',
                          trailing: HomeLink(
                            label: 'Live Room',
                            strong: true,
                            onTap: _openEvents,
                          ),
                        ),
                        const SizedBox(height: 4),
                        // Sample words until mini phase 6.3 (the queue of the busiest room).
                        const CommunityQueueCard(
                          roomName: 'Midnight Grooves',
                          title: 'Borderline',
                          artist: 'Tame Impala · The Slow Rush',
                          score: 28,
                        ),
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
                        // Sample words until mini phase 6.3 (the rooms of the backend).
                        HomeEventCard(
                          title: 'Lo-Fi Loft Sanctuary',
                          subtitle: 'Brooklyn Soundspace',
                          isLive: true,
                          timeText: 'Live',
                          isPublic: true,
                          nowPlaying: 'Melancholy Hill · Gorillaz',
                          hostName: 'Julian K.',
                          onTuneIn: _openEvents,
                        ),
                        const SizedBox(height: 8),
                        HomeEventCard(
                          title: 'Golden Hour Vinyl Club',
                          subtitle: 'Session by Soho Acoustics',
                          isLive: false,
                          timeText: 'in 15m',
                          isPublic: false,
                          hostName: 'Elena Rostova',
                          onTuneIn: _openEvents,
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
                      ],
                    ),
                  ),
                  // Sample words until mini phase 6.3 (the public playlists).
                  const TasteRow(
                    picks: [
                      TastePick(
                        title: 'Warm Neo-Soul',
                        subtitle: 'Cleo Sol, Joy Oladokun',
                        tracksCount: 18,
                      ),
                      TastePick(
                        title: 'Deep House Haven',
                        subtitle: 'Fred again.., Bonobo',
                        tracksCount: 24,
                      ),
                      TastePick(
                        title: 'Tokyo Jazz Fusion',
                        subtitle: 'Casiopea, Masayoshi Takanaka',
                        tracksCount: 15,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
