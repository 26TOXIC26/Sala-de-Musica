import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../data/friends_data.dart';
import '../../data/friendship.dart';
import '../../data/person.dart';
import '../../data/user_profile.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/small_pill_button.dart';
import '../../shared/widgets/status_pill.dart';
import 'friends_layout.dart';
import 'friends_tabs.dart';
import 'person_card.dart';

/// The tab *Find people* of the Friends page: a search box, and under it the people
/// that the backend finds, each with a button to ask them to be a friend.
///
/// Figma: "Music Room — Find people" (`17:49097`). The tabs, 20, the search box
/// (the magnifier on the left, a small x on the right while there is some text), 20,
/// and the cards, 12 apart.
///
/// The search runs when the user stops typing for [debounce] (or presses the
/// search key). A late answer of an older search is dropped. What the user sees on
/// each card depends on [friends] (all the friendships of the user):
///
/// - nothing yet: *Add friend* ([onAdd]),
/// - the user asked and waits: *Request sent*,
/// - the user asked and the person refused: *Request declined*,
/// - the person asked the user: *Accept* ([onAccept]),
/// - friends: *Friends*.
///
/// Figma has no look for the empty box, for a search that finds nobody, for the
/// loading and for the error: the app says it in one muted line, a spinner, and the
/// error banner with *Try again* (like the other tabs).
///
/// On a [wide] window (bonus VI.1) the people found go in columns (the cards of a
/// row are as high as each other), and the tabs and the box keep about the width
/// of a phone (see [FriendsLayout]).
class FindPeopleView extends StatefulWidget {
  const FindPeopleView({
    super.key,
    required this.friends,
    required this.search,
    required this.onAdd,
    required this.onAccept,
    this.onTabSelected,
    this.onOpenPerson,
    this.debounce = const Duration(milliseconds: 400),
    this.wide = false,
  });

  /// All the friendships of the user (for the numbers of the tabs and the action
  /// of each card).
  final FriendsData friends;

  /// Looks for people by the text of the box. It throws when it fails.
  final Future<List<UserProfile>> Function(String query) search;

  /// Asks a person to be a friend. It throws when it fails.
  final Future<void> Function(Person person) onAdd;

  /// Accepts a request that the person sent to the user. It throws when it fails.
  final Future<void> Function(Friendship request) onAccept;

  final ValueChanged<int>? onTabSelected;

  /// What happens when the user taps a card (it opens the profile of the person).
  final ValueChanged<Person>? onOpenPerson;

  /// How long the user must stop typing before the search runs.
  final Duration debounce;

  /// `true` on a wide window.
  final bool wide;

  @override
  State<FindPeopleView> createState() => _FindPeopleViewState();
}

class _FindPeopleViewState extends State<FindPeopleView> {
  final _box = TextEditingController();
  Timer? _timer;

  /// The number of the last search that started. An answer of an older one is
  /// dropped (plan 4.4, rule 16).
  int _searches = 0;

  /// The text that was searched last ('' = nothing to search).
  String _query = '';
  bool _loading = false;
  Object? _error;
  List<UserProfile>? _results;

  /// The people whose button waits for the answer of the backend.
  final Set<String> _busy = {};

  @override
  void dispose() {
    _timer?.cancel();
    _box.dispose();
    super.dispose();
  }

  void _typed(String text) {
    _timer?.cancel();
    if (text.trim().isEmpty) {
      _forget();
      return;
    }
    _timer = Timer(widget.debounce, _searchNow);
  }

  /// The box is empty: the first line shows again. (An answer that is still on its
  /// way changes nothing that the user can see: the body reads [_query] first.)
  void _forget() => setState(() => _query = '');

  void _searchNow([String? _]) {
    _timer?.cancel();
    final query = _box.text.trim();
    if (query.isEmpty) return;
    _run(query);
  }

