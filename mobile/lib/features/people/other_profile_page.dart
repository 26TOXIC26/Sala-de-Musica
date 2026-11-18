import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../core/api/api_exception.dart';
import '../../data/friends_controller.dart';
import '../../data/friends_data.dart';
import '../../data/my_profile_controller.dart';
import '../../data/people_repository.dart';
import '../../data/user_profile.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../profile/my_profile_button.dart';
import '../profile/profile_frame.dart';
import 'other_profile_view.dart';
import 'person_action.dart';

/// The page of another user (`/profile/<id>`): the public information, and the
/// friends-only text when the two are friends.
///
/// Figma: "Music Room — Profile (someone else)" (`17:49214`) and "Music Room —
/// Profile (friend)" (`17:49266`). It is outside of the tabs (no bottom bar). It
/// reads `GET users/{id}/` each time that it opens ([otherProfileProvider]): a cyan
/// spinner while the call runs, the error banner with *Try again* when it fails
/// (for example *not found* for an id that does not exist), and
/// [OtherProfileView] when the profile is there.
///
/// The button under the name comes from the friendships of the user
/// ([friendsProvider], see [PersonAction]); it is left out while they load or when
/// they fail. A profile that has the friends-only text means *friends*, whatever the
/// friendships say. After *Accept* the profile is read again, to show the text
/// (the page stays on the screen while it is read: `AsyncValue.when` keeps the old
/// data when a provider is invalidated).
///
/// The user's own id is not shown here: the page sends the user to the Profile tab.
///
/// On a wide window (bonus VI.1) the content is in the middle, at most
/// [ProfileFrame.maxWidth] wide like the Profile tab, with the buttons of the top
/// bar at its edges.
class OtherProfilePage extends ConsumerStatefulWidget {
  const OtherProfilePage({super.key, required this.userId});

  /// The id of the user to show.
  final String userId;

  @override
  ConsumerState<OtherProfilePage> createState() => _OtherProfilePageState();
}

class _OtherProfilePageState extends ConsumerState<OtherProfilePage> {
  String get userId => widget.userId;

  @override
  void initState() {
    super.initState();
    // The friendships are kept in memory: read them again, so a request that the
    // person accepted or refused since the last visit shows now.
    ref.read(friendsProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final myId = ref.watch(
      myProfileProvider.select((profile) => profile.value?.id),
    );
    if (myId == userId) return const _ToOwnProfile();

    final profile = ref.watch(otherProfileProvider(userId));
    // The friendships load at the same time as the profile, so the button is
    // there as soon as the profile is.
    final friends = ref.watch(friendsProvider).value;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final wide = !WindowSize.forWidth(width).isCompact;
            // Figma: 20 at the sides of a phone.
            final side = wide
                ? AppLayout.sideInset(width, maxWidth: ProfileFrame.maxWidth)
                : 20.0;
            return Column(
              children: [
                AppTopBar(
                  title: 'Listener profile',
                  onBack: () => _back(context),
                  trailing: MyProfileButton(
                    onPressed: () => context.go(AppRoutes.profile),
                  ),
                  contentMaxWidth: wide ? ProfileFrame.maxWidth : null,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    // Figma: 24 above and under (32), 20 at the sides.
                    padding: EdgeInsets.fromLTRB(side, 24, side, 32),
                    child: profile.when(
                      data: (data) => OtherProfileView(
                        profile: data,
                        action: _action(data, friends),
                        wide: wide,
                      ),
                      loading: () => const Padding(
                        padding: EdgeInsets.only(top: 56),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.accentCyan,
                            semanticsLabel: 'Loading the profile',
                          ),
                        ),
                      ),
                      error: (error, stackTrace) => AppBanner(
                        kind: AppBannerKind.error,
                        message: ApiException.from(error).message,
                        linkLabel: 'Try again',
                        onLinkPressed: () =>
                            ref.invalidate(otherProfileProvider(userId)),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Back to the page that opened this one; a page that was opened by its address
  /// has nothing behind it, so it goes to Friends.
  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.friends);
    }
  }

  /// The button or the pill under the name, or `null` when the friendships are not
  /// known yet.
  Widget? _action(UserProfile profile, FriendsData? friends) {
    final Relation relation;
    if (profile.friendsOnlyBio != null) {
      relation = Relation.friends;
    } else if (friends != null) {
      relation = friends.relationTo(userId);
    } else {
      return null;
    }
    final notifier = ref.read(friendsProvider.notifier);
    return PersonAction(
      relation: relation,
      onAdd: () => notifier.sendRequest(profile.person),
      onAccept: () async {
        final request = ref.read(friendsProvider).value?.requestFrom(userId);
        if (request == null) return;
        await notifier.accept(request);
        // The text for friends comes only now: read the profile again.
        ref.invalidate(otherProfileProvider(userId));
      },
    );
  }
}

/// The page of the user's own id: it sends the user to the Profile tab, which
/// shows the whole profile (with the private notes).
class _ToOwnProfile extends StatefulWidget {
  const _ToOwnProfile();

  @override
  State<_ToOwnProfile> createState() => _ToOwnProfileState();
}

class _ToOwnProfileState extends State<_ToOwnProfile> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.go(AppRoutes.profile);
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}
