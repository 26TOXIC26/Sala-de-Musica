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

class PlaylistsPage extends ConsumerStatefulWidget {
  const PlaylistsPage({super.key});

  @override
  ConsumerState<PlaylistsPage> createState() => _PlaylistsPageState();
}

class _PlaylistsPageState extends ConsumerState<PlaylistsPage> {
  LibraryTab _tab = LibraryTab.yours;

  bool _showAllMine = false;

  void _openEditor(Playlist playlist) {
    context.go(AppRoutes.playlistEditorFor(playlist.id));
  }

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
    final now = ref.watch(clockProvider)();
    return SafeArea(
      bottom: false,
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

  String _subtitle(LibraryView view) {
    final count = view.libraryCount;
    if (count == 0) return 'No playlists yet';
    return '$count curated ${count == 1 ? 'list' : 'lists'} · '
        '${view.collaborativeCount} collaborative';
  }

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
          if (layout.promptBesideFeatured)
            ContentWidth(maxWidth: AppLayout.formMaxWidth, child: prompt)
          else
            prompt,
        ],
    ];
  }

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

class _LibraryLayout {
  const _LibraryLayout._({
    required this.compact,
    required this.side,
    required this.contentWidth,
  });

  factory _LibraryLayout.of(double width) {
    final side = AppLayout.sideInset(width, maxWidth: AppLayout.wideMaxWidth);
    return _LibraryLayout._(
      compact: WindowSize.forWidth(width).isCompact,
      side: side,
      contentWidth: width - 2 * side,
    );
  }

  static const double wideCollageSize = 88;

  static const double sharedCardMinWidth = 320;

  static const double wideButtonMaxWidth = 320;

  final bool compact;

  final double side;

  final double contentWidth;

  double? get headerMaxWidth => compact ? null : AppLayout.wideMaxWidth;

  int get gridColumns => compact
      ? PlaylistGrid.phoneColumns
      : PlaylistGrid.columnsFor(contentWidth);

  double get gridSpacing =>
      compact ? PlaylistGrid.phoneSpacing : PlaylistGrid.wideSpacing;

  int get gridLimit => 2 * gridColumns;

  bool get promptBesideFeatured =>
      !compact && contentWidth >= AppLayout.expandedWidth;

  double? get promptButtonMaxWidth => compact ? null : wideButtonMaxWidth;
}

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