  Future<void> _run(String query) async {
    final number = ++_searches;
    setState(() {
      _query = query;
      _loading = true;
      _error = null;
    });
    try {
      final found = await widget.search(query);
      if (!mounted || number != _searches) return;
      setState(() {
        _loading = false;
        _results = found;
      });
    } catch (error) {
      if (!mounted || number != _searches) return;
      setState(() {
        _loading = false;
        _results = null;
        _error = error;
      });
    }
  }

  /// Runs a button of a card: the button is pale while the backend answers, and a
  /// problem is told in a snack bar.
  Future<void> _act(String personId, Future<void> Function() send) async {
    if (_busy.contains(personId)) return;
    setState(() => _busy.add(personId));
    try {
      await send();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiException.from(error).message)),
        );
      }
    }
    if (mounted) setState(() => _busy.remove(personId));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FriendsTabs(
          selected: 3,
          friendsCount: widget.friends.friends.length,
          requestsCount: widget.friends.received.length,
          onSelected: widget.onTabSelected,
          wide: widget.wide,
        ),
        const SizedBox(height: 20),
        FriendsBarWidth(
          wide: widget.wide,
          child: AppTextField(
            controller: _box,
            hintText: 'Search by name or email',
            leadingIconAsset: 'assets/icons/search.svg',
            clearable: true,
            textInputAction: TextInputAction.search,
            autocorrect: false,
            onChanged: _typed,
            onSubmitted: _searchNow,
          ),
        ),
        const SizedBox(height: 20),
        ..._body(),
      ],
    );
  }

  List<Widget> _body() {
    if (_query.isEmpty) {
      return [_note('Search for people by name or email.')];
    }
    if (_loading) {
      return const [
        Padding(
          padding: EdgeInsets.only(top: 36),
          child: Center(
            child: CircularProgressIndicator(
              color: AppColors.accentCyan,
              semanticsLabel: 'Searching',
            ),
          ),
        ),
      ];
    }
    if (_error != null) {
      return [
        AppBanner(
          kind: AppBannerKind.error,
          message: ApiException.from(_error!).message,
          linkLabel: 'Try again',
          onLinkPressed: () => _run(_query),
        ),
      ];
    }
    final found = _results ?? const <UserProfile>[];
    if (found.isEmpty) return [_note('No people match your search.')];
    return [
      FriendsGrid(
        equalHeight: true,
        children: [
          for (final profile in found)
            PersonCard(
              profile: profile,
              action: _action(profile),
              onTap: widget.onOpenPerson == null
                  ? null
                  : () => widget.onOpenPerson!(profile.person),
            ),
        ],
      ),
    ];
  }

  Widget _note(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppText.body14.copyWith(color: AppColors.textMuted),
      ),
    );
  }

  /// The button or the pill on the right of a card, by how the user stands with
  /// the person.
  Widget _action(UserProfile profile) {
    final person = profile.person;
    final waiting = _busy.contains(person.id);
    switch (widget.friends.relationTo(person.id)) {
      case Relation.friends:
        return StatusPill.success(text: 'Friends');
      case Relation.requested:
        return const StatusPill(
          text: 'Request sent',
          background: AppColors.surfaceChip,
          color: AppColors.textSoft,
          leading: StatusPillIcon(
            'assets/icons/clock_3_12.svg',
            AppColors.textSoft,
          ),
        );
      case Relation.declined:
        return const StatusPill(
          text: 'Request declined',
          background: AppColors.surfaceError,
          color: AppColors.textError,
          leading: StatusPillIcon('assets/icons/x.svg', AppColors.textError),
        );
      case Relation.asked:
        final request = widget.friends.requestFrom(person.id)!;
        return SmallPillButton(
          label: 'Accept',
          kind: SmallPillKind.primary,
          onPressed: waiting
              ? null
              : () => _act(person.id, () => widget.onAccept(request)),
        );
      case Relation.none:
        return SmallPillButton(
          label: 'Add friend',
          kind: SmallPillKind.outline,
          onPressed: waiting
              ? null
              : () => _act(person.id, () => widget.onAdd(person)),
        );
    }
  }
}
