import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../data/person.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/primary_button.dart';
import 'invite_friend_row.dart';

/// What the list of the sheet *Invite friends* shows.
enum InviteListPhase {
  /// The friends are on their way.
  loading,

  /// The friends could not be loaded ([InviteFriendsBody.errorMessage]).
  error,

  /// The friends are here (maybe none, maybe none that the search finds).
  ready,
}

/// What is **above the button** in the sheet *Invite friends*: the sentence about who can
/// see the room, the search box, and the list of friends with their check circles.
///
/// Figma: the *Content* of `17:53344`: the sentence (Inter Regular 14, a line of 22, the
/// soft color), 20, the search box (48), 20, and the rows, 12 apart. The page that opens the
/// sheet pads it (12 above, 20 at the sides). The button under the list is
/// [InviteFriendsFooter]; it does not scroll with the list.
///
/// [friends] are the friends that the search leaves (the page filters them);
/// [totalFriends] is how many friends the user has (to tell *no friends at all* from
/// *the search finds nobody*).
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

  /// The sentence under the title.
  final String intro;

  /// The box of the search.
  final TextEditingController controller;

  final InviteListPhase phase;

  /// A part between the red banner and the sentence (the sheet *Invite friends* of a playlist
  /// has the choice *Editor* | *Viewer* here). `null`: nothing.
  final Widget? leading;

  /// What the empty state says when there is nobody to show at all ([totalFriends] is 0): the
  /// title and the sentence under it.
  final String emptyTitle;
  final String emptyMessage;

  /// The friends to show, in order.
  final List<Person> friends;

  /// The number of friends of the user, whatever the search says.
  final int totalFriends;

  /// The ids of the friends that are chosen.
  final Set<String> selectedIds;

  /// The sentence of the problem, for [InviteListPhase.error].
  final String? errorMessage;

  /// A problem of *Send invites*, told in a red banner at the top of the sheet.
  final String? problemMessage;

  /// A banner of the caller, drawn at the place of the red one ([problemMessage] is then not
  /// drawn). The sheet *Invite friends* of a playlist gives the banner *Switch to Premium* here
  /// (bonus VI.3). `null`: the red banner of [problemMessage], if there is a message.
  final Widget? problemBanner;

  /// The text that was searched (for *No friends found for “...”*).
  final String query;

  final ValueChanged<String>? onChanged;

  /// What a tap on a friend does.
  final ValueChanged<Person>? onToggle;

  /// What *Try again* does, for [InviteListPhase.error].
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final parts = <Widget>[
      if (problemBanner != null)
        problemBanner!
      else if (problemMessage != null)
        AppBanner(kind: AppBannerKind.error, message: problemMessage!),
      ?leading,
      Text(
        intro,
        // Inter Regular 14, a line of 22, in the soft color.
        style: AppText.body14.copyWith(color: AppColors.textSoft),
      ),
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

/// The part of the sheet *Invite friends* that stays at the bottom: how many friends are
/// chosen, and the button *Send invites*.
///
/// Figma: the *Sticky invite action*: 8 above, the line *3 selected* (Inter Regular 12, a
/// line of 18, the soft color), 12, and the big primary button (52 high) with the words
/// *Send invites (3)*.
class InviteFriendsFooter extends StatelessWidget {
  const InviteFriendsFooter({
    super.key,
    required this.selectedCount,
    this.label = 'Send invites',
    this.idleText = 'Select the friends to invite.',
    this.isBusy = false,
    this.onSend,
  });

  /// How many friends are chosen.
  final int selectedCount;

  /// The words of the button; a number of friends in brackets follows them (*Send invites
  /// (3)*).
  final String label;

  /// The line above the button when nobody is chosen.
  final String idleText;

  /// `true`: the invitations are on their way (a spinner on the button).
  final bool isBusy;

  /// What the button does. It is pale when nobody is chosen.
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          selectedCount == 0 ? idleText : '$selectedCount selected',
          // Inter Regular 12, a line of 18, in the soft color.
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
