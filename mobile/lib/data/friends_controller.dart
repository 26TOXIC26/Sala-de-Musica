import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;

import 'friends_repository.dart';
import 'friendship.dart';
import 'my_profile_controller.dart';
import 'person.dart';

/// The friends of the user who is logged in: the people of the friendships that
/// are accepted, in the order of their names.
///
/// Like the profile, the state is an `AsyncValue` (*loading*, *data*, *error*),
/// it loads the first time that somebody asks, it stays in memory, and *Try again*
/// calls [reload]. It loads again when who is logged in changes, or the server
/// address (see [MyProfileController] for why a late answer must not reach the next
/// user: `_builds`).
class FriendsController extends AsyncNotifier<List<Person>> {
  /// How many times [build] ran (see `MyProfileController._builds`).
  int _builds = 0;

  @override
  Future<List<Person>> build() async {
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

  Future<List<Person>> _load(FriendsRepository repository, String myId) async {
    final rows = await repository.fetchFriendships(myId: myId);
    final friends = [
      for (final row in rows)
        if (row.status == FriendshipStatus.accepted) row.person,
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return friends;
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
final friendsProvider = AsyncNotifierProvider<FriendsController, List<Person>>(
  FriendsController.new,
  retry: (retryCount, error) => null,
);
