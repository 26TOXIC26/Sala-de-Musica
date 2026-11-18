import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../data/person.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/primary_button.dart';
import 'invite_friend_row.dart';

enum InviteListPhase { loading, error, ready }

class InviteFriendsBody extends StatelessWidget {
  const InviteFriendsBody({
    super.key,
    required this.intro,
    required this.controller,
    required this.phase,
    this.leading,
    this.emptyTitle = 'No friends yet',
    this.emptyMessage =
        'Add friends in the Friends tab, then invite them here.',
    this.friends = const [],
    this.totalFriends = 0,
    this.selectedIds = const {},
    this.errorMessage,
    this.problemMessage,
    this.problemBanner,
    this.query = '',
    this.onChanged,
    this.onToggle,
    this.onRetry,
  });

  final String intro;

  final TextEditingController controller;

  final InviteListPhase phase;

  final Widget? leading;

  final String emptyTitle;
  final String emptyMessage;

  final List<Person> friends;

  final int totalFriends;

  final Set<String> selectedIds;

  final String? errorMessage;

  final String? problemMessage;

  final Widget? problemBanner;

  final String query;

  final ValueChanged<String>? onChanged;

  final ValueChanged<Person>? onToggle;

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final parts = <Widget>[
      if (problemBanner != null)
        problemBanner!
      else if (problemMessage != null)
        AppBanner(kind: AppBannerKind.error, message: problemMessage!),
      ?leading,
      Text(intro, style: AppText.body14.copyWith(color: AppColors.textSoft)),
      AppTextField(
        controller: controller,
        hintText: 'Search friends',
        leadingIconAsset: 'assets/icons/search.svg',
        clearable: true,
        autocorrect: false,
        textInputAction: TextInputAction.search,
        onChanged: onChanged,
      ),
      _list(),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < parts.length; index++) ...[
          if (index > 0) const SizedBox(height: 20),
          parts[index],
        ],
      ],
    );
  }

  Widget _list() {
    switch (phase) {
      case InviteListPhase.loading:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(
            child: CircularProgressIndicator(
              color: AppColors.accentCyan,
              semanticsLabel: 'Loading friends',
            ),
          ),
        );
      case InviteListPhase.error:
        return AppBanner(
          kind: AppBannerKind.error,
          message: errorMessage ?? 'Something went wrong.',
          linkLabel: 'Try again',
          onLinkPressed: onRetry,
        );
      case InviteListPhase.ready:
        if (totalFriends == 0) {
          return EmptyState(
            iconAsset: 'assets/icons/users_40.svg',
            title: emptyTitle,
            message: emptyMessage,
          );
        }
        if (friends.isEmpty) {
          return EmptyState(
            iconAsset: 'assets/icons/search_x_40.svg',
            title: 'No friends found',
            message: 'Nobody has “$query” in their name.',
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < friends.length; index++) ...[
              if (index > 0) const SizedBox(height: 12),
              InviteFriendRow(
                name: friends[index].name,
                image: friends[index].avatarUrl == null
                    ? null
                    : NetworkImage(friends[index].avatarUrl!),
                premium: friends[index].premium,
                selected: selectedIds.contains(friends[index].id),
                onTap: onToggle == null
                    ? null
                    : () => onToggle!(friends[index]),
              ),
            ],
          ],
        );
    }
  }
}

class InviteFriendsFooter extends StatelessWidget {
  const InviteFriendsFooter({
    super.key,
    required this.selectedCount,
    this.label = 'Send invites',
    this.idleText = 'Select the friends to invite.',
    this.isBusy = false,
    this.onSend,
  });

  final int selectedCount;

  final String label;

  final String idleText;

  final bool isBusy;

  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          selectedCount == 0 ? idleText : '$selectedCount selected',
          style: AppText.body12.copyWith(color: AppColors.textSoft),
        ),
        const SizedBox(height: 12),
        PrimaryButton(
          label: selectedCount == 0 ? label : '$label ($selectedCount)',
          isLoading: isBusy,
          onPressed: selectedCount == 0 ? null : onSend,
        ),
      ],
    );
  }
}
