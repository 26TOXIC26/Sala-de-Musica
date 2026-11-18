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

class FriendsPage extends ConsumerStatefulWidget {
  const FriendsPage({super.key});

  @override
  ConsumerState<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends ConsumerState<FriendsPage> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    ref.read(friendsProvider.notifier).refresh();
  }

  void _selectTab(int index) {
    if (index >= 0 && index <= 3) setState(() => _tab = index);
  }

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
