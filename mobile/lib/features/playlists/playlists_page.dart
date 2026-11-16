import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../core/clock/clock.dart';
import '../../core/format/duration_text.dart';
import '../../data/playlist.dart';
import '../../data/playlists_controller.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/responsive_layout.dart';
import '../profile/my_avatar.dart';
import 'create_playlist_prompt.dart';
import 'library_intro.dart';
import 'library_section_heading.dart';
import 'library_tabs.dart';
import 'library_view.dart';
import 'library_view_all.dart';
import 'new_playlist_sheet.dart';
import 'playlist_grid.dart';
import 'playlist_grid_card.dart';
import 'playlist_text.dart';
import 'recently_edited_card.dart';
import 'shared_playlist_card.dart';

/// The Playlists tab, the Library: the header, the title with the button *New Playlist*,
/// the tabs that scroll sideways, and under them the sections, 24 apart.
///
/// Figma: the frame "Music Room — Playlists Library" (`1:2093`). **The playlists are the
/// real ones** (`GET playlists/`, see [playlistsProvider]); [LibraryView] sorts them into
/// the sections. **The first tab** has the Figma page: the big card of the playlist that
/// was edited last, *Your Playlists* (the first 4, and *View all* for the others), *Shared
/// With You* and the card that asks for a playlist. The other tabs show one section each:
/// *Shared With You*, *Recently Edited* (every playlist of the user, the newest first) and
/// *Public Crates* (every public playlist). A tab with nothing in it says so.
///
/// *New Playlist* and *Create Playlist* open the sheet *New playlist* (5.7); a tap on a card
/// or on *Edit Tracks* opens the editor of the playlist (5.9); the play buttons and the three
/// dots do nothing yet. The first tab does not repeat the playlist of the big card in the
/// grid and in *Shared With You*.
///
/// **A wide page** (bonus VI.1, see [_LibraryLayout]) keeps the same parts in a column in the
/// middle, at most [AppLayout.wideMaxWidth] wide: more columns of cards (each about as wide as
/// on a phone), the shared playlists in columns too, and on a big page the big card with the
/// card that asks for a playlist beside it.
class PlaylistsPage extends ConsumerStatefulWidget {
  const PlaylistsPage({super.key});

  @override
  ConsumerState<PlaylistsPage> createState() => _PlaylistsPageState();
}

class _PlaylistsPageState extends ConsumerState<PlaylistsPage> {
  LibraryTab _tab = LibraryTab.yours;

  /// *View all* was tapped: the grid of *Your Playlists* shows every playlist.
  bool _showAllMine = false;

  /// A tap on a card, or on *Edit Tracks*: the editor of the playlist opens (a page over this
  /// one, in the same tab: the back button of the phone comes back). It is `go`, not `push`,
  /// so that the address of the browser is `/playlists/<id>` too.
  void _openEditor(Playlist playlist) {
    context.go(AppRoutes.playlistEditorFor(playlist.id));
  }

  /// *New Playlist* and *Create Playlist*: the sheet opens. A playlist that is made goes
  /// first in the list, and the first tab opens (that is where the new playlist is).
  Future<void> _openNewPlaylist() async {
    final created = await showNewPlaylistSheet(context);
    if (created == null || !mounted) return;
    setState(() => _tab = LibraryTab.yours);
    await ref.read(playlistsProvider.notifier).created(created);
  }

