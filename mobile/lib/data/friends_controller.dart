import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;

import 'friends_data.dart';
import 'friends_repository.dart';
import 'friendship.dart';
import 'my_profile_controller.dart';
import 'person.dart';

/// The friendships of the user who is logged in, as [FriendsData]: the friends,
/// the requests that wait for an answer, and the requests that the user sent.
///
/// Like the profile, the state is an `AsyncValue` (*loading*, *data*, *error*),
/// it loads the first time that somebody asks, it stays in memory, and *Try again*
/// calls [reload]. It loads again when who is logged in changes, or the server
/// address (see [MyProfileController] for why a late answer must not reach the next
/// user: `_builds`).
class FriendsController extends AsyncNotifier<FriendsData> {
  /// How many times [build] ran (see `MyProfileController._builds`).
  int _builds = 0;

  /// How many times the user changed the data (a request sent, accepted or
  /// refused). A [refresh] that began before such a change must not undo it.
  int _edits = 0;

  @override
  Future<FriendsData> build() async {
    _builds++;
    // The id of the user says which side of a row is the other person. A log out
    // and a new log in make the profile load again, and the friends follow it.
    // Only the id matters: saving the profile must not load the friends again.
    final String myId;
    try {
      myId = await ref.watch(
        myProfileProvider.selectAsync((profile) => profile.id),
      );
    } on ProviderException catch (problem) {
      // Riverpod 3 wraps the problem of a provider that this one depends on. The
      // pages want the problem itself (an `ApiException`), like for the profile.
      var inner = problem;
      while (inner.exception is ProviderException) {
        inner = inner.exception as ProviderException;
      }
      Error.throwWithStackTrace(inner.exception, inner.stackTrace);
    }
    // The address of the server can change in Settings: the repository follows.
    return _load(ref.watch(friendsRepositoryProvider), myId);
  }

  Future<FriendsData> _load(FriendsRepository repository, String myId) async {
    return FriendsData(await repository.fetchFriendships(myId: myId));
  }

  /// The user asks [person] to be a friend: the new request is in the data (and in
  /// the tab *Sent*) at once. Throws an [ApiException] when the backend refuses.
  Future<void> sendRequest(Person person) async {
    final build = _builds;
    _edits++;
    final repository = ref.read(friendsRepositoryProvider);
    final myId = ref.read(myProfileProvider).requireValue.id;
    final request = await repository.sendRequest(person.id, myId: myId);
    // The user may have logged out while we waited (rule 16 of plan 4.4).
    if (!ref.mounted || build != _builds) return;
    final data = state.value;
    if (data == null) return;
    state = AsyncData(data.withRow(request));
  }

  /// The user accepts a request: the person becomes a friend at once.
  Future<void> accept(Friendship request) =>
      _answer(request, accept: true, status: FriendshipStatus.accepted);

  /// The user rejects a request: it goes away from the list.
  Future<void> reject(Friendship request) =>
      _answer(request, accept: false, status: FriendshipStatus.rejected);

  Future<void> _answer(
    Friendship request, {
    required bool accept,
    required FriendshipStatus status,
  }) async {
    final build = _builds;
    _edits++;
    await ref
        .read(friendsRepositoryProvider)
        .answerRequest(request.id, accept: accept);
    // The user may have logged out while we waited (rule 16 of plan 4.4).
    if (!ref.mounted || build != _builds) return;
    final data = state.value;
    if (data == null) return;
    state = AsyncData(data.withStatus(request.id, status));
  }

  /// Reads the friendships again **without a spinner**, so a page that opens shows
  /// what the other people did meanwhile: a request of the user that was accepted
  /// or refused, a new request for the user. The data that is there stays on the
  /// screen until the new data comes, and a problem is ignored (the page keeps what
  /// it has; *Try again* is for the first load). It does nothing while the first
  /// load runs or when it failed, and it drops its answer when the user changed
  /// something meanwhile, or logged out.
  Future<void> refresh() async {
    final current = state.value;
    if (current == null) return;
    final profile = ref.read(myProfileProvider).value;
    if (profile == null) return;
    final build = _builds;
    final edits = _edits;
    final FriendsData fresh;
    try {
      fresh = await _load(ref.read(friendsRepositoryProvider), profile.id);
    } catch (_) {
      return;
    }
    if (!ref.mounted || build != _builds || edits != _edits) return;
    final now = state.value;
    if (now == null || listEquals(now.rows, fresh.rows)) return;
    state = AsyncData(fresh);
  }

  /// Loads the friends again (the button *Try again*).
  Future<void> reload() async {
    final build = _builds;
    final repository = ref.read(friendsRepositoryProvider);
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      // If the profile failed too, *Try again* tries it again first.
      if (ref.read(myProfileProvider).hasError) {
        await ref.read(myProfileProvider.notifier).reload();
      } else if (ref.read(myProfileProvider).isLoading) {
        await ref.read(myProfileProvider.future);
      }
      // A profile that is still not there throws its problem.
      return _load(repository, ref.read(myProfileProvider).requireValue.id);
    });
    if (!ref.mounted || build != _builds) return;
    state = result;
  }
}

/// The friends of the user, for a page to watch (`ref.watch(friendsProvider)`).
/// `retry: null` as for the profile: the user sees the problem at once.
final friendsProvider = AsyncNotifierProvider<FriendsController, FriendsData>(
  FriendsController.new,
  retry: (retryCount, error) => null,
);
