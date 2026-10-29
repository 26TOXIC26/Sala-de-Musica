import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../data/my_profile_controller.dart';

/// Opens the profile of the person with [userId], from any page.
///
/// For the user themself it is the Profile tab (`context.go`: a tab is not put over the
/// page). For anybody else it is the page `/profile/<id>` (`context.push`: the arrow of
/// that page comes back to the page that opened it), where a stranger gets *Add friend*.
///
/// [myId] is the id of the user who is logged in (`null` while the profile loads: then the
/// page of the id opens, and it sends the user to the Profile tab by itself when the id
/// is the user's own).
void openProfile(BuildContext context, {required String userId, String? myId}) {
  if (userId == myId) {
    context.go(AppRoutes.profile);
  } else {
    context.push(AppRoutes.otherProfileOf(userId));
  }
}

/// Makes [child] a link to the profile of the person with [userId]: a tap anywhere on it
/// opens that profile ([openProfile]). Without a [userId] (the backend did not say who, or
/// an older answer) it is only the [child].
///
/// ```dart
/// ProfileLink(
///   userId: event.creatorId,
///   label: 'Profile of ${event.creatorName}',
///   child: Row(children: [AppAvatar(...), Text('Hosted by ...')]),
/// )
/// ```
///
/// Nothing changes in the look (the [child] is drawn as it is; a name that must look like a
/// link uses [linkNameStyle]). A screen reader hears the [child] and a button that opens
/// the profile; give a [label] when the child has no words (a picture alone). In a browser
/// the mouse is a hand over it.
class ProfileLink extends ConsumerWidget {
  const ProfileLink({
    super.key,
    required this.userId,
    required this.child,
    this.label,
  });

  /// The id of the person, or `null` for none.
  final String? userId;

  /// What is drawn, for example the picture and the words *Hosted by Maya*.
  final Widget child;

  /// What a screen reader says for the button when the [child] has no words.
  final String? label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = userId;
    if (id == null || id.isEmpty) return child;
    // Only the id matters: the profile changing in another way does not redraw the link.
    final myId = ref.watch(
      myProfileProvider.select((profile) => profile.value?.id),
    );
    void open() => openProfile(context, userId: id, myId: myId);
    // One button for a screen reader: the words of the child, *button* and the tap, merged
    // into one node.
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: label,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: open,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The look of the name of a person who is a link: the same words in the cyan of the other
/// links of the app, and a little bolder when the line is light (Regular becomes Medium; a line
/// that is Medium or heavier keeps its weight). [base] is the style of the line around it.
///
/// ```dart
/// Text.rich(TextSpan(text: 'Hosted by ', children: [
///   TextSpan(text: name, style: linkNameStyle(base)),
/// ]))
/// ```
TextStyle linkNameStyle(TextStyle base) {
  final weight = base.fontWeight;
  return base.copyWith(
    color: AppColors.accentCyan,
    fontWeight: weight != null && weight.value >= FontWeight.w500.value
        ? weight
        : FontWeight.w500,
  );
}
