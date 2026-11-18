import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../core/format/mask_email.dart';
import '../../data/my_profile.dart';
import '../../data/my_profile_controller.dart';
import '../../data/events_controller.dart';
import '../../data/friends_controller.dart';
import '../../data/log_out.dart';
import '../../data/plan.dart';
import '../../data/playlist.dart';
import '../../data/playlists_controller.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/header_actions.dart';
import '../../shared/widgets/list_states.dart';
import '../../shared/widgets/secondary_button.dart';
import '../playlists/playlist_text.dart';
import 'crate_collection.dart';
import 'friends_only_card.dart';
import 'private_vault_card.dart';
import 'profile_frame.dart';
import 'profile_numbers.dart';
import 'profile_persona_card.dart';
import 'profile_section_title.dart';
import 'profile_stats_row.dart';
import 'public_information_card.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myProfileProvider);
    final events = ref.watch(eventsProvider);
    final playlists = ref.watch(playlistsProvider);
    final friends = ref.watch(friendsProvider);
    final eventList = events.hasError ? null : events.value?.events;
    final playlistList = playlists.hasError ? null : playlists.value;
    final friendCount = friends.hasError ? null : friends.value?.friends.length;

    ProfileStatsRow statsOf(MyProfile profile) => ProfileStatsRow(
      roomsHosted: eventList == null
          ? null
          : roomsHosted(eventList, profile.id),
      sharedCrates: playlistList == null
          ? null
          : sharedCrates(playlistList, profile.id),
      friends: friendCount,
    );

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          if (!WindowSize.forWidth(width).isCompact) {
            return _wide(context, ref, width, profile, playlists, statsOf);
          }
          return Column(
            children: [
              const AppHeader(title: 'Profile', trailing: HeaderActions()),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    0,
                    20,
                    32 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _topRow(context, ref),
                      const SizedBox(height: 16),
                      ...profile.when(
                        loading: () => [const _Loading()],
                        error: (error, stackTrace) => [
                          _problem(ref, error),
                          const SizedBox(height: 24),
                          _signOut(context, ref),
                        ],
                        data: (profile) => [
                          ..._layers(context, profile, stats: statsOf(profile)),
                          ..._crates(context, ref, playlists, profile.id),
                          const SizedBox(height: 32),
                          _signOut(context, ref),
                        ],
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

  Widget _wide(
    BuildContext context,
    WidgetRef ref,
    double width,
    AsyncValue<MyProfile> profile,
    AsyncValue<List<Playlist>> playlists,
    ProfileStatsRow Function(MyProfile profile) statsOf,
  ) {
    final side = AppLayout.sideInset(width, maxWidth: ProfileFrame.maxWidth);
    return Column(
      children: [
        const AppHeader(
          title: 'Profile',
          trailing: HeaderActions(),
          contentMaxWidth: ProfileFrame.maxWidth,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              side,
              0,
              side,
              32 + MediaQuery.paddingOf(context).bottom,
            ),
            child: ProfileFrame.hasTwoColumns(width)
                ? _twoColumns(context, ref, profile, playlists, statsOf)
                : _oneColumn(context, ref, profile, playlists, statsOf),
          ),
        ),
      ],
    );
  }

  Widget _oneColumn(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<MyProfile> profile,
    AsyncValue<List<Playlist>> playlists,
    ProfileStatsRow Function(MyProfile profile) statsOf,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _topRow(context, ref),
        const SizedBox(height: 16),
        ...profile.when(
          loading: () => [const _Loading()],
          error: (error, stackTrace) => [
            _problem(ref, error),
            const SizedBox(height: 24),
            _capped(_signOut(context, ref)),
          ],
          data: (profile) => [
            _persona(
              context,
              profile,
              buttonMaxWidth: ProfileFrame.buttonMaxWidth,
            ),
            const SizedBox(height: 16),
            ..._layerCards(context, profile, stats: statsOf(profile)),
            ..._crates(context, ref, playlists, profile.id, grid: true),
            const SizedBox(height: 32),
            _capped(_signOut(context, ref)),
          ],
        ),
      ],
    );
  }

  Widget _twoColumns(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<MyProfile> profile,
    AsyncValue<List<Playlist>> playlists,
    ProfileStatsRow Function(MyProfile profile) statsOf,
  ) {
    final (List<Widget> start, List<Widget> end) = profile.when(
      loading: () => (const [], const [_Loading()]),
      error: (error, stackTrace) =>
          ([_signOut(context, ref)], [_problem(ref, error)]),
      data: (profile) => (
        [
          _persona(context, profile),
          const SizedBox(height: 16),
          _signOut(context, ref),
        ],
        [
          ..._layerCards(context, profile, stats: statsOf(profile)),
          ..._crates(context, ref, playlists, profile.id, grid: true),
        ],
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: ProfileFrame.personaWidth,
          child: FocusTraversalGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _topRow(context, ref),
                if (start.isNotEmpty) ...[const SizedBox(height: 16), ...start],
              ],
            ),
          ),
        ),
        const SizedBox(width: AppLayout.columnGap),
        Expanded(
          child: FocusTraversalGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: end,
            ),
          ),
        ),
      ],
    );
  }

  static Widget _capped(Widget button) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: ProfileFrame.buttonMaxWidth,
        ),
        child: button,
      ),
    );
  }

  Widget _topRow(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: SizedBox(
        height: 40,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _SignOutChip(onPressed: () => _handleLogOut(context, ref)),
            _SettingsButton(onPressed: () => context.go(AppRoutes.settings)),
          ],
        ),
      ),
    );
  }

  Widget _problem(WidgetRef ref, Object error) {
    return AppBanner(
      kind: AppBannerKind.error,
      message: ApiException.from(error).message,
      linkLabel: 'Try again',
      onLinkPressed: () => ref.read(myProfileProvider.notifier).reload(),
    );
  }

  Widget _signOut(BuildContext context, WidgetRef ref) {
    return SecondaryButton(
      kind: SecondaryButtonKind.danger,
      label: 'Sign out',
      iconAsset: 'assets/icons/log_out.svg',
      onPressed: () => _handleLogOut(context, ref),
    );
  }

  Future<void> _handleLogOut(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    final result = await ref.read(logOutProvider).run();

    router.go(AppRoutes.welcome);
    if (result == LogOutResult.onlyHere) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Logged out on this device only: the server could not be told.',
          ),
        ),
      );
    }
  }

  static ImageProvider? _pictureOf(MyProfile? profile) {
    final url = profile?.avatarUrl;
    return url == null ? null : NetworkImage(url);
  }

  List<Widget> _layers(
    BuildContext context,
    MyProfile profile, {
    required Widget stats,
  }) {
    return [
      _persona(context, profile),
      const SizedBox(height: 16),
      ..._layerCards(context, profile, stats: stats),
    ];
  }

  Widget _persona(
    BuildContext context,
    MyProfile profile, {
    double? buttonMaxWidth,
  }) {
    return ProfilePersonaCard(
      name: profile.displayName,
      image: _pictureOf(profile),
      premium: profile.plan == Plan.premium,
      onEdit: () => context.go(AppRoutes.editProfile),
      buttonMaxWidth: buttonMaxWidth,
    );
  }

  List<Widget> _layerCards(
    BuildContext context,
    MyProfile profile, {
    required Widget stats,
  }) {
    return [
      const ProfileSectionTitle(
        label: 'PRIVACY ARCHITECTURE',
        title: 'Information Access Layers',
      ),
      const SizedBox(height: 16),
      PublicInformationCard(
        bio: profile.publicBio,
        genres: profile.musicPreferences,
        stats: stats,
      ),
      const SizedBox(height: 16),
      FriendsOnlyCard(
        bio: profile.friendsOnlyBio,
        onOpenFriends: () => context.go(AppRoutes.friends),
      ),
      const SizedBox(height: 16),
      PrivateVaultCard(
        notes: profile.privateNotes,
        maskedEmail: maskEmail(profile.email),
        onManageDevices: () => context.go(AppRoutes.devices),
      ),
    ];
  }

  List<Widget> _crates(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Playlist>> playlists,
    String myId, {
    bool grid = false,
  }) {
    final list = playlists.hasError ? null : playlists.value;
    final mine = list == null ? null : myCrates(list, myId);
    List<Widget> cards(Iterable<Playlist> crates) => [
      for (final playlist in crates)
        CrateCard(
          key: ValueKey(playlist.id),
          title: playlist.title,
          subtitle: crateLine(playlist),
          tracksCount: playlist.tracksCount,
          cover: playlistCover(playlist),
          onTap: () => context.go(AppRoutes.playlistEditorFor(playlist.id)),
        ),
    ];
    return [
      const SizedBox(height: 32),
      ProfileSectionTitle(
        label: 'CRATE COLLECTION',
        title: 'Curated Vinyl Crates',
        trailing: mine == null
            ? null
            : ViewAllLink(
                count: mine.length,
                onTap: () => context.go(AppRoutes.playlists),
              ),
      ),
      const SizedBox(height: 8),
      if (playlists.hasError)
        AppBanner(
          kind: AppBannerKind.error,
          message: ApiException.from(playlists.error!).message,
          linkLabel: 'Try again',
          onLinkPressed: () => ref.read(playlistsProvider.notifier).reload(),
        )
      else if (mine == null)
        const ListSpinner('Loading your crates')
      else if (mine.isEmpty)
        const EmptyNote('No crates yet. Make a playlist in the Library.')
      else if (grid)
        CrateGrid(cards: cards(mine.take(CrateGrid.maxCrates)))
      else
        CrateRow(cards: cards(mine.take(2))),
    ];
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 80),
      child: Center(
        child: CircularProgressIndicator(
          color: AppColors.accentCyan,
          semanticsLabel: 'Loading your profile',
        ),
      ),
    );
  }
}

class _SettingsButton extends StatelessWidget {
  const _SettingsButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        shape: BoxShape.circle,
        boxShadow: AppShadows.subtle,
      ),
      child: IconButton(
        tooltip: 'Settings',
        onPressed: onPressed,
        style: IconButton.styleFrom(
          fixedSize: const Size(40, 40),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: SvgPicture.asset(
          'assets/icons/settings.svg',
          colorFilter: const ColorFilter.mode(
            AppColors.textPrimary,
            BlendMode.srcIn,
          ),
        ),
      ),
    );
  }
}

class _SignOutChip extends StatelessWidget {
  const _SignOutChip({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.subtle,
      ),
      child: Material(
        color: AppColors.surfaceTransparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                  'assets/icons/log_out.svg',
                  width: 16,
                  height: 16,
                  colorFilter: const ColorFilter.mode(
                    AppColors.textError,
                    BlendMode.srcIn,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Sign out',
                  style: AppText.body12SemiBold.copyWith(
                    color: AppColors.textError,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
