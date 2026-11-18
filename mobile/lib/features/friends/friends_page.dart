import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../core/api/api_exception.dart';
import '../../data/friends_controller.dart';
import '../../data/friends_data.dart';
import '../../data/people_repository.dart';
import '../../data/person.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../profile/my_profile_button.dart';
import 'find_people_view.dart';
import 'friends_layout.dart';
import 'friends_view.dart';
import 'requests_view.dart';
import 'sent_view.dart';

/// The Friends page (`/profile/friends`): the accepted friends of the user.
///
/// Figma: "Music Room — Friends" (`17:48989`) and its empty state (`17:49185`). It
/// is outside of the tabs (no bottom bar). It loads the friends the first time
/// that it opens ([friendsProvider]): a cyan spinner while the call runs, the error
/// banner with *Try again* when it fails (the same look as the Profile tab), and
/// the open tab when the friends are there: [FriendsView], [RequestsView],
/// [SentView] or [FindPeopleView].
///
/// On a wide window (bonus VI.1) the content is at most [FriendsLayout.maxWidth]
/// wide, in the middle, with the buttons of the top bar at its edges; the tab
/// that is open puts its cards in columns.
class FriendsPage extends ConsumerStatefulWidget {
  const FriendsPage({super.key});

  @override
  ConsumerState<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends ConsumerState<FriendsPage> {
  /// The tab that is open: 0 *Friends*, 1 *Requests*, 2 *Sent*, 3 *Find people*.
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // The friends are kept in memory: read them again, so a request that was
    // accepted or refused since the last visit shows now.
    ref.read(friendsProvider.notifier).refresh();
  }

  void _selectTab(int index) {
    if (index >= 0 && index <= 3) setState(() => _tab = index);
  }

  /// Opens the page of a person. `push` keeps this page under it, so *back* comes
  /// to the same tab (and the same search).
  void _openPerson(Person person) {
    context.push(AppRoutes.otherProfileOf(person.id));
  }

  @override
  Widget build(BuildContext context) {
    final friends = ref.watch(friendsProvider);
    final notifier = ref.read(friendsProvider.notifier);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final wide = !WindowSize.forWidth(width).isCompact;
            // Figma: 20 at the sides of a phone.
            final side = wide
                ? AppLayout.sideInset(width, maxWidth: FriendsLayout.maxWidth)
                : 20.0;
            return Column(
              children: [
                AppTopBar(
                  title: 'Friends',
                  onBack: () => context.go(AppRoutes.profile),
                  trailing: MyProfileButton(
                    onPressed: () => context.go(AppRoutes.profile),
                  ),
                  contentMaxWidth: wide ? FriendsLayout.maxWidth : null,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    // Figma: 20 above and at the sides, 32 under.
                    padding: EdgeInsets.fromLTRB(side, 20, side, 32),
                    child: friends.when(
                      data: (data) => _tabs(data, notifier, wide: wide),
                      loading: () => const Padding(
                        padding: EdgeInsets.only(top: 56),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.accentCyan,
                            semanticsLabel: 'Loading your friends',
                          ),
                        ),
                      ),
                      error: (error, stackTrace) => AppBanner(
                        kind: AppBannerKind.error,
                        message: ApiException.from(error).message,
                        linkLabel: 'Try again',
                        onLinkPressed: notifier.reload,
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

  /// The tab that is open, for friends that are there ([wide]: on a wide window).
  Widget _tabs(
    FriendsData data,
    FriendsController notifier, {
    required bool wide,
  }) {
    final friends = data.friends;
    final received = data.received;
    switch (_tab) {
      case 1:
        return RequestsView(
          requests: received,
          friendsCount: friends.length,
          onAccept: notifier.accept,
          onReject: notifier.reject,
          onTabSelected: _selectTab,
          onOpenPerson: _openPerson,
          wide: wide,
        );
      case 2:
        return SentView(
          sent: data.sent,
          friendsCount: friends.length,
          requestsCount: received.length,
          onTabSelected: _selectTab,
          onOpenPerson: _openPerson,
          wide: wide,
        );
      case 3:
        return FindPeopleView(
          friends: data,
          search: (query) => ref.read(peopleRepositoryProvider).search(query),
          onAdd: notifier.sendRequest,
          onAccept: notifier.accept,
          onTabSelected: _selectTab,
          onOpenPerson: _openPerson,
          wide: wide,
        );
    }
    return FriendsView(
      friends: friends,
      friendsCount: friends.length,
      requestsCount: received.length,
      onFindPeople: () => _selectTab(3),
      onTabSelected: _selectTab,
      onOpenPerson: _openPerson,
      wide: wide,
    );
  }
}
