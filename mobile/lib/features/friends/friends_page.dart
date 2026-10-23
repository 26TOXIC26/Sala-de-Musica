import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../data/friends_controller.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_top_bar.dart';
import 'friends_view.dart';

/// The Friends page (`/profile/friends`): the accepted friends of the user.
///
/// Figma: "Music Room — Friends" (`17:48989`) and its empty state (`17:49185`). It
/// is outside of the tabs (no bottom bar). It loads the friends the first time
/// that it opens ([friendsProvider]): a cyan spinner while the call runs, the error
/// banner with *Try again* when it fails (the same look as the Profile tab), and
/// [FriendsView] when the friends are there.
class FriendsPage extends ConsumerWidget {
  const FriendsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friends = ref.watch(friendsProvider);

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
                child: friends.when(
                  data: (list) => FriendsView(
                    friends: list,
                    friendsCount: list.length,
                    // The number of requests comes with the tab Requests (2.13).
                    // The button does nothing until Find people exists (2.15).
                    onFindPeople: () {},
                  ),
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
                    onLinkPressed: () =>
                        ref.read(friendsProvider.notifier).reload(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
