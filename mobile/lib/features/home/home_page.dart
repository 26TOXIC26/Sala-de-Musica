import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../core/clock/clock.dart';
import '../../data/my_profile_controller.dart';
import '../../data/playlists_controller.dart';
import '../../shared/widgets/app_header.dart';
import '../playlists/new_playlist_sheet.dart';
import '../profile/my_avatar.dart';
import 'beacon_card.dart';
import 'home_greeting.dart';
import 'home_text.dart';
import 'quick_actions.dart';

/// The Home tab (`/home`): the header, then the top of the Figma frame "Music Room — Home
/// & Discovery" (`1:779`).
///
/// - **The greeting** (*Good evening, Maya*) follows the hour of the phone and the first
///   name of the user; the small line above it says the day (Figma writes a place, which the
///   backend does not have). The chip *Synced* is on the right.
/// - **The card of a live room** (the *Live Beacon*) shows sample words for now: mini phase
///   6.3 gives it a real room.
/// - **The three buttons:** *Join Event* opens the Events tab, *Create Room* opens the page
///   *Create Room*, and *New Playlist* opens the sheet *New playlist*; a playlist that is
///   made goes in the Library and its editor opens.
///
/// From the top (Figma): 16 under the header the greeting (48 high), 12 under it the card
/// (91), and 12 under the card the buttons (81); 20 at the sides.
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
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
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
                    onJoin: () => context.go(AppRoutes.events),
                  ),
                  const SizedBox(height: 12),
                  QuickActions(
                    onJoinEvent: () => context.go(AppRoutes.events),
                    onCreateRoom: () => context.push(AppRoutes.createRoom),
                    onNewPlaylist: _newPlaylist,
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
