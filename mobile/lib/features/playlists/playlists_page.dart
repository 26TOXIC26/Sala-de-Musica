import 'package:flutter/material.dart';

import '../../shared/widgets/app_header.dart';
import '../profile/my_avatar.dart';
import 'library_intro.dart';
import 'library_sample.dart';
import 'library_section_heading.dart';
import 'library_tabs.dart';
import 'recently_edited_card.dart';

/// The Playlists tab, the Library: the header, the title with the button *New Playlist*,
/// the tabs that scroll sideways, and under them the sections, 24 apart.
///
/// Figma: the frame "Music Room — Playlists Library" (`1:2093`). **This step (5.4) draws the
/// top:** the title block, the tabs and the card of the playlist that was edited last, with
/// the words and the pictures of Figma ([LibrarySample]). The grid of playlists, *Shared With
/// You* and the empty state come in 5.5, the real playlists in 5.6. The tabs open and close
/// (a tap changes the cyan one) but show the same sections for now; *New Playlist* and the
/// two buttons of the card do nothing yet.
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
