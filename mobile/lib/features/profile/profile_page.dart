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

/// The Profile tab.
///
/// Figma: "Music Room — Listener Profile" (`1:1569`). It shows the profile of the
/// user who is logged in, loaded with `GET users/me/` ([myProfileProvider]):
///
/// - while the call runs: a spinner;
/// - when it fails: an error banner with *Try again*;
/// - when it works: the header, the card with the picture and the name, the title
///   *Information Access Layers*, the 3 layers of information (*Public
///   Information*, *Friends-Only Circle* and *Private Vault*), and the crates.
///
/// **The numbers** in *Public Information* (made in 6.4): the rooms the user made
/// (`GET events/`), their public playlists (`GET playlists/`) and their friends
/// (`GET users/friendships/`); a list that is loading or cannot be read gives a dash.
/// **The crates** (*Curated Vinyl Crates*, 36 under the last layer): the playlists the
/// user made, the newest first, the first 2 side by side; *View all (N)* opens the
/// Library, a card opens its editor; while they come a spinner, none a short
/// sentence, a problem the error banner with *Try again*.
///
/// The round button with the gear (it opens Settings) is there in the 3 cases: a
/// user whose server address is wrong needs it to fix the address.
///
/// What the Figma page has and the app does not draw (the backend has nothing
/// for it): the button *Share*, the pill *Brooklyn Node Active*, the cast icon,
/// the handle and the date of joining, *Premium Member*, the followers (the third
/// number is the friends), the recent rooms, the radar, the devices and *Queue
/// Democracy Rep*.
///
/// **On a wide window** (bonus VI.1) the page decides from its own width (the
/// window minus the side bar of the tabs). A tablet keeps the one column of the
/// phone, in the middle, with the big buttons about as wide as on a phone; the
/// crates show as many as fit on their row. From [ProfileFrame.twoColumnsFrom] of
/// content the page has two columns: on the left the buttons of the top, the card
/// of the person and *Sign out*; on the right the 3 layers and the crates. The
/// header keeps the width of the content, so its buttons line up with it.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myProfileProvider);
    final events = ref.watch(eventsProvider);
    final playlists = ref.watch(playlistsProvider);
    final friends = ref.watch(friendsProvider);
    // A list that could not be read gives no number (a dash), even when an old value is
    // still there.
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
      // The bottom bar (see `MainShell`) is under the page: the page scrolls
      // behind it, and keeps its own space at the end of the list.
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

  /// The page on a wide window ([width] is the width of the page): the header and
  /// the content in the middle, at most [ProfileFrame.maxWidth] wide whatever the
  /// state (the header does not move when the profile comes), in one column or in
  /// two.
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

  /// A tablet: the column of the phone, with the big buttons about as wide as on a
  /// phone, and as many crates as fit on their row.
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

  /// Two columns: on the left the top row, the card of the person and *Sign out*; on
  /// the right the layers and the crates (or the spinner, or the problem). The top
  /// row and the title of the layers are both 44 high, so the card of the person and
  /// the first layer start at the same height. Each column is a group for the Tab
  /// key: it goes down the left column first.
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

  /// [button] about as wide as on a phone, in the middle of a wide column (a big
  /// button over the whole width would be a long bar).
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

  /// *Sign out* on the left and the gear on the right. Figma: a row of 44 pixels, the
  /// buttons are 4 pixels down.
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

  /// The banner of a profile that could not be loaded, with *Try again*.
  Widget _problem(WidgetRef ref, Object error) {
    return AppBanner(
      kind: AppBannerKind.error,
      message: ApiException.from(error).message,
      linkLabel: 'Try again',
      onLinkPressed: () => ref.read(myProfileProvider.notifier).reload(),
    );
  }

  /// The big red *Sign out* at the end of the page.
  Widget _signOut(BuildContext context, WidgetRef ref) {
    return SecondaryButton(
      kind: SecondaryButtonKind.danger,
      label: 'Sign out',
      iconAsset: 'assets/icons/log_out.svg',
      onPressed: () => _handleLogOut(context, ref),
    );
  }

  /// What *Sign out* does: cancel the login on the backend, forget the Google
  /// account, clear the local login, and go to Welcome.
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

  /// The picture of the user: the address that the backend has, or `null`.
  static ImageProvider? _pictureOf(MyProfile? profile) {
    final url = profile?.avatarUrl;
    return url == null ? null : NetworkImage(url);
  }

  /// The card of the person and the 3 layers, for a profile that is loaded.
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

  /// The card of the person, with *Edit Profile* at most [buttonMaxWidth] wide.
  Widget _persona(
    BuildContext context,
    MyProfile profile, {
    double? buttonMaxWidth,
  }) {
    return ProfilePersonaCard(
      name: profile.displayName,
      image: _pictureOf(profile),
      // *Premium Member* under the name for a user on the Premium offer (bonus VI.3).
      premium: profile.plan == Plan.premium,
      // The Edit page has the 3 privacy layers too.
      onEdit: () => context.go(AppRoutes.editProfile),
      buttonMaxWidth: buttonMaxWidth,
    );
  }

  /// The title *Information Access Layers* and the 3 layers under it.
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

  /// *Curated Vinyl Crates*: the title (with *View all* when the playlists came), then
  /// the first 2 crates, a short sentence, a spinner or the error banner. With [grid]
  /// (a wide page) the crates are a [CrateGrid]: as many as fit on the row.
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
      // Figma: 36 between the last layer and the small label (32 and the 4 of the
      // title).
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

/// The spinner of a page that waits for its data. A screen reader says what
/// is loading.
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

/// The round button with the gear that opens Settings (40 pixels).
///
/// Figma: "Button - Settings". The Settings page has no other way in: it is
/// outside the tabs.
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
          // On a phone Material makes a button at least 48 pixels wide, which
          // would make the circle bigger than Figma's 40 and push the page down.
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

/// The quick Sign Out pill at the top of the Profile page.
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
