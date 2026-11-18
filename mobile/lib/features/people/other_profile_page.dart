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

class OtherProfilePage extends ConsumerStatefulWidget {
  const OtherProfilePage({super.key, required this.userId});

  final String userId;

  @override
  ConsumerState<OtherProfilePage> createState() => _OtherProfilePageState();
}

class _OtherProfilePageState extends ConsumerState<OtherProfilePage> {
  String get userId => widget.userId;

  @override
  void initState() {
    super.initState();
    ref.read(friendsProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final myId = ref.watch(
      myProfileProvider.select((profile) => profile.value?.id),
    );
    if (myId == userId) return const _ToOwnProfile();

    final profile = ref.watch(otherProfileProvider(userId));
    final friends = ref.watch(friendsProvider).value;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final wide = !WindowSize.forWidth(width).isCompact;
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

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.friends);
    }
  }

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
        ref.invalidate(otherProfileProvider(userId));
      },
    );
  }
}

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