  @override
  Widget build(BuildContext context) {
    final playlists = ref.watch(playlistsProvider);
    final data = playlists.value;
    // The time of *Edited 2m ago*. It is watched here: `ref.watch` belongs to `build`, not
    // to the builder of the layout below.
    final now = ref.watch(clockProvider)();
    return SafeArea(
      // The bottom bar (see `MainShell`) is under the page: the page scrolls behind it,
      // and keeps its own space at the end.
      bottom: false,
      // The width of the page (the window minus the side bar of the tabs) chooses the
      // layout.
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = _LibraryLayout.of(constraints.maxWidth);
          return Column(
            children: [
              AppHeader(
                title: 'Playlists',
                trailing: const MyAvatar(),
                contentMaxWidth: layout.headerMaxWidth,
              ),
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
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: layout.side),
                        child: LibraryIntro(
                          title: 'Crate Library',
                          subtitle: data == null
                              ? ''
                              : _subtitle(LibraryView(data)),
                          onNewPlaylist: _openNewPlaylist,
                        ),
                      ),
                      const SizedBox(height: 16),
                      LibraryTabs(
                        labels: [
                          for (final tab in LibraryTab.values) tab.label,
                        ],
                        selectedIndex: _tab.index,
                        onSelected: (index) =>
                            setState(() => _tab = LibraryTab.values[index]),
                        padding: layout.side,
                      ),
                      const SizedBox(height: 24),
                      playlists.when(
                        data: (list) =>
                            _content(LibraryView(list), layout, now),
                        loading: () => const Padding(
                          padding: EdgeInsets.only(top: 32),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.accentCyan,
                              semanticsLabel: 'Loading playlists',
                            ),
                          ),
                        ),
                        error: (error, stackTrace) => Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: layout.side,
                          ),
                          child: AppBanner(
                            kind: AppBannerKind.error,
                            message: ApiException.from(error).message,
                            linkLabel: 'Try again',
                            onLinkPressed: ref
                                .read(playlistsProvider.notifier)
                                .reload,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// *14 curated lists · 4 collaborative*.
  String _subtitle(LibraryView view) {
    final count = view.libraryCount;
    if (count == 0) return 'No playlists yet';
    return '$count curated ${count == 1 ? 'list' : 'lists'} · '
        '${view.collaborativeCount} collaborative';
  }

  /// The sections of the open tab, at the time [now].
  Widget _content(LibraryView view, _LibraryLayout layout, DateTime now) {
    final sections = switch (_tab) {
      LibraryTab.yours => _yours(view, layout, now),
      LibraryTab.shared => _sharedTab(view, layout),
      LibraryTab.recent => _recentTab(view, layout),
      LibraryTab.public => _publicTab(view, layout),
    };
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: layout.side),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < sections.length; i++) ...[
            if (i > 0) const SizedBox(height: 24),
            ...sections[i],
          ],
        ],
      ),
    );
  }

  // ------------------------------------------------------------ the first tab

  List<List<Widget>> _yours(
    LibraryView view,
    _LibraryLayout layout,
    DateTime now,
  ) {
    final card = view.featured;
    final others = view.mineWithoutFeatured;
    final shared = view.sharedWithoutFeatured;
    final limit = layout.gridLimit;
    final shown = _showAllMine ? others : others.take(limit).toList();
    // A big page puts the card that asks for a playlist beside the big card.
    final beside = card != null && layout.promptBesideFeatured;
    final prompt = CreatePlaylistPrompt(
      onCreate: _openNewPlaylist,
      buttonMaxWidth: layout.promptButtonMaxWidth,
    );
    return [
      if (card != null)
        [
          const LibrarySectionHeading(
            text: 'RECENTLY EDITED',
            iconAsset: 'assets/icons/laptop_check_17.svg',
            iconSize: Size(16.5, 13.5),
            // The light blue of the icon file (not the main cyan).
            iconColor: AppColors.statusWarning,
          ),
          const SizedBox(height: 8),
          if (beside)
            _FeaturedRow(
              featured: _featured(card, now, wide: true),
              prompt: prompt,
            )
          else
            _featured(card, now, wide: false),
        ],
      if (others.isNotEmpty)
        [
          LibrarySectionHeading(
            text: 'YOUR PLAYLISTS',
            trailing: others.length > limit && !_showAllMine
                ? LibraryViewAll(
                    text: 'View all (${others.length})',
                    onTap: () => setState(() => _showAllMine = true),
                  )
                : null,
          ),
          const SizedBox(height: 8),
          _grid([for (final p in shown) _gridCard(p)], layout),
        ],
      if (shared.isNotEmpty) _sharedSection(shared, layout),
      if (!beside)
        [
          // Alone on a big page, the card keeps the width of a form, in the middle.
          if (layout.promptBesideFeatured)
            ContentWidth(maxWidth: AppLayout.formMaxWidth, child: prompt)
          else
            prompt,
        ],
    ];
  }

  /// The big card of the playlist that was edited last. Beside the other card ([wide]) its
  /// collage is bigger.
  RecentlyEditedCard _featured(
    Playlist card,
    DateTime now, {
    required bool wide,
  }) {
    return RecentlyEditedCard(
      covers: playlistCovers(card),
      title: card.title,
      isOpen: !card.requiresLicense,
      subtitle: card.isCollaborative
          ? 'Collaborative crate · ${card.membersCount} members'
          : 'Solo crate',
      tracksText: tracksCountText(card.tracksCount),
      durationText: card.totalSeconds > 0
          ? longDurationText(card.totalSeconds)
          : null,
      editedText: editedAgoText(card, now),
      onEdit: () => _openEditor(card),
      collageSize: wide
          ? _LibraryLayout.wideCollageSize
          : RecentlyEditedCard.phoneCollageSize,
    );
  }

  // ---------------------------------------------------------- the other tabs

  List<List<Widget>> _sharedTab(LibraryView view, _LibraryLayout layout) {
    if (view.shared.isEmpty) {
      return const [
        [
          EmptyState(
            iconAsset: 'assets/icons/users_40.svg',
            title: 'Nothing shared yet',
            message: 'Playlists that friends let you edit show up here.',
          ),
        ],
      ];
    }
    return [_sharedSection(view.shared, layout)];
  }

  List<List<Widget>> _recentTab(LibraryView view, _LibraryLayout layout) {
    if (view.recent.isEmpty) {
      return const [
        [
          EmptyState(
            iconAsset: 'assets/icons/search_x_40.svg',
            title: 'Nothing edited yet',
            message: 'Make a playlist and it shows up here.',
          ),
        ],
      ];
    }
    return [
      [
        const LibrarySectionHeading(
          text: 'RECENTLY EDITED',
          iconAsset: 'assets/icons/laptop_check_17.svg',
          iconSize: Size(16.5, 13.5),
          iconColor: AppColors.statusWarning,
        ),
        const SizedBox(height: 8),
        _grid([for (final p in view.recent) _gridCard(p)], layout),
      ],
    ];
  }

  List<List<Widget>> _publicTab(LibraryView view, _LibraryLayout layout) {
    if (view.public.isEmpty) {
      return const [
        [
          EmptyState(
            iconAsset: 'assets/icons/search_x_40.svg',
            title: 'No public crates',
            message: 'Public playlists show up here.',
          ),
        ],
      ];
    }
    return [
      [
        const LibrarySectionHeading(text: 'PUBLIC CRATES'),
        const SizedBox(height: 8),
        _grid([for (final p in view.public) _gridCard(p)], layout),
      ],
    ];
  }

  // ------------------------------------------------------------- the pieces

  /// The cards in the columns of the layout: 2 on a phone, more on a wide page.
  Widget _grid(List<Widget> cards, _LibraryLayout layout) {
    return PlaylistGrid(
      columns: layout.gridColumns,
      spacing: layout.gridSpacing,
      equalHeight: !layout.compact,
      children: cards,
    );
  }

  Widget _gridCard(Playlist playlist) {
    return PlaylistGridCard(
      title: playlist.title,
      subtitle: playlistLine(playlist),
      metricsText: playlistMetricsText(playlist),
      isPublic: playlist.isPublic,
      cover: playlistCover(playlist),
      onTap: () => _openEditor(playlist),
    );
  }

  /// *SHARED WITH YOU*, the number of crates, and one wide card for each: one under the
  /// other on a phone, in columns on a wide page.
  List<Widget> _sharedSection(List<Playlist> list, _LibraryLayout layout) {
    return [
      LibrarySectionHeading(
        text: 'SHARED WITH YOU',
        iconAsset: 'assets/icons/users_15.svg',
        iconSize: const Size(15, 15),
        iconColor: AppColors.statusSuccess,
        trailing: Text(
          '${list.length} ${list.length == 1 ? 'crate' : 'crates'}',
          maxLines: 1,
          style: AppText.body12Medium.copyWith(
            color: AppColors.textSoft,
            height: 16 / 12,
            letterSpacing: 0.24,
          ),
        ),
      ),
      const SizedBox(height: 8),
      if (layout.compact)
        for (var i = 0; i < list.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _sharedCard(list[i]),
        ]
      else
        ResponsiveGrid(
          minItemWidth: _LibraryLayout.sharedCardMinWidth,
          spacing: PlaylistGrid.wideSpacing,
          runSpacing: PlaylistGrid.wideSpacing,
          // The cards of a row end on the same line, with or without the green pill.
          equalHeight: true,
          children: [
            for (final playlist in list)
              _sharedCard(playlist, topAligned: true),
          ],
        ),
    ];
  }

  SharedPlaylistCard _sharedCard(Playlist playlist, {bool topAligned = false}) {
    return SharedPlaylistCard(
      title: playlist.title,
      curatorName: playlist.creatorName,
      curatorId: playlist.creatorId,
      // The creator is not a collaborator of their own playlist.
      collaborators: playlist.membersCount > 1
          ? playlist.membersCount - 1
          : null,
      everyoneCanEdit: !playlist.requiresLicense,
      metricsText: playlistMetricsText(playlist),
      thumbnail: playlistCover(playlist),
      topAligned: topAligned,
      onTap: () => _openEditor(playlist),
    );
  }
}

