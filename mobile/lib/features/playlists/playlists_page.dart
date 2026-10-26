import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_header.dart';
import '../profile/my_avatar.dart';
import 'create_playlist_prompt.dart';
import 'library_intro.dart';
import 'library_sample.dart';
import 'library_section_heading.dart';
import 'library_tabs.dart';
import 'library_view_all.dart';
import 'playlist_grid_card.dart';
import 'recently_edited_card.dart';
import 'shared_playlist_card.dart';

/// The Playlists tab, the Library: the header, the title with the button *New Playlist*,
/// the tabs that scroll sideways, and under them the sections, 24 apart.
///
/// Figma: the frame "Music Room — Playlists Library" (`1:2093`). **5.4 drew the top:** the
/// title block, the tabs and the card of the playlist that was edited last. **5.5 draws the
/// rest:** the grid *Your Playlists* (two cards), *Shared With You* (one wide card) and the
/// card that asks the user to make a playlist. All of it shows the words and the pictures of
/// Figma ([LibrarySample]); the real playlists come in 5.6. The tabs open and close (a tap
/// changes the cyan one) but show the same sections for now; every button and every card do
/// nothing yet.
class PlaylistsPage extends StatefulWidget {
  const PlaylistsPage({super.key});

  @override
  State<PlaylistsPage> createState() => _PlaylistsPageState();
}

class _PlaylistsPageState extends State<PlaylistsPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      // The bottom bar (see `MainShell`) is under the page: the page scrolls behind it,
      // and keeps its own space at the end.
      bottom: false,
      child: Column(
        children: [
          const AppHeader(title: 'Playlists', trailing: MyAvatar()),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: 24 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 16),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: LibraryIntro(
                      title: LibrarySample.title,
                      subtitle: LibrarySample.subtitle,
                    ),
                  ),
                  const SizedBox(height: 16),
                  LibraryTabs(
                    labels: LibrarySample.tabs,
                    selectedIndex: _tab,
                    onSelected: (index) => setState(() => _tab = index),
                  ),
                  const SizedBox(height: 24),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: LibrarySectionHeading(
                      text: 'RECENTLY EDITED',
                      iconAsset: 'assets/icons/laptop_check_17.svg',
                      iconSize: Size(16.5, 13.5),
                      // The light blue of the icon file (not the main cyan).
                      iconColor: AppColors.statusWarning,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: RecentlyEditedCard(
                      covers: LibrarySample.recentCovers,
                      title: LibrarySample.recentTitle,
                      isOpen: true,
                      subtitle: LibrarySample.recentSubtitle,
                      tracksText: LibrarySample.recentTracks,
                      durationText: LibrarySample.recentDuration,
                      editedText: LibrarySample.recentEdited,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: LibrarySectionHeading(
                      text: 'YOUR PLAYLISTS',
                      trailing: LibraryViewAll(text: LibrarySample.viewAll),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      // Each card is as high as its content (a title of 2 lines makes one
                      // card higher than the other).
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (index, playlist)
                            in LibrarySample.yourPlaylists.indexed) ...[
                          if (index > 0) const SizedBox(width: 8),
                          Expanded(
                            child: PlaylistGridCard(
                              title: playlist.title,
                              subtitle: playlist.subtitle,
                              metricsText: playlist.metrics,
                              isPublic: playlist.isPublic,
                              cover: playlist.cover,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: LibrarySectionHeading(
                      text: 'SHARED WITH YOU',
                      iconAsset: 'assets/icons/users_15.svg',
                      iconSize: const Size(15, 15),
                      iconColor: AppColors.statusSuccess,
                      trailing: Text(
                        LibrarySample.sharedCount,
                        maxLines: 1,
                        style: AppText.body12Medium.copyWith(
                          color: AppColors.textSoft,
                          height: 16 / 12,
                          letterSpacing: 0.24,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: SharedPlaylistCard(
                      title: LibrarySample.sharedTitle,
                      curatorName: LibrarySample.sharedCurator,
                      collaborators: LibrarySample.sharedCollaborators,
                      everyoneCanEdit: true,
                      metricsText: LibrarySample.sharedMetrics,
                      thumbnail: LibrarySample.sharedThumbnail,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: CreatePlaylistPrompt(),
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
