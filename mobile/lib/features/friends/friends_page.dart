import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../shared/widgets/app_top_bar.dart';
import 'friends_sample.dart';
import 'friends_view.dart';

/// The Friends page (`/profile/friends`).
///
/// Figma: "Music Room — Friends" (`17:48989`) and its empty state (`17:49185`).
/// It is outside of the tabs (no bottom bar). Mini phase 2.11 is the look: the page
/// shows the friends of the Figma frame. In a build that is not the release app,
/// the address `/profile/friends?empty=true` shows the empty state, so that it can
/// be looked at before there is a real user with no friends.
class FriendsPage extends StatelessWidget {
  const FriendsPage({super.key, this.showEmpty = false});

  /// Show the empty state instead of the friends.
  final bool showEmpty;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              title: 'Friends',
              onBack: () => context.go(AppRoutes.profile),
              trailing: TopBarProfileButton(
                onPressed: () => context.go(AppRoutes.profile),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                // Figma: 20 above and at the sides, 32 under.
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                child: FriendsView(
                  friends: showEmpty ? const [] : sampleFriends,
                  friendsCount: showEmpty ? 0 : 12,
                  requestsCount: 2,
                  // The look: it does nothing yet (2.15).
                  onFindPeople: () {},
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The empty state of a build that is not the release app.
  static bool wantsEmpty(Uri address) {
    return !kReleaseMode && address.queryParameters['empty'] == 'true';
  }
}