/// How the Library uses the width of its page (bonus VI.1).
///
/// - **A phone** (under 600): the Figma frame, as it was: 20 at the sides, two columns of
///   cards, one shared card under the other.
/// - **Wider**: the content is a column in the middle of the page, at most
///   [AppLayout.wideMaxWidth] wide (the header and the tabs line up with it). The grids
///   have as many columns as fit ([PlaylistGrid.columnsFor], two full rows before *View
///   all*), the shared cards stand in columns, and the button of the card that asks for a
///   playlist stays short.
/// - **A content of 840 or more**: the card that asks for a playlist stands beside the big
///   card, at the top, instead of alone at the end.
class _LibraryLayout {
  const _LibraryLayout._({
    required this.compact,
    required this.side,
    required this.contentWidth,
  });

  /// The layout of a page [width] pixels wide.
  factory _LibraryLayout.of(double width) {
    // On a phone this is the 20 of Figma.
    final side = AppLayout.sideInset(width, maxWidth: AppLayout.wideMaxWidth);
    return _LibraryLayout._(
      compact: WindowSize.forWidth(width).isCompact,
      side: side,
      contentWidth: width - 2 * side,
    );
  }

  /// The collage of the big card when the other card stands beside it: the big card is
  /// then as high as that card (236).
  static const double wideCollageSize = 88;

  /// The narrowest that a shared card gets in columns (Figma draws it 350 wide): narrower,
  /// the line *Curated by …* would lose its end.
  static const double sharedCardMinWidth = 320;

  /// The widest that the button *Create Playlist* gets on a wide page.
  static const double wideButtonMaxWidth = 320;

  /// `true` on a phone.
  final bool compact;

  /// The space on each side of the content.
  final double side;

  /// The width of the content: the page minus [side] on both sides.
  final double contentWidth;

  /// The header lines up with the content; `null` on a phone (the 20 of Figma).
  double? get headerMaxWidth => compact ? null : AppLayout.wideMaxWidth;

  /// The columns of the grids of playlists.
  int get gridColumns => compact
      ? PlaylistGrid.phoneColumns
      : PlaylistGrid.columnsFor(contentWidth);

  /// The space between the cards of the grids.
  double get gridSpacing =>
      compact ? PlaylistGrid.phoneSpacing : PlaylistGrid.wideSpacing;

  /// How many playlists the grid of the first tab shows before *View all*: two full rows
  /// (4 on a phone).
  int get gridLimit => 2 * gridColumns;

  /// `true` when the card that asks for a playlist stands beside the big card.
  bool get promptBesideFeatured =>
      !compact && contentWidth >= AppLayout.expandedWidth;

  /// The widest that the button of the card that asks for a playlist gets: `null` on a
  /// phone (as wide as the card, Figma).
  double? get promptButtonMaxWidth => compact ? null : wideButtonMaxWidth;
}

/// The big card and the card that asks for a playlist side by side (a big page): the big
/// card takes 3 parts of the width and the other 2, both from the top.
///
/// The two are not forced to one height (no `IntrinsicHeight`): the text of the card that asks
/// for a playlist is at most 280 wide, and an intrinsic height does not know that cap, so it
/// counts one line too few and the card overflows when the text is bigger. At the normal text
/// size both cards are 236 high anyway, so their edges line up.
class _FeaturedRow extends StatelessWidget {
  const _FeaturedRow({required this.featured, required this.prompt});

  final Widget featured;
  final Widget prompt;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 3, child: featured),
        const SizedBox(width: PlaylistGrid.wideSpacing),
        Expanded(flex: 2, child: prompt),
      ],
    );
  }
}
